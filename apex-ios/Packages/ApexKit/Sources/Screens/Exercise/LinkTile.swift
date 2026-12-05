import SwiftUI
import UIKit

/// A link's tile (APEX README, "Link previews"): the page's picture, with the play mark on a video's (YouTube,
/// TikTok, an Instagram reel); the system spinner while its fetch is out; else the neutral tile with the link mark
/// (no picture, never fetched, or a picture lost with a restore). Resources' rows and the link sheet draw it.
/// Design: design/export/app/exercise.dc.html, Resources (the tile 84 × 52, radius 6, ringed; the link mark 18; the
/// play mark a 26 disc, `rgba(0,0,0,0.45)`, its triangle 14, nudged 2 right).
struct LinkTile: View {
    var image: Data?
    var isFetching = false
    var showsPlay = false

    /// The tile, 84 × 52: the picture a preview keeps is cut to it (`SystemLinkPreviews`).
    nonisolated static let size = CGSize(width: 84, height: 52)

    private enum Metric {
        static let mark: CGFloat = 18
        static let disc: CGFloat = 26
        static let play: CGFloat = 14
        static let playNudge: CGFloat = 2
    }

    var body: some View {
        RoundedRectangle(cornerRadius: Tokens.Radius.nested)
            .fill(Tokens.Color.tonalFill)
            .frame(width: Self.size.width, height: Self.size.height)
            .overlay { content }
            .clipShape(RoundedRectangle(cornerRadius: Tokens.Radius.nested))
            .overlay {
                RoundedRectangle(cornerRadius: Tokens.Radius.nested).strokeBorder(Tokens.Color.border)
            }
    }

    @ViewBuilder private var content: some View {
        if isFetching {
            ProgressView()
                .tint(Tokens.Color.textSecondary)
        } else if let picture = image.flatMap(UIImage.init(data:)) {
            Image(uiImage: picture)
                .resizable()
                .scaledToFill()
                .frame(width: Self.size.width, height: Self.size.height)
                .overlay {
                    if showsPlay { playMark }
                }
        } else {
            Image(systemName: "link")
                .font(Tokens.Typography.cardName)
                .frame(width: Metric.mark, height: Metric.mark)
                .foregroundStyle(Tokens.Color.textSecondary)
        }
    }

    private var playMark: some View {
        Circle()
            .fill(Tokens.Color.playDisc)
            .frame(width: Metric.disc, height: Metric.disc)
            .overlay {
                Image(systemName: "play.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: Metric.play, height: Metric.play)
                    .foregroundStyle(Tokens.Color.text)
                    .offset(x: Metric.playNudge / 2)
            }
    }
}
