import Foundation
import Testing

/// The lab is for Debug builds: nothing of it may compile into Release. That holds for the sample history too,
/// which empties the database it fills: a Release build is APEX, where Ben's real data lives. No Release build runs
/// in CI, so this holds the line from the sources.
struct LabDebugOnlyTests {
    /// `Packages/ApexKit/Sources`, four folders up from this file and one down.
    private static let sources = (1...4)
        .reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
        .appending(path: "Sources")

    /// Every folder named `Lab` in the package's sources, by its path under `Sources`.
    private static func labFolders() throws -> [String] {
        let walker = try #require(FileManager.default.enumerator(atPath: sources.path))
        return walker.compactMap { $0 as? String }.filter { ($0 as NSString).lastPathComponent == "Lab" }.sorted()
    }

    /// The lab's screens and models, and the sample history's writes and fixture.
    @Test func theLabLivesInTheseFolders() throws {
        #expect(try Self.labFolders() == ["ScreenModels/Lab", "Screens/Lab", "Store/Lab", "TestSupport/Lab"])
    }

    @Test func everyLabFileIsDebugOnly() throws {
        for folder in try Self.labFolders() {
            let files = try FileManager.default
                .contentsOfDirectory(at: Self.sources.appending(path: folder), includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == "swift" }
            let open = try files.filter { file in
                let lines = try String(contentsOf: file, encoding: .utf8).split(separator: "\n")
                return lines.first != "#if DEBUG" || lines.last != "#endif"
            }

            #expect(!files.isEmpty, "\(folder) holds no Swift file")
            #expect(open.map(\.lastPathComponent) == [], "wrap each whole file in #if DEBUG … #endif")
        }
    }
}
