// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TeXsuiteCore",
    platforms: [.macOS("27.0")],
    products: [.library(name: "TeXsuiteCore", targets: ["TeXsuiteCore"])],
    targets: [
        .target(name: "TeXsuiteCore", path: "Sources/TeXsuiteCore", resources: [.copy("Resources/texlive.asc")]),
        .executableTarget(name: "texsuite-tool", dependencies: ["TeXsuiteCore"], path: "Sources/texsuite-tool"),
        .testTarget(name: "TeXsuiteCoreTests", dependencies: ["TeXsuiteCore"], path: "Tests/TeXsuiteCoreTests", resources: [.copy("Fixtures")]),
    ]
)
