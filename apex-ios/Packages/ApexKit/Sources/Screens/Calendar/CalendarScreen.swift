import ScreenModels
import SwiftUI

/// Calendar, pushed from Home's This week card: the month row (its name, Today while off today's month, ‹ ›), the
/// weekday letters from the day the run's week opens on, then the weeks with the program and block rows between
/// them. History is the glass button at the top right (Locked "History list"). A swipe or an arrow flips the month,
/// which slides in from the side it lies on (Locked "Month flip motion"). A day tapped is picked, and its cards
/// stand under the month (Locked "Day placement"): a done one opens its Session detail, today's and an upcoming one
/// the session's preview (calendar-decisions 8a), pressing as they do; a missed or rest day's opens nothing.
/// Design: Calendar Demo (design/export/app/calendar.dc.html, option 2f), calendar-decisions (the Locked table).
/// The month row's measurements are the demo's (`gap:4px;padding-left:6px`, 44 px targets, `margin-right:-6px`),
/// and so is the letters' gap under them (`padding-bottom:4px`) and a swipe's 40 px.
struct CalendarScreen: View {
    @Bindable var model: CalendarModel
    /// The side the month shown last came in from.
    @State private var edge: HorizontalEdge = .trailing

    private enum Metric {
        static let monthGap: CGFloat = 4
        static let monthLead: CGFloat = 6
        static let target: CGFloat = 44
        static let todayPadding: CGFloat = 8
        static let lettersGap: CGFloat = 4
        static let swipe: CGFloat = 40
        /// A label row's room (`padding:2px 6px 10px`), even above and below once the week under it is counted
        /// (Locked "Label spacing").
        static let label = EdgeInsets(top: 2, leading: 6, bottom: 10, trailing: 6)
        /// The month card's own padding, closer than a card's (the demo's `padding:4px 10px 8px`): the month's 44 pt
        /// arrows and the days' circles bring their own room.
        static let monthCard = EdgeInsets.card(top: 4, bottom: 8, sides: 10)
    }

    var body: some View {
        PushedPage(title: "Calendar") {
            Group {
                switch model.rows {
                case .loaded(let rows):
                    VStack(spacing: Tokens.Spacing.cardGap) {
                        // The month and its weeks on one card (2f).
                        Card(padding: Metric.monthCard) {
                            VStack(alignment: .leading, spacing: 0) {
                                monthRow
                                grid(rows)
                                    .slidesIn(from: edge, on: model.month)
                            }
                        }
                        .contentShape(Rectangle())
                        .gesture(swipe)
                        // The picked day's cards, fading in when another day is picked (Locked "Day card motion").
                        VStack(spacing: Tokens.Spacing.cardGap) {
                            // A card that opens presses (Task 6); a missed or rest day's is no button.
                            ForEach(Array(model.cards.enumerated()), id: \.offset) { index, card in
                                if card.opens {
                                    Button {
                                        model.open(card)
                                    } label: {
                                        CalendarDayCardView(card: card)
                                    }
                                    .buttonStyle(.cardPress)
                                    .accessibilityIdentifier("calendar.card.\(index)")
                                } else {
                                    CalendarDayCardView(card: card)
                                }
                            }
                        }
                        .fadesIn(on: model.selected)
                    }
                case .failed(let failure):
                    StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
        .onAppear(perform: model.appear)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // Home's round glass button, as the Workout tab's way to History.
                Button("History", systemImage: "clock.arrow.circlepath", action: model.openHistory)
                    .tint(Tokens.Color.text)
                    .accessibilityIdentifier("calendar.history")
            }
        }
    }

    private var monthRow: some View {
        HStack(spacing: Metric.monthGap) {
            Text(model.title)
                .font(Tokens.Typography.screenTitle)
                .foregroundStyle(Tokens.Color.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            if model.isOffToday {
                // Sized in the label, so the whole of it takes a tap (issue 378); the button keeps its own style.
                Button {
                    flip(to: .today)
                } label: {
                    Text("Today")
                        .font(Tokens.Typography.buttonSecondary)
                        .foregroundStyle(Tokens.Color.accent)
                        .padding(.horizontal, Metric.todayPadding)
                        .frame(minHeight: Metric.target)
                        .contentShape(.rect)
                }
            }
            HStack(spacing: 0) {
                arrow("chevron.left", label: "Previous month", isEnabled: model.canGoBack) { flip(to: .previous) }
                arrow("chevron.right", label: "Next month", isEnabled: model.canGoForward) { flip(to: .next) }
            }
            .padding(.trailing, -Metric.monthLead)
        }
        .padding(.leading, Metric.monthLead)
    }

    private func arrow(
        _ symbol: String, label: String, isEnabled: Bool, action: @escaping () -> Void
    ) -> some View {
        // Sized in the label, so the whole of it takes a tap (issue 378); the button keeps its own style.
        Button(action: action) {
            Label(label, systemImage: symbol)
                .labelStyle(.iconOnly)
                .font(Tokens.Typography.screenTitle)
                .foregroundStyle(isEnabled ? Tokens.Color.textSecondary : Tokens.Color.borderTop)
                .frame(width: Metric.target, height: Metric.target)
                .contentShape(.rect)
        }
        .disabled(!isEnabled)
    }

    private func grid(_ rows: [CalendarRow]) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(Array(model.letters.enumerated()), id: \.offset) { _, letter in
                    Text(letter)
                        .font(Tokens.Typography.eyebrow)
                        .foregroundStyle(Tokens.Color.textMuted)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.bottom, Metric.lettersGap)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                switch row {
                case .program(let text): RuledLabel(text: text, isMain: true).padding(Metric.label)
                case .block(let text): RuledLabel(text: text).padding(Metric.label)
                case .week(let days):
                    HStack(spacing: 0) {
                        ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                            if let day {
                                Button {
                                    model.pick(day.day)
                                } label: {
                                    CalendarDayCell(day: day, isSelected: day.day == model.selected)
                                }
                                .buttonStyle(.plain)
                                // For the journey's swipe begun on a date.
                                .accessibilityIdentifier("calendar.day")
                            } else {
                                Color.clear.frame(maxWidth: .infinity)
                            }
                        }
                    }
                    // A blank place is as tall as the days beside it, never taller.
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    /// The month's own swipe, held from the page's back swipe (`MonthSwipe`).
    private var swipe: MonthSwipe {
        MonthSwipe { width, height in
            guard abs(width) > abs(height), abs(width) > Metric.swipe else { return }
            if width < 0, model.canGoForward { flip(to: .next) }
            if width > 0, model.canGoBack { flip(to: .previous) }
        }
    }

    private enum Flip { case previous, next, today }

    /// Moves the month, remembering the side the new one lies on for its slide.
    private func flip(to flip: Flip) {
        let before = model.month
        switch flip {
        case .previous: model.previous()
        case .next: model.next()
        case .today: model.backToToday()
        }
        edge = model.month < before ? .leading : .trailing
    }
}
