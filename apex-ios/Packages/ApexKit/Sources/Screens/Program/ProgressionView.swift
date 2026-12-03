import ScreenModels
import SwiftUI

/// A program's Progression: the main lifts, each with its plan across the program; the accessories; the blocks.
/// A lift opens its sheet, the Accessories row theirs and a block its plan. Design: APEX README,
/// Program preview and Program overview (overview-decisions 3a, 15a, 10b, 11a).
struct ProgressionView: View {
    let content: ProgramContentModel

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
            switch content.progression {
            case .loaded(let progression): plan(progression)
            case .failed(let failure): StorageFailedView(failure: failure)
            }
            section("Blocks") {
                rows(content.blockRows) { block in
                    Button {
                        content.open(block: block.id)
                    } label: {
                        ProgressionRow(title: block.name, line: block.line, isLineAccented: block.isCurrent) { chevron }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder private func plan(_ progression: ProgramProgression) -> some View {
        if !progression.lifts.isEmpty {
            section("Main lifts", note: progression.note) {
                rows(progression.lifts) { lift in
                    Button {
                        content.open(lift: lift.id)
                    } label: {
                        ProgressionRow(title: lift.name, line: lift.line) {
                            StepLine(steps: lift.steps, current: lift.currentStep)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("lift.\(lift.id)")
                }
            }
        }
        if let accessories = progression.accessories {
            section("Accessories") {
                Button {
                    content.openAccessories()
                } label: {
                    ProgressionRow(title: accessories.title, line: accessories.line) { chevron }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func section(_ label: String, note: String? = nil, @ViewBuilder rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
            SectionLabel(text: label, note: note)
            Card(padding: .cardRows) {
                VStack(spacing: 0, content: rows)
            }
        }
    }

    /// A row per item, a hairline between each two.
    private func rows<Item: Identifiable>(
        _ items: [Item], @ViewBuilder row: @escaping (Item) -> some View
    ) -> some View {
        ForEach(items) { item in
            if item.id != items.first?.id {
                Hairline()
            }
            row(item)
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(Tokens.Typography.helper)
            .foregroundStyle(Tokens.Color.textMuted)
    }
}
