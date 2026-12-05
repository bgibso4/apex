import Foundation

/// What a page says of itself for Resources' row (APEX README, "Link previews"): its title and a picture, either of
/// which it may lack. The picture is a JPEG already cut to the row's tile at 3× by whoever fetched it, so nothing else
/// in the app sees an image framework.
public struct LinkPreview: Equatable, Sendable {
    public let title: String?
    public let image: Data?

    public init(title: String?, image: Data?) {
        self.title = title
        self.image = image
    }

    /// A fetch that found nothing, or failed: kept as fetched, and the row stays as it was.
    public static let nothing = Self(title: nil, image: nil)
}
