// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TeXquoinCore",
    platforms: [.macOS("27.0")],
    products: [.library(name: "TeXquoinCore", targets: ["TeXquoinCore"])],
    targets: [
        .target(name: "TeXquoinCore", path: "Sources/TeXquoinCore", resources: [.copy("Resources/texlive.asc")]),
        .executableTarget(name: "texquoin-tool", dependencies: ["TeXquoinCore"], path: "Sources/texquoin-tool"),
        .testTarget(name: "TeXquoinCoreTests", dependencies: ["TeXquoinCore"], path: "Tests/TeXquoinCoreTests", resources: [.copy("Fixtures")]),
    ]
)
