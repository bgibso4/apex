import Core
import Foundation
import OSLog
import ScreenModels
import Screens
import Store
import SwiftUI
import TestSupport
import Training
import UIKit

@main
struct ApexApp: App {
    #if DEBUG
        private static let isDebugBuild = true
    #else
        private static let isDebugBuild = false
    #endif

    /// The app, or why its database could not be opened.
    private let launch: Loaded<AppModel>

    init() {
        let options = LaunchOptions(arguments: CommandLine.arguments, isDebugBuild: Self.isDebugBuild)
        if options.isUITest {
            UIView.setAnimationsEnabled(false)
        }
        do {
            launch = .loaded(try Self.model(stateName: options.stateName))
        } catch {
            // Shown, not only logged, and the app does not stop: the phone has no console, and a launch that
            // ends at once says nothing.
            let failure = StorageFailure(reason: "The database could not be opened: \(error)")
            Logger(subsystem: "com.cadre.apex", category: "App").fault("\(failure.reason, privacy: .public)")
            launch = .failed(failure)
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                switch launch {
                case .loaded(let model): RootScreen(model: model)
                case .failed(let failure): StorageFailedScreen(failure: failure)
                }
            }
            .preferredColorScheme(.dark)
        }
    }

    /// The real app, or the state `-State` names: a designed state, or in a Debug build the real app with the device
    /// lab open at one exhibit. An unknown name stops the app and says which names exist: it never opens some other
    /// state under that name. A designed state never opens the database on disk. Throws when the real app's
    /// database cannot be opened.
    private static func model(stateName: String?) throws -> AppModel {
        guard let stateName else { return try realApp() }
        #if DEBUG
            if let exhibit = LabExhibit(stateName: stateName) {
                let app = try realApp()
                app.lab.open(at: exhibit)
                return app
            }
            let labStates = ". Lab states: \(LabExhibit.allCases.map(\.stateName).joined(separator: ", "))"
        #else
            let labStates = ""
        #endif
        guard let state = DesignedState(rawValue: stateName) else {
            stop(DesignedState.unknownMessage(for: stateName) + labStates)
        }
        return state.appModel()
    }

    /// The app on its own database: `apex.sqlite` in Application Support, which the phone's backup includes.
    /// Throws when the database cannot be opened: it is the source of truth, and there is nothing to run on.
    private static func realApp() throws -> AppModel {
        let store = try Store(.file(URL.applicationSupportDirectory.appending(path: "apex.sqlite")))
        return AppModel(
            home: HomeModel(lastEnded: nil, calendar: .current),
            programs: ProgramsModel(programs: Program.builtIn, storage: store) {
                // Autoupdating: the day follows the phone into another time zone while the app is open.
                Day(.now, in: .autoupdatingCurrent)
            }
        )
    }

    private static func stop(_ message: String) -> Never {
        Logger(subsystem: "com.cadre.apex", category: "App").fault("\(message, privacy: .public)")
        fatalError(message)
    }
}
