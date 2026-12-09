import Core
import OSLog
import Observation
import Training

/// Settings, pushed from Home's gear (settings-decisions 1a, 2b, 3a; README "Settings"). Weight and Distance are
/// written as they are picked and each switches the whole app (README "Units"). Notifications' Rest timer and Pain
/// check-in are stored switches; Rest timer asks Apple's permission the first time it is switched on, and reads on
/// only while iOS allows it (Ben, 2026-12-03). The rest of the screen's rows wait on work not built yet and are the
/// screen's alone (`docs/areas/settings.md`). While APEX holds no record, Backup offers Bring over old records.
@Observable public final class SettingsModel {
    /// The units as last read, or the failure of that read.
    public private(set) var units: Loaded<Units>
    /// The Notifications switches as stored, or the failure of that read.
    public private(set) var switches: Loaded<NotificationSettings>
    /// Whether iOS lets APEX notify, as last asked: read again each time Settings shows. A designed state sets it
    /// before its picture, which is drawn before the first read could answer.
    public package(set) var permission = NotificationPermission.undecided
    /// A pick that could not be written. It is said over the screen, and the control shows what is stored: a write
    /// that fails never looks done.
    public var failure: StorageFailure?
    /// The failure's title.
    public private(set) var failureTitle = "Could not change the units"
    /// The app's version and build, "0.1.0 (1)", as the app was given it.
    public let version: String
    /// Backup's Bring over old records (Ben's pick 8, 2026-12-04): the old app's records, once.
    public let bringOver: BringOverModel
    /// Whether Bring over old records shows: whenever APEX holds no record, by the store's own refusal rule. Read
    /// again at every write, so it goes the moment the import or a first workout writes, and comes back only if the
    /// store is empty again (the last run or workout deleted). A read that fails hides it: the store refuses a
    /// database holding a record anyway.
    public private(set) var offersBringOver = false
    /// Data's Backup row (Ben's pick B, 2026-12-08): the last copy's time, or that the last try failed. Nil with no
    /// backup (a UI test), where the row is left out.
    public private(set) var backupRow: BackupRow?
    /// Home pushes the Backup page. Home sets it.
    var showBackup: () -> Void = {}
    /// Connections' WHOOP row; nil with no account, where the row waits as drawn.
    public let connection: ConnectionModel?
    /// The account was connected or disconnected: Home sets it, to read its card again.
    var accountChanged: () -> Void = {} {
        didSet { connection?.changed = accountChanged }
    }

    private let storage: any UnitsStorage & NotificationSettingsStorage & OldRecordsImport
    private let notifications: any Notifications
    private let backups: (any BackupLibrary)?
    private let now: () -> Date
    private let zone: () -> TimeZone
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(
        storage: any UnitsStorage & NotificationSettingsStorage & OldRecordsImport,
        notifications: any Notifications,
        account: (any RecoveryAccount)? = nil,
        backups: (any BackupLibrary)? = nil,
        version: String,
        now: @escaping () -> Date,
        zone: @escaping () -> TimeZone
    ) {
        self.storage = storage
        self.backups = backups
        self.now = now
        self.zone = zone
        connection = account.map(ConnectionModel.init(account:))
        self.notifications = notifications
        self.version = version
        bringOver = BringOverModel(importer: storage, zone: zone)
        units = .reading("The units", logger: logger) { try storage.units() }
        switches = .reading("The notifications", logger: logger) { try storage.notificationSettings() }
        readWhetherEmpty()
        readBackup()
    }

    /// The store rang its bell, or the app came back: a write may have given APEX its first record, and the
    /// account may have been signed out meanwhile.
    public func storageChanged() {
        readWhetherEmpty()
        readAccount()
        readBackup()
    }

    /// The backup's status: read when Settings opens, shows and at every write, since a copy is made off the screen.
    private func readBackup() {
        backupRow = backups.map { BackupRow($0.status, words: BackupWords(now: now(), zone: zone())) }
    }

    /// The Backup row: the Backup page.
    public func openBackup() {
        showBackup()
    }

    /// The account's readings were updated: it may have been signed out.
    func readAccount() {
        connection?.read()
    }

    private func readWhetherEmpty() {
        let holds = Loaded.reading("Whether APEX holds records", logger: logger) { try storage.holdsRecords() }
        offersBringOver = holds == .loaded(false)
    }

    /// Rest timer reads on while it is stored on and iOS allows APEX to notify.
    public var restTimer: Bool {
        guard case .loaded(let switches) = switches else { return false }
        return switches.restTimer && permission == .allowed
    }

    /// Pain check-in as stored.
    public var painCheckIn: Bool {
        guard case .loaded(let switches) = switches else { return false }
        return switches.painCheckIn
    }

    /// iOS declined: the line under Notifications points to iOS Settings.
    public var isDeclined: Bool { permission == .declined }

    /// Settings shows, or the app comes back to it: the permission is read again, so one revoked in iOS Settings
    /// reads off.
    public func appear() async {
        readBackup()
        permission = await notifications.permission()
    }

    /// Rest timer. On asks Apple's permission while it is undecided; it is stored on only once allowed, and a
    /// declined answer leaves it off with the line. Off is stored as it is switched.
    public func setRestTimer(_ isOn: Bool) async {
        if isOn {
            let answer = await askIfUndecided()
            permission = answer
            guard answer == .allowed else { return }
        }
        writeSwitch { try storage.setRestTimer(isOn) }
    }

    /// Pain check-in: stored as switched. On asks Apple's permission while it is undecided, for its morning reminder;
    /// it is stored on whatever the answer, since Home's card needs none, and a declined answer shows the line.
    public func setPainCheckIn(_ isOn: Bool) async {
        if isOn { permission = await askIfUndecided() }
        writeSwitch { try storage.setPainCheckIn(isOn) }
    }

    /// The permission, asking Apple's prompt only while undecided.
    private func askIfUndecided() async -> NotificationPermission {
        let answer = await notifications.permission()
        return answer == .undecided ? await notifications.ask() : answer
    }

    private func writeSwitch(_ change: () throws -> Void) {
        failureTitle = "Could not change the notification"
        failure = StorageFailure.writing(failureTitle, logger: logger, change)
        switches = .reading("The notifications", logger: logger) { try storage.notificationSettings() }
    }

    /// Weight: lb or kg.
    public func setWeight(_ unit: WeightUnit) {
        guard !isStored({ $0.weight == unit }) else { return }
        write { try storage.setWeightUnit(unit) }
    }

    /// Distance: mi or km; pace follows it.
    public func setDistance(_ unit: DistanceUnit) {
        guard !isStored({ $0.distance == unit }) else { return }
        write { try storage.setDistanceUnit(unit) }
    }

    /// Whether the units last read already say so: a tap on the unit shown writes nothing, and rings no bell.
    private func isStored(_ says: (Units) -> Bool) -> Bool {
        if case .loaded(let units) = units { says(units) } else { false }
    }

    private func write(_ change: () throws -> Void) {
        failureTitle = "Could not change the units"
        failure = StorageFailure.writing(failureTitle, logger: logger, change)
        units = .reading("The units", logger: logger) { try storage.units() }
    }
}

extension SettingsModel: nonisolated Hashable {
    public nonisolated static func == (lhs: SettingsModel, rhs: SettingsModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
