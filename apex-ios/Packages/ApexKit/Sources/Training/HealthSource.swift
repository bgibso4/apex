/// Who measured a day's health (`HealthDay`): WHOOP, the only one for now (Ben, 2026-12-09,
/// `docs/decisions/2026-12-09-daily-health/`). Kept with each day so a second wearable one day sits beside it rather
/// than overwriting it; nothing is built for a second.
public enum HealthSource: String, Sendable {
    case whoop
}
