// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "FetchPup", platforms: [.macOS(.v13)], targets: [
    .executableTarget(name: "FetchPup", path: "Sources"),
    .testTarget(name: "FetchPupTests", dependencies: ["FetchPup"], path: "Tests")
])
