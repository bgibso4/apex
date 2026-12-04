/// Whether iOS lets APEX notify: the system's answer, never stored.
public nonisolated enum NotificationPermission: Sendable {
    /// Never asked: switching a notification on asks.
    case undecided
    case allowed
    /// Declined when asked, or switched off in iOS Settings: only iOS Settings can allow it again.
    case declined
}

/// The system's notifications, behind a gateway of the app's own (AGENTS.md, "Hard rules"): the permission, and the
/// notices scheduled for when APEX is closed. The one conformer, `SystemNotifications`, is the only place that names
/// the notification framework (`Screens/Notifications/`). Ben, 2026-12-03: "Yes, use Apple's notification
/// permission": Apple's prompt, the first time he switches a notification on (`docs/decisions/2026-12-03-notifications/`).
public nonisolated protocol Notifications: Sendable {
    /// The answer as it stands, asking nothing.
    func permission() async -> NotificationPermission
    /// Apple's prompt when undecided (the system shows it only then), and the answer after it.
    func ask() async -> NotificationPermission
    /// Takes away the notice of `kind` (pending or delivered), then schedules `notice` when its moment is still
    /// ahead. False when it could not be scheduled, so the next ask tries again (`PlugQueue`).
    func replace(_ kind: Notice.Kind, with notice: Notice?) async -> Bool
}

/// No notifications: what a place that makes Home without the system's has (the UI tests' app; designed states set
/// their own). Never decided and never asking, so no switch reads on and no line claims iOS declined; it schedules
/// nothing.
public nonisolated struct NoNotifications: Notifications {
    public init() {}
    public func permission() async -> NotificationPermission { .undecided }
    public func ask() async -> NotificationPermission { .undecided }
    public func replace(_ kind: Notice.Kind, with notice: Notice?) async -> Bool { true }
}
