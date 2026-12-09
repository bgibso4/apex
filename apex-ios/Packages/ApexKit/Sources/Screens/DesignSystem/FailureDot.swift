import SwiftUI

/// The dot before words that say something failed, in the brighter grey, never red: Settings' Backup row's "Failed"
/// and the Backup card's failure line (`docs/decisions/2026-12-08-backup-screens/page.html`, `.dot`: 7 across,
/// `#C9CAD0`).
struct FailureDot: View {
    private static let size: CGFloat = 7

    var body: some View {
        Circle()
            .fill(Tokens.Color.textSoft)
            .frame(width: Self.size, height: Self.size)
    }
}
