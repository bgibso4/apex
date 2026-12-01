import SwiftUI
import UIKit

/// The APEX logo mark, which stands for the A: alone in the Dynamic Island (issue 153), and before "PEX" in the
/// wordmark.
struct LogoMark: View {
    let height: CGFloat

    /// SwiftUI's `Image(_:bundle:)` reads only asset catalogs. The mark is a loose file, so UIKit loads it.
    private static let image = UIImage(named: "logo-mark", in: .module, with: nil).map(Image.init(uiImage:))

    var body: some View {
        Self.image?
            .resizable()
            .scaledToFit()
            .frame(height: height)
    }
}
