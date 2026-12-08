#if DEBUG
    import ScreenModels
    import Testing

    struct LabExhibitTests {
        @Test func anExhibitsStateNameIsLabThenItsName() {
            #expect(LabExhibit.motion.stateName == "lab.motion")
            #expect(LabExhibit.press.stateName == "lab.press")
            #expect(LabExhibit.haptics.stateName == "lab.haptics")
            #expect(LabExhibit.history.stateName == "lab.history")
            #expect(LabExhibit.charts.stateName == "lab.charts")
            #expect(LabExhibit.sheets.stateName == "lab.sheets")
            #expect(LabExhibit.swapList.stateName == "lab.swapList")
            #expect(LabExhibit.backup.stateName == "lab.backup")
        }

        @Test func anExhibitIsFoundByItsStateName() {
            #expect(LabExhibit.allCases.allSatisfy { LabExhibit(stateName: $0.stateName) == $0 })
        }

        @Test func anyOtherNameIsNoExhibit() {
            let found = ["lab.nope", "lab", "motion", "home.noProgram"].compactMap(LabExhibit.init(stateName:))

            #expect(found == [])
        }
    }
#endif
