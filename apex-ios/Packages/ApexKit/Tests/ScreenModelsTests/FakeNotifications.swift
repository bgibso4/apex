import ScreenModels

/// The system's permission as a test sets it. The real one (`SystemNotifications`) needs an iOS app bundle and
/// shows Apple's prompt, so it cannot run on the Mac: the rules over it are tested against this.
actor FakeNotifications: NotificationPermissions {
    private(set) var answer: NotificationPermission
    /// What Apple's prompt is answered with, when it shows.
    private let reply: NotificationPermission
    /// How many times the prompt was asked for.
    private(set) var asks = 0

    init(_ answer: NotificationPermission, replies reply: NotificationPermission = .allowed) {
        self.answer = answer
        self.reply = reply
    }

    func permission() async -> NotificationPermission { answer }

    func ask() async -> NotificationPermission {
        asks += 1
        if answer == .undecided { answer = reply }
        return answer
    }

    /// Ben changes it in iOS Settings.
    func change(to answer: NotificationPermission) { self.answer = answer }
}
