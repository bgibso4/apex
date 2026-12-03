/// Settings' Notifications (README "Settings"): Rest timer, a banner when a rest ends with APEX closed, and Pain
/// check-in, the check-in after a run. Each is on until Ben switches it off: the Settings demo draws both on, and
/// both worked before they had a switch (NEEDS BEN). Whether iOS lets APEX notify at all is the system's, never
/// stored (`docs/plans/2026-12-03-notifications.md`).
public struct NotificationSettings: Equatable, Sendable {
    public var restTimer: Bool
    public var painCheckIn: Bool

    /// Neither ever switched.
    public static let standard = Self(restTimer: true, painCheckIn: true)

    public init(restTimer: Bool, painCheckIn: Bool) {
        self.restTimer = restTimer
        self.painCheckIn = painCheckIn
    }
}
