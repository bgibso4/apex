import ScreenModels
import SwiftUI

extension View {
    /// Says a write that failed, while `failure` holds one: Apple's own alert, never a drawn one (APEX README,
    /// Forms and editing). `title` names what was tried; the message is the reason as the store gave it.
    func failureAlert(_ title: String, failure: Binding<StorageFailure?>) -> some View {
        alert(title, isPresented: Binding(holding: failure), presenting: failure.wrappedValue) { _ in
            Button("OK", role: .cancel) {}
        } message: { failure in
            Text(failure.reason)
        }
    }
}
