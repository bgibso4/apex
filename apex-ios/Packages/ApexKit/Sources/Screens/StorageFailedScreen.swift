import ScreenModels
import SwiftUI

/// What the app shows in place of everything when its database cannot be opened at launch: there is nothing to run
/// on, and the phone has no console to say why.
public struct StorageFailedScreen: View {
    private let failure: StorageFailure

    public init(failure: StorageFailure) {
        self.failure = failure
    }

    public var body: some View {
        StorageFailedView(failure: failure)
            .background { ScreenField() }
    }
}
