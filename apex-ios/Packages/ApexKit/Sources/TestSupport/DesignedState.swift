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
    case overviewWeeks = "overview.weeks"
    case overviewProgression = "overview.progression"
    case overviewLift = "overview.lift"
    case overviewBlock = "overview.block"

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
                    programs: .samples(run: .pillars, today: .mockToday),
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
        case .overviewWeeks:
            return pillarsOverview { _ in }
        case .overviewProgression:
            return pillarsOverview { $0.content.tab = .progression }
        case .overviewLift:
            return pillarsOverview { overview in
                overview.content.tab = .progression
                overview.content.open(lift: "back-squat")
            }
        case .overviewBlock:
            // Strength, a block ahead: the block the run is in would show So far, which waits for logged sessions.
            return pillarsOverview { overview in
                overview.content.tab = .progression
                overview.content.open(block: 1)
            }
        }
    }

    /// The overview demo: Pillars in week 3 of 11, opened from Home's card, and the demo's est. 1RMs stored.
    /// `arrange` puts the overview where the state's mock has it.
    @MainActor private func pillarsOverview(_ arrange: (ProgramOverviewModel) -> Void) -> AppModel {
        let home = HomeModel(
            programs: .samples(run: .pillars, maxes: Program.overviewSampleMaxes, today: .mockToday),
            lastEnded: nil,
            calendar: .gmt
        )
        home.openOverview()
        guard case .overview(let overview) = home.path.last else {
            fatalError("The fixture overview of Pillars did not open: \(home.path)")
        }
        arrange(overview)
        return AppModel(home: home)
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
        home.open(program: "summit")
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

extension ProgramRun {
    /// The demos' run: Pillars from Monday 2026-08-03.
    fileprivate static let pillars = ProgramRun(programID: "pillars", startedOn: .fixture("2026-08-03"))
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
