// Puts a designed state's recorded picture and its mock side by side, each at its own pixels, their tops level
// (`make compare`).
// Usage, from apex-ios/: swift scripts/compare-snapshot.swift <state>
// Writes build/compare/<state>.png (the app's picture on the left, the mock on the right) and prints the path.
// The two are compared by eye, never matched: the simulator is 402 x 874 points and the mocks 390 x 844. Both are
// drawn at 3 pixels a point and neither is scaled, so a point is as large on one side as on the other and no side
// is resampled. (Scaled to one height, the mock was drawn 3.5% larger than the app, text included, and softened.)
import AppKit
import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

guard CommandLine.arguments.count == 2 else { fail("usage: compare-snapshot.swift <state>") }
let state = CommandLine.arguments[1]
let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

/// The one recorded picture of the state. swift-snapshot-testing names a reference `<test>.<name>.png`, with every
/// run of characters in the name that are not letters, digits or underscores written as a hyphen.
func recordedPicture() -> URL {
    let name = state.replacingOccurrences(of: "\\W+", with: "-", options: .regularExpression)
    let suffix = ".\(name).png"
    let folder = root.appending(path: "SnapshotTests/__Snapshots__")
    let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)?.compactMap { $0 as? URL }
    let matches = (files ?? []).filter { $0.lastPathComponent.hasSuffix(suffix) }
    guard matches.count == 1 else {
        fail(
            matches.isEmpty
                ? "\(state) has no recorded picture under SnapshotTests/__Snapshots__: run make snapshots-record"
                : "\(state) has \(matches.count) recorded pictures: \(matches.map(\.path).sorted())")
    }
    return matches[0]
}

func load(_ url: URL, orFail message: String) -> CGImage {
    guard let image = NSImage(contentsOf: url)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        fail(message)
    }
    return image
}

let picture = load(recordedPicture(), orFail: "the recorded picture of \(state) is not a readable image")
let mock = load(
    root.appending(path: "design/mocks/\(state).png"),
    orFail: "\(state) has no mock at design/mocks/\(state).png: add it to design/states.json and run make mocks")

let height = max(picture.height, mock.height)
let gap = 24
let width = picture.width + gap + mock.width

guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
    let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )
else { fail("cannot create a drawing context") }
context.setFillColor(CGColor(gray: 0.5, alpha: 1))
context.fill(CGRect(x: 0, y: 0, width: width, height: height))
/// Draws an image at its own size with its top at the top of the comparison. The context's origin is at the foot.
func draw(_ image: CGImage, fromLeft left: Int) {
    context.draw(image, in: CGRect(x: left, y: height - image.height, width: image.width, height: image.height))
}
context.interpolationQuality = .none
draw(picture, fromLeft: 0)
draw(mock, fromLeft: picture.width + gap)

let output = root.appending(path: "build/compare/\(state).png")
guard let result = context.makeImage(),
    let png = NSBitmapImageRep(cgImage: result).representation(using: .png, properties: [:])
else { fail("cannot encode the comparison") }
do {
    try FileManager.default.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)
    try png.write(to: output)
} catch {
    fail("cannot write \(output.path): \(error.localizedDescription)")
}
FileHandle.standardOutput.write(Data((output.path + "\n").utf8))
