// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "ValuationKit",
    defaultLocalization: "es",
    platforms: [
        .iOS(.v18),
        // Solo para poder ejecutar `swift test` en el Mac; la app es solo iPhone.
        .macOS(.v15),
    ],
    products: [
        .library(name: "ValuationKit", targets: ["ValuationKit"]),
    ],
    targets: [
        .target(name: "ValuationKit"),
        .testTarget(name: "ValuationKitTests", dependencies: ["ValuationKit"]),
    ]
)
