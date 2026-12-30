// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Relay",
  platforms: [
    .macOS(.v13),
  ],
  products: [
    .library(name: "Relay", targets: ["Relay"]),
  ],
  dependencies: [
    .package(url: "https://github.com/swiftlang/swift-subprocess.git", from: "1.0.0"),
  ],
  targets: [

    .target(
      name: "Relay",
      dependencies: [
        .product(name: "Subprocess", package: "swift-subprocess"),
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency"),
      ],
    ),

    .testTarget(
      name: "RelayTests",
      dependencies: ["Relay"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency"),
      ],
    ),
  ]
)
