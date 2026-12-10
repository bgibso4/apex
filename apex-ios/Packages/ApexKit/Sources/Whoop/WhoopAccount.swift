import Core
import Foundation
import OSLog
import Synchronization
import Training

/// WHOOP, connected through Apple's secure sign-in sheet and the Worker, and read for Home's Recovery card (segment
/// 16; Ben, 2026-12-08). The module's one public type: the app makes it, Settings sees it as a `RecoveryAccount` and
/// every screen reads it as a `RecoverySource`, so nothing else knows WHOOP.
///
/// Its readings are saved on the phone (`HealthDayStorage`; Ben, 2026-12-09, `docs/decisions/2026-12-09-daily-health/`),
/// brought up to date by `update()` (at launch, when the app comes back, and after Connect), so a read never waits on
/// the network and the card shows offline once a day was read. Disconnect forgets only the sign-in (pick 2A).
public final class WhoopAccount: RecoveryAccount, RecoverySource {
    public let service = "WHOOP"
    /// As Home's card names it at its right (the Home demo: "Whoop").
    public let name = "Whoop"

    private let configuration: WhoopConfiguration
    private let keeper: SignInKeeper
    private let session: WhoopSession
    private let now: @Sendable () -> Date
    private let storage: any HealthDayStorage
    private let state: Mutex<State>
    private let logger = Logger(subsystem: "com.cadre.apex", category: "Whoop")

    /// How far back an update reads: the card's thirty-day average and a day to spare for the zone.
    static let window: TimeInterval = 31 * 24 * 3600
    /// An update sooner than this after the last one asks nothing: the bell rings at every write.
    static let pause: TimeInterval = 10 * 60
    /// The most pages of one collection an update reads (25 records each): a month is two.
    static let pages = 4

    private struct State {
        var status: RecoveryAccountStatus
        var updated: Date?
        var updating = false
    }

    /// The app's: WHOOP's sign-in in the Keychain, its requests through `URLSession`, its days saved in `storage`.
    public convenience init(configuration: WhoopConfiguration, storage: any HealthDayStorage) {
        self.init(
            configuration: configuration,
            vault: KeychainTokenVault(),
            web: SystemWebRequests(),
            storage: storage,
            now: { Date() }
        )
    }

    init(
        configuration: WhoopConfiguration,
        vault: any TokenVault,
        web: any WebRequests,
        storage: any HealthDayStorage,
        now: @escaping @Sendable () -> Date
    ) {
        self.configuration = configuration
        self.storage = storage
        keeper = SignInKeeper(vault: vault)
        self.now = now
        session = WhoopSession(configuration: configuration, keeper: keeper, web: web, now: now)
        let kept: Bool
        do {
            kept = try keeper.read() != nil
        } catch {
            // A Keychain that cannot be read (before the phone's first unlock) is not taken for no sign-in: it reads
            // connected, and an update finds out.
            kept = true
            Logger(subsystem: "com.cadre.apex", category: "Whoop").error(
                "WHOOP's sign-in could not be read: \(error, privacy: .public)")
        }
        let status: RecoveryAccountStatus =
            configuration.workerKey.isEmpty ? .unavailable : kept ? .connected : .notConnected
        state = Mutex(State(status: status))
    }

    public func status() -> RecoveryAccountStatus {
        state.withLock { $0.status }
    }

    public func connect(through signIn: any WebSignIn) async throws {
        guard !configuration.workerKey.isEmpty else { throw WhoopError.notConfigured }
        let expected = UUID().uuidString
        let callback = try await signIn.signIn(
            at: authorizePage(state: expected), callbackScheme: configuration.callbackScheme)
        let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let value = { (name: String) in items.first { $0.name == name }?.value }
        guard value("state") == expected, let code = value("code"), !code.isEmpty else {
            logger.error(
                "WHOOP's sign-in came back without a code (error: \(value("error") ?? "none", privacy: .public))")
            throw WhoopError.badCallback
        }
        try await session.exchange(code: code)
        state.withLock { $0 = State(status: .connected) }
    }

