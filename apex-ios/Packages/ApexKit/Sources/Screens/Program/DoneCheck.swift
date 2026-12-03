import SwiftUI

/// The overview demo's moss check, 16 px, at the right of what a finished workout did: a done session's row
/// (design/export/app/program.dc.html; a closed week's row has none: Ben, 2026-12-03). Drawn as a protocol's done circle
/// draws its check: a 14 pt glyph as heavy, smaller.
struct DoneCheck: View {
    var body: some View {
        Image(systemName: "checkmark")
            .font(Tokens.Typography.cardName)
            .imageScale(.small)
            .foregroundStyle(Tokens.Color.moss)
    }
}
