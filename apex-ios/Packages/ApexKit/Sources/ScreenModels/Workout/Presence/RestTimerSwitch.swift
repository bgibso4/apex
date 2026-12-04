import OSLog
import Training

/// Settings' Rest timer in front of the rest-over banner (README "Settings": "when a rest ends with APEX closed"):
/// the banner is told about a rest only while the switch is on, and is taken away while it is off. Read at each
/// glance, so a switch changed mid-workout holds from the next one.
public struct RestTimerSwitch: WorkoutPresence {
    private let banner: any WorkoutPresence
    private let settings: any NotificationSettingsStorage
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    public init(banner: any WorkoutPresence, settings: any NotificationSettingsStorage) {
        self.banner = banner
        self.settings = settings
    }

    public func show(_ glance: WorkoutGlance) {
        if isOn { banner.show(glance) } else { banner.end() }
    }

    public func end() { banner.end() }

    public func settled() async { await banner.settled() }

    /// A read that fails sends no banner, and is logged: a notification he may have switched off is never sent on
    /// a guess.
    private var isOn: Bool {
        do {
            return try settings.notificationSettings().restTimer
        } catch {
            logger.error("Rest timer could not be read: \(String(describing: error), privacy: .public)")
            return false
        }
    }
}