    /// Forgets the sign-in only: the days saved stay, his history (Ben, 2026-12-09, pick 2A).
    public func disconnect() throws {
        try keeper.forget()
        state.withLock { $0 = State(status: configuration.workerKey.isEmpty ? .unavailable : .notConnected) }
    }

    public func update() async -> Bool {
        let moment = now()
        let reads = state.withLock { state in
            guard state.status == .connected, !state.updating else { return false }
            if let updated = state.updated, moment.timeIntervalSince(updated) < Self.pause { return false }
            state.updating = true
            return true
        }
        guard reads else { return false }
        do {
            let days = try await read(since: moment.addingTimeInterval(-Self.window))
            let connected = state.withLock { state in
                state.updating = false
                // Disconnected while it read: what it read is not kept.
                guard state.status == .connected else { return false }
                state.updated = moment
                return true
            }
            guard connected else { return false }
            // On the caller's actor (nonisolated async runs there), as every write is: the storage's bell rings on
            // the thread that wrote, and the app listens on the main one.
            return try save(days)
        } catch WhoopError.signedOut {
            return state.withLock { state in
                // Disconnected meanwhile: that stands.
                guard state.status == .connected else { return false }
                state = State(status: .signedOut)
                return true
            }
        } catch {
            // Offline, WHOOP failing, or the days not saved: what was saved stays, and the next update tries again.
            logger.error("WHOOP could not be read: \(error, privacy: .public)")
            state.withLock { $0.updating = false }
            return false
        }
    }

    public func recovery(on day: Day, days: Int) throws -> RecoveryReport? {
        let first = day.adding(days: -(max(days, RecoveryReport.averageDays) - 1))
        return RecoveryReport(on: day, days: days, from: try storage.healthDays(from: .whoop, between: first, and: day))
    }

    /// Saves, in one write, the days read that differ from those saved: a day saved before is replaced in place
    /// (WHOOP rescores, and strain grows through the day), a day WHOOP no longer reports is kept. True when one
    /// changed. Nothing changed writes nothing, so the screens are not told to read again.
    private func save(_ days: [HealthDay]) throws -> Bool {
        guard let first = days.first?.day, let last = days.last?.day else { return false }
        let saved = Dictionary(
            try storage.healthDays(from: .whoop, between: first, and: last).map { ($0.day, $0) }
        ) { _, later in later }
        let changed = days.filter { saved[$0.day] != $0 }
        guard !changed.isEmpty else { return false }
        try storage.saveHealthDays(changed, from: .whoop)
        return true
    }

    /// WHOOP's sign-in page, asking for what the app reads, with `state` to know the answer is this sign-in's.
    private func authorizePage(state: String) -> URL {
        configuration.authorize.appending(queryItems: [
            URLQueryItem(name: "client_id", value: configuration.clientID),
            URLQueryItem(name: "redirect_uri", value: configuration.redirect),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: configuration.scopes),
            URLQueryItem(name: "state", value: state),
        ])
    }

    /// The days since `start`, from WHOOP's three collections, oldest first.
    private func read(since start: Date) async throws -> [HealthDay] {
        let query = [URLQueryItem(name: "start", value: start.formatted(.iso8601))]
        async let recoveries: [WhoopRecovery] = all("v2/recovery", query)
        async let sleeps: [WhoopSleep] = all("v2/activity/sleep", query)
        async let cycles: [WhoopCycle] = all("v2/cycle", query)
        return WhoopDays.days(recoveries: try await recoveries, sleeps: try await sleeps, cycles: try await cycles)
    }

    /// Every record of a collection from `query` on, page by page, up to `pages` pages.
    private func all<Record: Decodable & Sendable>(_ path: String, _ query: [URLQueryItem]) async throws -> [Record] {
        var records: [Record] = []
        var next: String?
        for _ in 0..<Self.pages {
            var items = query + [URLQueryItem(name: "limit", value: "25")]
            if let next { items.append(URLQueryItem(name: "nextToken", value: next)) }
            let data = try await session.get(path, query: items)
            let page = try WhoopJSON.decoder.decode(WhoopPage<Record>.self, from: data)
            records += page.records
            next = page.nextToken
            if next?.isEmpty ?? true { break }
        }
        return records
    }
}
