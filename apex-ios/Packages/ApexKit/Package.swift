// swift-tools-version: 6.4
import PackageDescription

// Settings shared by every module. ScreenModels and Screens add `.defaultIsolation(MainActor.self)`.
let moduleSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]
let mainActorSettings = moduleSettings + [.defaultIsolation(MainActor.self)]
let grdb = Target.Dependency.product(name: "GRDB", package: "GRDB.swift")

let package = Package(
    name: "ApexKit",
    platforms: [.iOS(.v27), .macOS(.v27)],
    products: [
        .library(name: "Core", targets: ["Core"]),
        .library(name: "Training", targets: ["Training"]),
        .library(name: "Store", targets: ["Store"]),
        .library(name: "ScreenModels", targets: ["ScreenModels"]),
        .library(name: "Screens", targets: ["Screens"]),
        .library(name: "TestSupport", targets: ["TestSupport"]),
        .library(name: "Whoop", targets: ["Whoop"]),
    ],
    dependencies: [
        // Imported by Store and its tests only: Store is its gateway (scripts/gateways.txt).
        .package(url: "https://github.com/groue/GRDB.swift", exact: "7.12.0")
    ],
    targets: [
        .target(name: "Core", swiftSettings: moduleSettings),
        .target(name: "Training", dependencies: ["Core"], swiftSettings: moduleSettings),
        // Store implements the storage protocols Training defines. It never depends on ScreenModels.
        .target(name: "Store", dependencies: ["Core", "Training", grdb], swiftSettings: moduleSettings),
        // WHOOP's gateway: its web API, the Worker and the Keychain. Only the app and its tests import it.
        .target(name: "Whoop", dependencies: ["Core", "Training"], swiftSettings: moduleSettings),
        .target(name: "ScreenModels", dependencies: ["Core", "Training"], swiftSettings: mainActorSettings),
        .target(
            name: "TestSupport",
            dependencies: ["Core", "Training", "Store", "ScreenModels"],
            swiftSettings: moduleSettings
        ),
        .target(
            name: "Screens",
            dependencies: ["Core", "ScreenModels", "TestSupport"],
            resources: [.process("DesignSystem/Generated/Resources")],
            swiftSettings: mainActorSettings
        ),
        .testTarget(name: "CoreTests", dependencies: ["Core"], swiftSettings: moduleSettings),
        .testTarget(name: "TrainingTests", dependencies: ["Core", "Training"], swiftSettings: moduleSettings),
        .testTarget(
            name: "StoreTests",
            dependencies: ["Core", "Training", "Store", grdb],
            // The schema the migrations must add up to: read by MigrationTests from its place in the sources.
            exclude: ["schema.sql"],
            swiftSettings: moduleSettings
        ),
        .testTarget(
            name: "ScreenModelsTests",
            dependencies: ["Core", "Training", "Store", "ScreenModels", "TestSupport"],
            swiftSettings: mainActorSettings
        ),
        // The real store in memory, where WHOOP's days are saved: storage is never faked.
        .testTarget(
            name: "WhoopTests", dependencies: ["Core", "Training", "Store", "Whoop"], swiftSettings: moduleSettings),
        .testTarget(
            name: "TestSupportTests",
            dependencies: ["Training", "ScreenModels", "TestSupport"],
            swiftSettings: mainActorSettings
        ),
    ]
)
