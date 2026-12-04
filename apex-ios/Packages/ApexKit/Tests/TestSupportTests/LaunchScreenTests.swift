import Foundation
import Testing

/// The launch screen is the app's ground and nothing else. Its background is a colour in the app's asset catalogue,
/// since `UILaunchScreen` takes only a named colour: a second copy of the token `field-base`, held equal to it here.
struct LaunchScreenTests {
    /// `apex-ios/`, five folders up from this file.
    private static let iosRoot = (1...5).reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }

    @Test func theLaunchBackgroundIsTheFieldBaseToken() throws {
        let tokens =
            try JSONSerialization.jsonObject(
                with: Data(contentsOf: Self.iosRoot.appending(path: "design/tokens.json"))) as? [String: Any]
        let fieldBase = try #require((tokens?["color"] as? [String: Any])?["field-base"] as? String)

        let colorSet =
            try JSONSerialization.jsonObject(
                with: Data(
                    contentsOf: Self.iosRoot.appending(
                        path: "App/Assets.xcassets/LaunchBackground.colorset/Contents.json"))) as? [String: Any]
        let entry = try #require((colorSet?["colors"] as? [[String: Any]])?.first?["color"] as? [String: Any])
        let components = try #require(entry["components"] as? [String: String])
        let hex = try ["red", "green", "blue"].map { name in
            String(format: "%02X", try #require(components[name].flatMap { Int($0.dropFirst(2), radix: 16) }))
        }

        #expect(entry["color-space"] as? String == "srgb")
        #expect(components["alpha"] == "1.000")
        #expect("#" + hex.joined() == fieldBase.uppercased())
    }

    /// The ground alone, no mark (Ben, 2026-12-03, over launch 1b: "with how fast it loads i think maybe no logo").
    @Test func theLaunchScreenIsTheGroundAlone() throws {
        let info =
            try PropertyListSerialization.propertyList(
                from: Data(contentsOf: Self.iosRoot.appending(path: "App/Info.plist")), format: nil) as? [String: Any]
        let launch = try #require(info?["UILaunchScreen"] as? [String: String])

        #expect(launch == ["UIColorName": "LaunchBackground"])
    }
}
