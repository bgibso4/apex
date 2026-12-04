import AppIntents
import Screens
import SwiftUI
import WidgetKit

/// The widget extension: the lock-screen card of a workout in progress and its Dynamic Island (issue 153). The
/// only place that names WidgetKit (scripts/gateways.txt); what it draws is Screens' (`WorkoutCardView`), from the
/// glance the app hands the Live Activity. It imports SwiftUI as the app's own entry does (`App/ApexApp.swift`):
/// `Widget`, `WidgetBundle` and `WidgetConfiguration` are SwiftUI's.
@main
struct ApexWidgets: WidgetBundle {
    var body: some Widget {
        WorkoutCardWidget()
    }
}

/// The card's Log set button names an intent from Screens: Apple's build reads it for this target through this list.
nonisolated struct ApexWidgetsIntents: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] { [LockScreenIntents.self] }
}

/// Layout 5 on the lock screen; in the island, the mark and the countdown (Ben, 2026-12-01).
struct WorkoutCardWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivity.self) { context in
            WorkoutCardView(glance: context.state, restIsOver: context.isStale, offersLog: true)
                .activityBackgroundTint(WorkoutCardLook.background)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    WorkoutCardView(glance: context.state, restIsOver: context.isStale, offersLog: false)
                }
            } compactLeading: {
                IslandMark()
            } compactTrailing: {
                IslandNumber(glance: context.state, restIsOver: context.isStale)
            } minimal: {
                IslandNumber(glance: context.state, restIsOver: context.isStale)
            }
            .keylineTint(WorkoutCardLook.tint)
        }
    }
}
