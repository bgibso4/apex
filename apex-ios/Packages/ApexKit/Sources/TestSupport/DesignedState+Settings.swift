import Core
import ScreenModels
import Store

// Settings' designed states: the Settings demo as it opens (lb, mi), and with "kg" and "km" tapped.
extension DesignedState {
    @MainActor func settings() -> AppModel {
        // Home as its demo opens, the gear tapped. The version is the demo's sample, so the picture does not change
        // with the build's.
        let programs = ProgramsModel.samples(run: .pillars, today: .mockToday) { store in
            if self == .settingsKilograms {
                try store.setWeightUnit(.kilograms)
                try store.setDistanceUnit(.kilometers)
            }
        }
        let home = HomeModel(programs: programs)
        home.version = "1.0 (42)"
        home.openSettings()
        return AppModel(home: home)
    }
}
