import Training

nonisolated extension Program {
    /// Its focus as tags, one per area, capitalised as the mock draws them ("Hips"): Ben's pick B
    /// (docs/decisions/2026-12-04-focus-tags). Programs' card and the preview's top card both show these.
    var focusTags: [String] { focus.map(\.localizedCapitalized) }
}
