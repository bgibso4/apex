#if DEBUG
    import ScreenModels
    import Testing

    /// The lab's trial switch for Swap's list (Ben, 2026-12-07: "might actually want to check the cards like we had
    /// before for everything"): flat rows, as main draws it, or the lettered cards Swap drew before #396.
    struct SwapListStyleTests {
        private let fixture: LiveFixture

        init() throws {
            fixture = try LiveFixture()
        }

        @Test func flatRowsIsWhatMainDraws() {
            #expect(SwapListStyle.standard == .flatRows)
            #expect(SwapListStyle(rawValue: "nope") == nil)
            #expect(SwapListStyle.allCases.map(\.title) == ["Flat rows", "Cards"])
        }

        @Test func theCardsAreTheListsExercisesAToZUnderTheirLetters() throws {
            let (_, live) = try fixture.started()
            live.swapTapped("barbell-row")
            let picker = try #require(live.picker)
            let sections = picker.letterSections

            // A to Z, then `#` for names that start with no letter (the built-in "90/90 Hip Switch"), as All exercises
            // lists them.
            let letters = sections.map(\.letter).filter { $0 != "#" }
            #expect(letters == letters.sorted())
            #expect(sections.last?.letter == "#")
            #expect(
                sections.dropLast().allSatisfy { section in
                    section.rows.allSatisfy { $0.name.hasPrefix(section.letter) }
                })
            #expect(Set(sections.flatMap(\.rows).map(\.id)) == Set(picker.list.flatMap(\.rows).map(\.id)))
        }

        @Test func theCardsLeaveOutWhatTheWorkoutHoldsAndFollowTheSearch() throws {
            let (_, live) = try fixture.started()
            live.swapTapped("barbell-row")
            var picker = try #require(live.picker)
            let ids = picker.letterSections.flatMap(\.rows).map(\.id)
            #expect(!ids.contains("barbell-row"))
            #expect(!ids.contains("hammer-curl"))

            picker.search = "pulldown"
            #expect(picker.letterSections.map(\.letter) == ["L"])
            #expect(picker.letterSections.flatMap(\.rows).map(\.id) == ["lat-pulldown"])
        }
    }
#endif
