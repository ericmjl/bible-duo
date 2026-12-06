// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "BibleDuoCore",
  products: [
    .library(name: "BibleDuoCore", targets: ["BibleDuoCore"])
  ],
  targets: [
    .target(name: "BibleDuoCore"),
    .testTarget(
      name: "BibleDuoCoreTests",
      dependencies: ["BibleDuoCore"]
    ),
  ],
  swiftLanguageModes: [.v6]
)
