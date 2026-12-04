/// Where Settings' Notifications switches are kept (`Store+Settings.swift`).
public protocol NotificationSettingsStorage {
    /// The switches as Ben left them: on for one never switched.
    func notificationSettings() throws -> NotificationSettings
    /// Stores Rest timer, and only it.
    func setRestTimer(_ isOn: Bool) throws
    /// Stores Pain check-in, and only it.
    func setPainCheckIn(_ isOn: Bool) throws
}
