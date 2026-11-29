import ScreenModels
import SwiftUI

/// The preview's Progression: the main lifts, each with its plan across the program; the accessories; the blocks.
/// A lift opens its sheet and a block its plan. The Accessories row opens nothing yet: its sheet for a program
/// not started is to design. Design: APEX README, Program preview (overview-decisions 15a, 10b, 11a).
struct PreviewProgressionView: View {
    let model: ProgramPreviewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
            switch model.progression {
            case .loaded(let progression): plan(progression)
            case .failed(let failure): StorageFailedView(failure: failure)
            }
            section("Blocks") {
                rows(model.blocks) { block in
                    Button {
                        model.open(block: block.id)
                    } label: {
                        PreviewRow(title: block.name, line: block.note) { chevron }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder private func plan(_ progression: PreviewProgression) -> some View {
        if !progression.lifts.isEmpty {
            section("Main lifts", note: progression.note) {
                rows(progression.lifts) { lift in
                    Button {
                        model.open(lift: lift.id)
                    } label: {
                        PreviewRow(title: lift.name, line: lift.line) { StepLine(steps: lift.steps) }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("lift.\(lift.id)")
                }
            }
        }
        if let accessories = progression.accessories {
            section("Accessories") {
                PreviewRow(title: accessories.title, line: accessories.line) { chevron }
            }
        }
    }

    private func section(_ label: String, note: String? = nil, @ViewBuilder rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
            SectionLabel(text: label, note: note)
            Card(form: .rows) {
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
