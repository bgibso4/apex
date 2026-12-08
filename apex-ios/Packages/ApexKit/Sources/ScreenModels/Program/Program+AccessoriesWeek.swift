import Training

nonisolated extension Program {
    /// The week Progression's Accessories row and the sheet it opens both speak of, so the row's count is the
    /// sheet's rows (J10): the week a run is in; with no run, or outside its weeks, the first week of the first block
    /// with accessory work; week 1 for a program whose blocks state none.
    func accessoriesWeek(during progress: RunProgress?) -> Int {
        progress?.week ?? blocks.firstIndex { $0.accessories != nil }.map { weeks(ofBlock: $0).lowerBound } ?? 1
    }
}
