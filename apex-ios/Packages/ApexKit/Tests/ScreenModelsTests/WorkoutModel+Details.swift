import ScreenModels

extension WorkoutModel {
    /// The Session details pushed over the tab, in order.
    var details: [SessionDetailModel] {
        path.compactMap { if case .sessionDetail(let detail) = $0 { detail } else { nil } }
    }
}
