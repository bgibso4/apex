import ScreenModels
import SwiftUI

/// History's filter: the large sheet, its groups each one line (the title with its count, a chevron that turns
/// down when open) opening in place onto its options as pills; Show N sessions pinned at the foot with Reset under
/// it. Picks apply at once; Show closes the sheet. Design: history-decisions, "Filter sheet" (8c), "Filter look"
/// and "From All Exercises turn 9" (the options as pills); the History demo's sheet
/// (design/export/app/history.dc.html: a group's `padding:16px 0` and 44 px title row, its pills `gap:8px` and
/// `margin-top:8px`, each 32 px tall with `padding:0 13px`, 13/600; the foot's `padding:12px 20px 18px` and
/// Reset's 44 px row). A pick plays the selection haptic (APEX README, Haptics).
struct HistoryFilterSheet: View {
    @Bindable var model: HistoryModel

    private enum Metric {
        static let sectionPadding: CGFloat = 16
        /// The title row is 44 tall and overhangs the group's padding by 12 above and below (`margin:-12px 0`).
        static let titleRow: CGFloat = 44
        static let titleOverhang: CGFloat = 12
        /// Under the pills: their `padding-bottom:4px`.
        static let pillsBottom: CGFloat = 4
        static let pillGap: CGFloat = 8
        static let pillHeight: CGFloat = 32
        static let pillPadding: CGFloat = 13
        static let outline: CGFloat = 1
        static let footTop: CGFloat = 12
        static let footSides: CGFloat = 20
        static let footBottom: CGFloat = 18
        static let resetRow: CGFloat = 44
        static let quarterTurn = Angle.degrees(90)
        /// The demo's chevron: a 16 px drawing whose stroke spans about 12.
        static let chevron: CGFloat = 12
    }

    var body: some View {
        SheetFrame(title: "Filter", line: nil) {
            VStack(spacing: 0) {
                ForEach(Array(model.sections.enumerated()), id: \.element.id) { index, section in
                    if index > 0 { Hairline() }
                    group(section)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { foot }
        .sensoryFeedback(.selection, trigger: model.filter)
    }

    private func group(_ section: FilterSection) -> some View {
        // The pills start where the demo's do, 2 pt over the title row's foot (`margin-top:8px` and `padding-top:2px`
        // after the row's own -12): close enough to draw them straight under it.
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(Tokens.Motion.quick) { model.toggle(section.id) }
            } label: {
                HStack {
                    Text(section.title)
                        .font(Tokens.Typography.lead)
                        .foregroundStyle(Tokens.Color.text)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .resizable()
                        .scaledToFit()
                        .font(Tokens.Typography.lead)
                        .frame(width: Metric.chevron, height: Metric.chevron)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .rotationEffect(section.isOpen ? Metric.quarterTurn : .zero)
                }
                .frame(minHeight: Metric.titleRow)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            if section.isOpen {
                FlowRows(spacing: Metric.pillGap) {
                    ForEach(section.options) { option in
                        pill(option, in: section.id)
                    }
                }
            }
        }
        .padding(.top, Metric.sectionPadding - Metric.titleOverhang)
        .padding(
            .bottom,
            section.isOpen ? Metric.sectionPadding + Metric.pillsBottom : Metric.sectionPadding - Metric.titleOverhang)
    }

    private func pill(_ option: FilterSection.Option, in group: FilterSection.Group) -> some View {
        Button {
            model.toggle(option.id, in: group)
        } label: {
            Text(option.name)
                .font(Tokens.Typography.value)
                .foregroundStyle(option.isPicked ? Tokens.Color.text : Tokens.Color.textSecondary)
                .padding(.horizontal, Metric.pillPadding)
                .frame(height: Metric.pillHeight)
                .background(option.isPicked ? Tokens.Color.accentTint : Tokens.Color.tonalFill, in: .capsule)
                .overlay {
                    if option.isPicked {
                        Capsule().strokeBorder(Tokens.Color.accent, lineWidth: Metric.outline)
                    }
                }
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }

    private var foot: some View {
        VStack(spacing: 0) {
            Hairline()
            VStack(spacing: 0) {
                Button(model.showLabel) { model.isFiltering = false }
                    .buttonStyle(.primaryCapsule)
                Button(model.resetLabel, action: model.reset)
                    .font(Tokens.Typography.buttonSecondary)
                    .foregroundStyle(model.filter.isEmpty ? Tokens.Color.textMuted : Tokens.Color.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: Metric.resetRow)
                    .buttonStyle(.plain)
            }
            .padding(.top, Metric.footTop)
            .padding(.horizontal, Metric.footSides)
            .padding(.bottom, Metric.footBottom)
        }
        .background(Tokens.Color.sheet)
    }
}
