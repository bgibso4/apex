import SwiftUI

/// The overview demo's moss check, 16 px, at the right of what a finished workout did: a done session's row, and a
/// week's row once all its sessions are (design/export/app/program.dc.html). Drawn as a protocol's done circle
/// draws its check: a 14 pt glyph as heavy, smaller.
struct DoneCheck: View {
    var body: some View {
        Image(systemName: "checkmark")
            .font(Tokens.Typography.cardName)
            .imageScale(.small)
            .foregroundStyle(Tokens.Color.moss)
    }
}
