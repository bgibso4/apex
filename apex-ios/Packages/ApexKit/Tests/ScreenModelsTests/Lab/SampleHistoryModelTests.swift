#if DEBUG
    import ScreenModels
    import Testing

    /// The lab's sample history: each of its two buttons asks in the system's dialog first, then does it and says
    /// what it did, or why it could not.
    struct SampleHistoryModelTests {
        @Test func nothingIsAskedOrDoneAtFirst() {
            let data = FakeSampleData()
            let model = SampleHistoryModel(data: data)

            #expect(model.asking == nil)
            #expect(model.said == nil)
            #expect(data.calls == [])
        }

        @Test func fillingAsksFirstAndDoesNothingUntilConfirmed() {
            let data = FakeSampleData()
            let model = SampleHistoryModel(data: data)

            model.ask(.fill)

            #expect(model.asking == .fill)
            #expect(data.calls == [])
        }

        @Test func aConfirmedFillFillsAndSaysWhatItWrote() {
            let data = FakeSampleData()
            let model = SampleHistoryModel(data: data)

            model.ask(.fill)
            model.confirm(.fill)

            #expect(data.calls == ["fill"])
            #expect(model.asking == nil)
            #expect(model.said == "Filled · 14 workouts of Pillars over 4 weeks")
        }

        @Test func aConfirmedEmptyEmptiesAndSaysSo() {
            let data = FakeSampleData()
            let model = SampleHistoryModel(data: data)

            model.ask(.empty)
            model.confirm(.empty)

            #expect(data.calls == ["empty"])
            #expect(model.said == "Emptied · APEX Dev starts from nothing")
        }

        /// A write that failed is never passed off as done: the failure is shown, and nothing says it was.
        @Test func aFailureIsShownAndNothingSaysDone() {
            let data = FakeSampleData(fails: true)
            let model = SampleHistoryModel(data: data)

            model.confirm(.fill)

            #expect(model.failure != nil)
            #expect(model.said == nil)
        }

        @Test func theDialogsSayWhatGoes() {
            #expect(SampleHistoryModel.Ask.fill.title == "Replace everything in APEX Dev with sample history?")
            #expect(SampleHistoryModel.Ask.fill.action == "Fill")
            #expect(SampleHistoryModel.Ask.empty.title == "Remove everything in APEX Dev?")
            #expect(SampleHistoryModel.Ask.empty.action == "Empty")
        }
    }

    private final class FakeSampleData: SampleData {
        private(set) var calls: [String] = []
        private let fails: Bool

        init(fails: Bool = false) { self.fails = fails }

        func fill() throws -> SampleSummary {
            calls.append("fill")
            if fails { throw FakeFailure() }
            return SampleSummary(program: "Pillars", workouts: 14, weeks: 4)
        }

        func empty() throws {
            calls.append("empty")
            if fails { throw FakeFailure() }
        }
    }

    private struct FakeFailure: Error {}
#endif
