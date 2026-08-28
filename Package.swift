// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "QuotaRosette",
  platforms: [.macOS(.v13)],
  products: [
    .library(name: "UsageCore", targets: ["UsageCore"]),
    .executable(name: "usage-monitor", targets: ["usage-monitor"]),
    .executable(name: "UsageMonitorApp", targets: ["UsageMonitorApp"]),
  ],
  dependencies: [
    .package(url: "https://github.com/LebJe/TOMLKit.git", from: "0.5.0")
  ],
  targets: [
    .systemLibrary(name: "CSQLite"),
    .target(
      name: "UsageCore",
      dependencies: ["CSQLite", .product(name: "TOMLKit", package: "TOMLKit")],
      linkerSettings: [.linkedFramework("Security")]
    ),
    .executableTarget(name: "usage-monitor", dependencies: ["UsageCore"]),
    .executableTarget(
      name: "UsageMonitorApp",
      dependencies: ["UsageCore"],
      linkerSettings: [.linkedFramework("ServiceManagement")]
    ),
    .testTarget(name: "UsageCoreTests", dependencies: ["UsageCore", "CSQLite"]),
    .testTarget(
      name: "UsageMonitorAppTests",
      dependencies: ["UsageMonitorApp", "UsageCore"]
    ),
  ]
)
