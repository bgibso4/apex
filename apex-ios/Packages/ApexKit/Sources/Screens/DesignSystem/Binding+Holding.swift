import SwiftUI

extension Binding where Value == Bool {
    /// True while `value` holds something. Set to false, as an alert does when it closes, it empties `value`.
    init<Wrapped: Sendable>(holding value: Binding<Wrapped?>) {
        self.init(
            get: { value.wrappedValue != nil },
            set: { isHolding in
                if !isHolding { value.wrappedValue = nil }
            }
        )
    }
}
