// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Relay",
  products: [
    .library(name: "Relay", targets: ["Relay"]),
  ],
  targets: [

    .target(
      name: "Relay",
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
