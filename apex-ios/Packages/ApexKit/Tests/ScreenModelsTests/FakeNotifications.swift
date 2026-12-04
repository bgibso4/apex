import ScreenModels

/// The system's notifications as a test sets them. The real one (`SystemNotifications`) needs an iOS app bundle and
/// shows Apple's prompt, so it cannot run on the Mac: the rules over it are tested against this. It keeps the notice
/// scheduled of each kind.
actor FakeNotifications: Notifications {
    /// The notice of each kind as scheduled now; none once taken away.
    private(set) var scheduled: [Notice.Kind: Notice] = [:]
    /// Every replace, in order.
    private(set) var replaced: [Notice?] = []
    private(set) var answer: NotificationPermission
    /// What Apple's prompt is answered with, when it shows.
    private let reply: NotificationPermission
    /// How many times the prompt was asked for.
    private(set) var asks = 0

    init(_ answer: NotificationPermission = .allowed, replies reply: NotificationPermission = .allowed) {
        self.answer = answer
        self.reply = reply
    }

    func permission() async -> NotificationPermission { answer }

    func ask() async -> NotificationPermission {
        asks += 1
        if answer == .undecided { answer = reply }
        return answer
    }

    func replace(_ kind: Notice.Kind, with notice: Notice?) async -> Bool {
        scheduled[kind] = notice
        replaced.append(notice)
        return true
    }

    /// Ben changes it in iOS Settings.
    func change(to answer: NotificationPermission) { self.answer = answer }
}
