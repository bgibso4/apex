import ScreenModels
import SwiftUI

/// The Program review (design/export/app/review.dc.html; plan 2026-12-03-program-review): full screen over the app,
/// dark with a moss glow, the bars and ✕ at the top, one frame at a time, and View program summary at the foot (none
/// on a replay, which came from the summary: h-story-replay). A
/// tap on the right half of the frames goes on, on the left half back; "and N more" and the button take their own.
/// The measurements are the demo's, its phone 390 × 844.
struct ProgramReviewScreen: View {
    let model: ProgramReviewModel
    /// A tap has moved between frames: from then on a frame rises on the tap's curve (r2), the first having risen
    /// after the ground came in (r1).
    @State private var hasMoved = false

    /// The frames' sides and foot (`padding:0 28px 48px`), the button's too.
    private static let sides: CGFloat = 28
    private static let foot: CGFloat = 48
    /// The button (`height:50px`), whose room every frame keeps at its foot.
    private static let buttonHeight: CGFloat = 50
    /// The frames start under the header (`top:120px`, the header's row ending at 113).
    private static let underHeader: CGFloat = 7
    /// Frame 1 rises once the ground has started to come in (r1).
    private static let firstRise = Tokens.Motion.rise.delay(Tokens.Motion.Duration.reviewFirstRiseDelay)

    var body: some View {
        VStack(spacing: 0) {
            ReviewHeader(title: title, frame: model.frame, count: model.frameCount, close: model.close)
            frames
                .padding(.top, Self.underHeader)
        }
        .background { ReviewGround() }
    }

    private var title: String {
        guard case .loaded(let review) = model.page else { return "" }
        return review.title
    }

    @ViewBuilder private var frames: some View {
        switch model.page {
        case .failed(let failure):
            StorageFailedView(failure: failure)
        case .loaded(let review):
            GeometryReader { area in
                ZStack(alignment: .bottom) {
                    if review.frames.indices.contains(model.frame) {
                        frame(review.frames[model.frame])
                            .padding(.horizontal, Self.sides)
                            .padding(.bottom, Self.foot)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .risesIn(on: hasMoved ? Tokens.Motion.reviewFrameRise : Self.firstRise)
                            .id(model.frame)
                    }
                    if model.hasSummaryButton { summaryButton }
                }
                .contentShape(Rectangle())
                .onTapGesture { location in
                    hasMoved = true
                    if location.x < area.size.width / 2 { model.previous() } else { model.next() }
                }
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }

    @ViewBuilder private func frame(_ frame: ProgramReview.Frame) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)
            switch frame {
            case .program(let opening): ReviewOpening(opening: opening)
            case .story(let story):
                ReviewStory(story: story, recordsOpen: model.recordsOpen, openRecords: model.openRecords)
            case .end(let eyebrow): ReviewEnd(eyebrow: eyebrow)
            }
            Spacer(minLength: 0)
            if case .program = frame { ReviewOpening.tapToContinue }
            Color.clear.frame(height: Self.buttonHeight)
        }
    }

    /// Grey on every frame, blue on the last.
    private var summaryButton: some View {
        let last = model.isOnLastFrame
        return Button(action: model.viewSummary) {
            Text("View program summary")
                .font(last ? Tokens.Typography.button : Tokens.Typography.lead)
                .foregroundStyle(last ? Tokens.Color.onAccent : Tokens.Color.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: Self.buttonHeight)
                .background(
                    last ? Tokens.Color.accent : .clear,
                    in: RoundedRectangle(cornerRadius: Tokens.Radius.card)
                )
                .contentShape(Rectangle())
                // Blue on the last frame, grey off it, its tint fading (NEEDS BEN 4).
                .animation(Tokens.Motion.reviewButtonTint, value: last)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Self.sides)
        .padding(.bottom, Self.foot)
    }
}
