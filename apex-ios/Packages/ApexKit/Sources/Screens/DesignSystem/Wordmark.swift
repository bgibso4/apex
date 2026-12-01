import CoreText
import OSLog
import SwiftUI
import UIKit

/// The APEX wordmark: the logo mark, which stands for the A, then "PEX" in Exo 2 ExtraBold. Home's title: large in
/// the page, and small in the bar once the large one has scrolled away.
/// Design: APEX README, Type and Large titles ("Home's wordmark: 34px … then 17px centered on the gear's row"). The
/// small one is 20 pt, a little larger than that (Ben, 2026-11-30: design/README.md, "Decided by Ben"). The
/// proportions are the Home demo's (`markGap` and `markLs` in design/export/app/home.dc.html).
struct Wordmark: View {
    /// Where the wordmark is drawn.
    enum Place {
        /// The tab's large title, on the row `TabPage` gives it.
        case title
        /// The small one, in the bar.
        case bar
    }

    var place = Place.title

    /// The gap after the mark and the letters' tracking, as shares of the size.
    private static let gapShare = 0.14
    private static let trackingShare = 0.045

    /// Exo 2 comes with the module, not the system, so it is registered the first time the wordmark is drawn.
    /// The file is a variable font: ExtraBold is one of its named weights.
    private static let fontName: String = {
        let file = Bundle.module.url(forResource: "Exo2-ExtraBold", withExtension: "ttf")
        if file.map({ CTFontManagerRegisterFontsForURL($0 as CFURL, .process, nil) }) != true {
            Logger(subsystem: "com.cadre.apex", category: "Screens").error("The wordmark's font did not register")
        }
        return "Exo2-Regular_ExtraBold"
    }()

    /// SwiftUI's `Image(_:bundle:)` reads only asset catalogs. The mark is a loose file, so UIKit loads it.
    private static let mark = UIImage(named: "logo-mark", in: .module, with: nil).map(Image.init(uiImage:))

    private var size: CGFloat {
        switch place {
        case .title: Tokens.Size.wordmark
        case .bar: Tokens.Size.wordmarkSmall
        }
    }

    var body: some View {
        HStack(spacing: (size * Self.gapShare).rounded()) {
            Self.mark?
                .resizable()
                .scaledToFit()
                .frame(height: size)
            Text(verbatim: "PEX")
                .font(Font.custom(Self.fontName, fixedSize: size))
                .tracking(size * Self.trackingShare)
                .foregroundStyle(Tokens.Color.text)
        }
    }
}
