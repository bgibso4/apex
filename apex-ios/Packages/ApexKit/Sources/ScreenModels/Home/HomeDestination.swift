/// A screen pushed over Home, inside the Home tab.
public nonisolated enum HomeDestination: Hashable, Sendable {
    case programs
    /// A program's preview, with the model of that screen: it lives as long as the screen is on the path.
    case preview(ProgramPreviewModel)
}
