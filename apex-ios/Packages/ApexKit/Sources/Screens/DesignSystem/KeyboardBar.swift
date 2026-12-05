import Core
import SwiftUI

/// The bar above the keys: previous and next at the left when the form has two fields or more, Done at the right,
/// nothing between, each a glass capsule as iOS draws a keyboard's bar, with no fill behind them. It is ours, not
/// SwiftUI's keyboard toolbar: that one floats outside the page, so how far to keep a field from it had to be guessed
/// from what iOS reports of the keyboard, and on Ben's phone (2026-12-03) the guess left Resources' field under it.
/// A page or sheet insets this one at its bottom (`keyboardBarHost()`), so what it scrolls ends at the bar's top and
/// the field being typed in is kept clear of it (`KeyboardClearance`).
/// Design: APEX README, "Forms and editing" › Keyboard (owner 2026-11-09): "The bar above the keys (previous, next,
/// field name, Done)". The field's name is left out: Ben, 2026-12-03, of its capsule in the middle: "what even is the
/// link button? And why is it in the middle of the screen?"; of the glass: "The Done looks good".
struct KeyboardBar: View {
    let form: KeyboardBarModel.Form

    var body: some View {
        HStack(spacing: 0) {
            if form.steps {
                HStack(spacing: 0) {
                    arrow("Previous", systemImage: "chevron.up", enabled: form.canGoBack) { form.step(-1) }
                    arrow("Next", systemImage: "chevron.down", enabled: form.canGoOn) { form.step(1) }
                }
                .glassEffect(.regular.interactive(), in: .capsule)
                .keepsTyping()
            }
            Spacer()
            Button("Done", action: form.done)
                .buttonStyle(
                    DrawnButtonStyle { label in
                        label
                            .font(Tokens.Typography.button)
                            .foregroundStyle(Tokens.Color.accent)
                            .padding(.horizontal, Tokens.Spacing.screenPadding)
                            .frame(minHeight: Tokens.Size.tapTarget)
                            .glassEffect(.regular.interactive(), in: .capsule)
                    }
                )
                .keepsTyping()
        }
        .padding(.horizontal, Tokens.Spacing.screenPadding)
        .frame(maxWidth: .infinity)
    }

    private func arrow(
        _ title: String, systemImage: String, enabled: Bool, action: @escaping () -> Void
    ) -> some View {
        // Drawn in the label, so the whole 44-point box takes a tap (issue 378). `.plain`, not `DrawnButtonStyle`,
        // as Progress's arrows: `.plain` dims a disabled button, as the bar has drawn one at a form's end.
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .font(Tokens.Typography.button)
                .foregroundStyle(enabled ? Tokens.Color.text : Tokens.Color.textMuted)
                .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

/// The form whose field has the keyboard, for the bar of the page or sheet it is on. Nil while none has.
@MainActor
@Observable
final class KeyboardBarModel {
    /// What the bar offers the focused form.
    struct Form {
        /// Which form this is, so that one leaving clears only its own.
        let id: UUID
        /// Whether the form has two fields or more, and so arrows.
        let steps: Bool
        let canGoBack: Bool
        let canGoOn: Bool
        let step: (Int) -> Void
        let done: () -> Void
    }

    var form: Form?

    func leave(_ id: UUID) {
        if form?.id == id { form = nil }
    }
}

extension EnvironmentValues {
    /// The bar of the page or sheet a form is on; nil outside one.
    @Entry var keyboardBar: KeyboardBarModel?
}

/// A page's or sheet's bar: shown at its bottom while one of its forms has the keyboard. Its height, 0 while it is
/// not shown, goes to `height`: a sheet as tall as its content grows by it (`SheetFrame`).
private struct KeyboardBarHost: ViewModifier {
    @Binding var height: CGFloat
    @State private var bar = KeyboardBarModel()

    func body(content: Content) -> some View {
        content
            .environment(\.keyboardBar, bar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    if let form = bar.form { KeyboardBar(form: form) }
                }
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { height = $0 }
            }
    }
}

/// A form telling its page's bar it has the keyboard, and what its arrows and Done do.
private struct KeyboardBarForm: ViewModifier {
    let steps: KeyboardSteps
    /// Changes whenever the form's fields do, so the arrows never walk an old order.
    let order: Int
    /// Moves the keyboard to the field at that place.
    let moveTo: (Int) -> Void
    let done: () -> Void

    @Environment(\.keyboardBar) private var bar
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .onChange(of: [steps.position, steps.count, order], initial: true) { show() }
            .onDisappear { bar?.leave(id) }
    }

    private func show() {
        guard steps.showsBar else {
            bar?.leave(id)
            return
        }
        bar?.form = .init(
            id: id,
            steps: steps.hasArrows,
            canGoBack: steps.target(-1) != nil,
            canGoOn: steps.target(1) != nil,
            step: { offset in steps.target(offset).map(moveTo) },
            done: done
        )
    }
}

/// A one-field form's field, for its clearance: the form has no keys of its own.
private enum OneField: Hashable { case field }

extension View {
    /// Insets the keyboard's bar at the bottom of this page's or sheet's scroll view while one of its forms types,
    /// telling `height` how tall it is (0 while it is not shown).
    func keyboardBarHost(height: Binding<CGFloat> = .constant(0)) -> some View {
        modifier(KeyboardBarHost(height: height))
    }

    /// A form's keyboard: the bar's arrows walk `order`, Done ends typing, and the focused field is kept clear of the
    /// bar (`KeyboardClearance`). Mark each field `keyboardClearField(_:)`. Every field goes through one of these two
    /// (`scripts/tests/keyboard-fields.bats`): Log a run's bar of its own drew no Done on Ben's phone.
    func keyboardForm<Key: Hashable>(_ focus: FocusState<Key?>.Binding, order: [Key]) -> some View {
        keyboardClearance(focus.wrappedValue)
            .modifier(
                KeyboardBarForm(
                    steps: KeyboardSteps(
                        position: focus.wrappedValue.flatMap(order.firstIndex(of:)), count: order.count),
                    order: order.hashValue,
                    moveTo: { focus.wrappedValue = order[$0] },
                    done: { focus.wrappedValue = nil }
                )
            )
    }

    /// A one-field form's keyboard: the bar with Done alone, and the field kept clear of it. Mark the field
    /// `keyboardClearField()`.
    func keyboardForm(_ typing: FocusState<Bool>.Binding) -> some View {
        keyboardClearance(typing.wrappedValue ? OneField.field : nil)
            .modifier(
                KeyboardBarForm(
                    steps: KeyboardSteps(position: typing.wrappedValue ? 0 : nil, count: 1),
                    order: 0,
                    moveTo: { _ in },
                    done: { typing.wrappedValue = false }
                )
            )
    }

    /// Marks a one-field form's field for the clearance around it.
    func keyboardClearField() -> some View { keyboardClearField(OneField.field) }
}
