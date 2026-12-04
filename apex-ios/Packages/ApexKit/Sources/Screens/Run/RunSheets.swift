import ScreenModels
import SwiftUI

extension View {
    /// The Run tab's sheets, presented once at the app's root (plan 2026-12-03-runs-everywhere, task 6): Log a run,
    /// Edit run and a run's detail, opened from the tab, Runs or History's run row on any tab. Keeping a run plays
    /// the success haptic.
    func runSheets(_ model: RunModel) -> some View {
        modifier(RunSheets(model: model))
    }
}

private struct RunSheets: ViewModifier {
    @Bindable var model: RunModel

    func body(content: Content) -> some View {
        content
            // One presentation for both sheets: when Edit run takes the detail's place, the system closes the one
            // and opens the other (`sheet(item:)`: a new item replaces the sheet).
            .sheet(item: sheet, onDismiss: model.sheetClosed) { sheet in
                switch sheet {
                case .detail(let detail): RunDetailSheet(model: model, detail: detail)
                case .log(let form): LogRunSheet(form: form)
                }
            }
            .sensoryFeedback(.success, trigger: model.saves)
    }

    /// The sheet open: Log a run or Edit run, else a run's detail. Closed, neither.
    private var sheet: Binding<RunSheet?> {
        Binding {
            model.logging.map(RunSheet.log) ?? model.detail.map(RunSheet.detail)
        } set: { sheet in
            guard sheet == nil else { return }
            model.logging = nil
            model.detail = nil
        }
    }
}

/// What the root presents for the Run tab.
private enum RunSheet: Identifiable {
    case detail(RunDetail)
    case log(RunFormModel)

    var id: AnyHashable {
        switch self {
        case .detail(let detail): detail.id
        case .log(let form): form.id
        }
    }
}
