// swift-tools-version: 5.9
import PackageDescription

// Platform list extended so Provenance's multiplatform package graph can
// resolve this local package. Driver sources are unchanged from
// DuoModder/NX2Apple branch steam-controller.
let package = Package(
    name: "SteamControllerKit",
    platforms: [
        .iOS(.v17),
        .tvOS(.v17),
        .watchOS(.v9),
        .macOS(.v12),
        .macCatalyst(.v17),
        .visionOS(.v1),
    ],
    products: [
        .library(name: "SteamControllerKit", targets: ["SteamControllerKit"]),
    ],
    targets: [
        .target(name: "SteamControllerKit"),
        .testTarget(name: "SteamControllerKitTests", dependencies: ["SteamControllerKit"]),
    ]
)
