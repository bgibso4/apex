import Core
import Foundation

@testable import Whoop

/// Made-up WHOOP answers, never Ben's: two mornings in a zone five hours behind UTC, Wednesday 2026-08-19 and
/// Thursday 2026-08-20, and a nap.
enum WhoopFixtures {
    /// 2026-08-20 and the day before, in UTC as `Day` holds them.
    static let thursday = Day(Date(timeIntervalSince1970: 1_787_227_200), in: .gmt)
    static let wednesday = thursday.adding(days: -1)

    static let recoveries = """
        {"records": [
          {"cycle_id": 2, "sleep_id": "sleep-thu", "user_id": 1, "score_state": "SCORED",
           "score": {"user_calibrating": false, "recovery_score": 71.6, "resting_heart_rate": 50, "hrv_rmssd_milli": 60.1,
                     "spo2_percentage": 95.5, "skin_temp_celsius": 33.7}},
          {"cycle_id": 1, "sleep_id": "sleep-wed", "user_id": 1, "score_state": "SCORED",
           "score": {"user_calibrating": false, "recovery_score": 40, "resting_heart_rate": 55, "hrv_rmssd_milli": 40.2}}
        ], "next_token": null}
        """

    static let sleeps = """
        {"records": [
          {"id": "nap-thu", "cycle_id": 2, "start": "2026-08-20T18:00:00.000Z", "end": "2026-08-20T18:30:00.000Z",
           "timezone_offset": "-05:00", "nap": true, "score_state": "SCORED", "score": {"sleep_performance_percentage": 10}},
          {"id": "sleep-thu", "cycle_id": 2, "start": "2026-08-20T03:30:00.000Z", "end": "2026-08-20T11:30:00.000Z",
           "timezone_offset": "-05:00", "nap": false, "score_state": "SCORED", "score": {"sleep_performance_percentage": 88,
             "respiratory_rate": 16.1, "stage_summary": {"total_in_bed_time_milli": 28800000,
             "total_light_sleep_time_milli": 14400000, "total_slow_wave_sleep_time_milli": 6000000,
             "total_rem_sleep_time_milli": 6720000, "sleep_cycle_count": 4, "disturbance_count": 9}}},
          {"id": "sleep-wed", "cycle_id": 1, "start": "2026-08-19T03:40:00.000Z", "end": "2026-08-19T03:59:00Z",
           "timezone_offset": "-05:00", "nap": false, "score_state": "SCORED", "score": {"sleep_performance_percentage": 64.4}}
        ], "next_token": ""}
        """

    static let cycles = """
        {"records": [
          {"id": 2, "user_id": 1, "start": "2026-08-20T03:30:00.000Z", "timezone_offset": "-05:00",
           "score_state": "SCORED", "score": {"strain": 6.24, "kilojoule": 5000, "average_heart_rate": 60, "max_heart_rate": 120}},
          {"id": 1, "user_id": 1, "start": "2026-08-19T03:40:00.000Z", "end": "2026-08-20T03:30:00.000Z",
           "timezone_offset": "-05:00", "score_state": "SCORED", "score": {"strain": 12.5, "kilojoule": 9000,
           "average_heart_rate": 70, "max_heart_rate": 160}}
        ]}
        """

    static func tokens(access: String = "made-up-access", refresh: String = "made-up-refresh", expiresIn: Int = 3600)
        -> String
    {
        #"{"access_token": "\#(access)", "refresh_token": "\#(refresh)", "expires_in": \#(expiresIn), "token_type": "bearer"}"#
    }

    static func decode<Record: Decodable & Sendable>(_ json: String) throws -> [Record] {
        try WhoopJSON.decoder.decode(WhoopPage<Record>.self, from: Data(json.utf8)).records
    }

    /// WHOOP and the Worker, answering every path with the fixtures.
    static func answers(_ sent: ScriptedWeb.Sent) throws -> (Int, String) {
        switch sent.path {
        case "/developer/v2/recovery": (200, recoveries)
        case "/developer/v2/activity/sleep": (200, sleeps)
        case "/developer/v2/cycle": (200, cycles)
        case "/v1/auth/whoop/token", "/v1/auth/whoop/refresh":
            (200, tokens(access: "new-access", refresh: "new-refresh"))
        default: (404, "{}")
        }
    }
}
