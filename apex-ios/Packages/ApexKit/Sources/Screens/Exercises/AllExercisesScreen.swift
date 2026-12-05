import ScreenModels
import SwiftUI
import TestSupport

/// All exercises: every exercise not archived, A–Z under its letter (r1b), with the letter index down the right
/// edge, the search under the bar and the filter at its right (r4a), which opens the rollers (r8c). Pushed from
/// Progress's All exercises card. A row opens its Exercise detail; the Archived row at the foot (16a, 56 tall, 18b)
/// pushes the Archived screen; the floating + (r4a: 56 pt glass, 20 from the right, 21 above the tab bar: the
/// demo's `right:20px;bottom:104px` over its 83 px bar) opens New exercise (r9a).
/// Design: All Exercises Demo (design/export/app/exercises.dc.html), exercises-decisions (Locked rows); plan
/// 2026-12-02-all-exercises. The column is the demo's (`gap:10px`, the screen's padding at the sides), a section
/// its label 8 above its card (`gap:8px;margin-top:4px`), the card `padding:0 16px`; the index 11/600 in the
/// second grey, 13 a line with 1 between (`line-height:13px;gap:1px`), 3 from the right edge. The demo draws it
/// answering no tap (`pointer-events:none`); Ben chose that it jumps when touched and follows a finger dragged down
/// it, as Contacts' does, with a tick for each new letter (2026-12-03, decisions page card 30). The system's own
/// section index needs a `List`, and this page is a column of cards on `PushedPage`, so the drawn index answers.
struct AllExercisesScreen: View {
    @Bindable var model: AllExercisesModel
    /// The letter under a finger on the index; nil when none is, a drag the system cancels included.
    @GestureState private var touched: String?

    private enum Metric {
        static let gap: CGFloat = 10
        static let sectionTop: CGFloat = 4
        static let emptyPadding: CGFloat = 40
        static let dot: CGFloat = 8
        static let indexLine: CGFloat = 13
        static let indexGap: CGFloat = 1
        static let indexEdge: CGFloat = 3
        /// How far left of its letters the index answers a finger: not in the demo (its index answers none), the
        /// letters' own 8 pt being too narrow to find; about Contacts' width, so a scroll by the edge still scrolls.
        static let indexReach: CGFloat = 12
        static let archivedRow: CGFloat = 56
        static let archivedTop: CGFloat = 4
        static let archivedGap: CGFloat = 8
        static let chevron: CGFloat = 12
        static let plus: CGFloat = 56
        static let plusSide: CGFloat = 20
        static let plusBottom: CGFloat = 21
    }

    var body: some View {
        ScrollViewReader { reader in
            page.overlay(alignment: .trailing) { index(reader) }
        }
        .overlay(alignment: .bottomTrailing) { plus }
        .background { ScreenField() }
        .onAppear(perform: model.appear)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // History's glass filter button, blue with a dot while a roller is off All (r4a).
                Button("Filter", systemImage: "slider.horizontal.3") { model.isFiltering = true }
                    .tint(model.filter.isOn ? Tokens.Color.accent : Tokens.Color.text)
                    .overlay(alignment: .topTrailing) {
                        if model.filter.isOn {
                            Circle().fill(Tokens.Color.accent).frame(width: Metric.dot, height: Metric.dot)
                        }
                    }
                    .accessibilityIdentifier("exercises.filter")
            }
        }
        .sheet(isPresented: $model.isFiltering) { ExerciseFilterSheet(filter: $model.filter) }
        .sheet(item: $model.newExercise) { NewExerciseSheet(model: $0) }
    }

    private var page: some View {
        PushedPage(title: "All exercises") {
            VStack(alignment: .leading, spacing: Metric.gap) {
                HistorySearchField(query: $model.search, prompt: "Search exercises", identifier: "exercises.search")
                switch model.page {
                case .loaded(let page):
                    if model.sections.isEmpty {
                        Text("No exercises match this filter.")
                            .font(Tokens.Typography.note)
                            .foregroundStyle(Tokens.Color.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Metric.emptyPadding)
                    }
                    ForEach(model.sections) { section($0) }
                    if let count = page.archivedCount { archivedRow(count) }
                case .failed(let failure): StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            // Room under the last card for the +, so it never covers the Archived row.
            .padding(.bottom, Metric.plus + Metric.plusBottom)
        }
    }

    private func section(_ section: ExerciseSection) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
            SectionLabel(text: section.letter)
            Card(padding: .card(top: 0, bottom: 0)) {
                VStack(spacing: 0) {
                    ForEach(Array(section.rows.enumerated()), id: \.element.id) { place, row in
                        if place > 0 { Hairline() }
                        Button {
                            model.open(row.id)
                        } label: {
                            ExerciseRowView(row: row).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.top, Metric.sectionTop)
        .id(section.letter)
    }

    /// "Archived 3 ›" (16a): the Archived screen's way in, hidden at 0. The demo's row: 14/700 in the second grey,
    /// the count 14/700 grey at the right with the chevron, `gap:8px`, 14 above it (the column's 10 and 4).
    private func archivedRow(_ count: Int) -> some View {
        Button(action: model.openArchived) {
            Card(padding: .card(top: 0, bottom: 0)) {
                HStack(spacing: Metric.archivedGap) {
                    Text("Archived")
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.textSecondary)
                    Spacer()
                    Text("\(count)")
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.textMuted)
                        .monospacedDigit()
                    Image(systemName: "chevron.right")
                        .resizable()
                        .scaledToFit()
                        .font(Tokens.Typography.lead)
                        .frame(width: Metric.chevron, height: Metric.chevron)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
                .frame(minHeight: Metric.archivedRow)
            }
        }
        .buttonStyle(.cardPress)
        .padding(.top, Metric.archivedTop)
        .accessibilityIdentifier("exercises.archived")
    }

    private var plus: some View {
        Button("New exercise", systemImage: "plus", action: model.openNewExercise)
            .labelStyle(.iconOnly)
            .buttonStyle(
                DrawnButtonStyle { label in
                    label
                        .font(Tokens.Typography.screenTitle)
                        .foregroundStyle(Tokens.Color.text)
                        .frame(width: Metric.plus, height: Metric.plus)
                        .glassEffect(.regular.interactive(), in: .circle)
                }
            )
            .padding(.trailing, Metric.plusSide)
            .padding(.bottom, Metric.plusBottom)
            .accessibilityIdentifier("exercises.new")
    }

    private func index(_ reader: ScrollViewProxy) -> some View {
        VStack(spacing: Metric.indexGap) {
            ForEach(AllExercisesPage.index, id: \.self) { letter in
                Text(letter)
                    .font(Tokens.Typography.blockLabel)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .frame(height: Metric.indexLine)
            }
        }
        .padding(.leading, Metric.indexReach)
        .padding(.trailing, Metric.indexEdge)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .updating($touched) { drag, letter, _ in
                    letter = AllExercisesPage.letter(at: drag.location.y, pitch: Metric.indexLine + Metric.indexGap)
                }
        )
        .onChange(of: touched) { _, letter in
            guard let letter else { return }
            if let section = AllExercisesPage.section(for: letter, among: model.sections.map(\.letter)) {
                reader.scrollTo(section, anchor: .top)
            }
        }
        .sensoryFeedback(.selection, trigger: touched) { _, letter in letter != nil }
    }
}

#Preview("exercises.list") {
    RootScreen(model: DesignedState.exercisesList.appModel())
}
