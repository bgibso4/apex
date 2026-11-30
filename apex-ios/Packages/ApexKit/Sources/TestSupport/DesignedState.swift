import Core
import Foundation
import ScreenModels
import Training

/// The Swift side of the state catalog: every state Ben designed, by the name `design/states.json` gives it.
/// One case drives the state's picture test, its preview and `make run STATE=`.
public enum DesignedState: String, CaseIterable, Sendable {
    case homeNoProgram = "home.noProgram"
    case programsActive = "programs.active"
    case previewWeeks = "preview.weeks"
    case previewProgression = "preview.progression"
    case previewLift = "preview.lift"
    case previewBlock = "preview.block"

    /// The screen the state belongs to: the part of its name before the dot.
    public var screen: String { String(rawValue.prefix { $0 != "." }) }

    /// What to say when a state is asked for by a name that is not one.
    public static func unknownMessage(for name: String) -> String {
        "Unknown state \(name). Known states: \(allCases.map(\.rawValue).joined(separator: ", "))"
    }

    /// The app as the state's mock shows it.
    @MainActor public func appModel() -> AppModel {
        switch self {
        case .homeNoProgram:
            return AppModel(home: HomeModel(programs: .samples(today: .mockToday), lastEnded: .pillars, calendar: .gmt))
        case .programsActive:
            // The Library demo: Pillars in week 3 of 11, pushed over Home.
            return AppModel(
                home: HomeModel(
                    programs: .samples(
                        run: ProgramRun(programID: "pillars", startedOn: .fixture("2026-08-03")), today: .mockToday),
                    lastEnded: nil,
                    calendar: .gmt,
                    path: [.programs]
                )
            )
        case .previewWeeks:
            return summitPreview { _ in }
        case .previewProgression:
            return summitPreview { $0.content.tab = .progression }
        case .previewLift:
            return summitPreview { preview in
                preview.content.tab = .progression
                preview.content.open(lift: "back-squat")
            }
        case .previewBlock:
            return summitPreview { preview in
                preview.content.tab = .progression
                preview.content.open(block: 0)
            }
        }
    }

    /// The preview demo: Summit, opened from Programs with no program active, and the demo's est. 1RMs stored.
    /// `arrange` puts the preview where the state's mock has it.
    @MainActor private func summitPreview(_ arrange: (ProgramPreviewModel) -> Void) -> AppModel {
        let home = HomeModel(
            programs: .samples(maxes: Program.sampleMaxes, today: .mockToday),
            lastEnded: nil,
            calendar: .gmt,
            path: [.programs]
        )
        home.openPreview(of: "summit")
        guard case .preview(let preview) = home.path.last else {
            fatalError("The fixture preview of Summit did not open: \(home.path)")
        }
        arrange(preview)
        return AppModel(home: home)
    }
}

extension EndedProgram {
    /// The demo's `Ended` state: "Pillars ended Aug 20". Noon on 2026-08-20 GMT.
    fileprivate static let pillars = EndedProgram(name: "Pillars", endedOn: Date(timeIntervalSince1970: 1_787_227_200))
}

extension Day {
    /// The day the mocks are drawn on: Thursday 2026-08-20.
    fileprivate static let mockToday = Day.fixture("2026-08-20")
}

extension Calendar {
    /// Fixed, so a state's dates read the same on every machine.
    fileprivate static let gmt: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
}
