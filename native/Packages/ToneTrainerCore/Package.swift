// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "ToneTrainerCore",
  defaultLocalization: "de",
  platforms: [
    .iOS(.v18),
    .macOS(.v15),
  ],
  products: [
    .library(name: "PracticeDomain", targets: ["PracticeDomain"]),
    .library(name: "InstrumentProfiles", targets: ["InstrumentProfiles"]),
    .library(name: "AudioEngine", targets: ["AudioEngine"]),
    .library(name: "SignalAnalysis", targets: ["SignalAnalysis"]),
    .library(name: "PracticeEngine", targets: ["PracticeEngine"]),
    .library(name: "Persistence", targets: ["Persistence"]),
    .library(name: "DesignSystem", targets: ["DesignSystem"]),
  ],
  targets: [
    .target(name: "PracticeDomain"),
    .target(
      name: "InstrumentProfiles",
      dependencies: ["PracticeDomain"]
    ),
    .target(
      name: "AudioEngine"
    ),
    .target(
      name: "SignalAnalysis",
      dependencies: ["PracticeDomain", "InstrumentProfiles", "AudioEngine"]
    ),
    .target(
      name: "PracticeEngine",
      dependencies: [
        "PracticeDomain",
        "InstrumentProfiles",
        "AudioEngine",
        "SignalAnalysis",
      ]
    ),
    .target(
      name: "Persistence",
      dependencies: ["PracticeDomain"]
    ),
    .target(
      name: "DesignSystem",
      dependencies: ["PracticeDomain"]
    ),
    .testTarget(
      name: "PracticeDomainTests",
      dependencies: ["PracticeDomain"]
    ),
    .testTarget(
      name: "InstrumentProfilesTests",
      dependencies: ["InstrumentProfiles", "PracticeDomain"]
    ),
    .testTarget(
      name: "AudioEngineTests",
      dependencies: ["AudioEngine"]
    ),
    .testTarget(
      name: "SignalAnalysisTests",
      dependencies: ["SignalAnalysis", "AudioEngine", "InstrumentProfiles", "PracticeDomain"]
    ),
    .testTarget(
      name: "PracticeEngineTests",
      dependencies: [
        "PracticeEngine", "PracticeDomain", "SignalAnalysis", "AudioEngine", "Persistence",
      ]
    ),
    .testTarget(
      name: "PersistenceTests",
      dependencies: ["Persistence", "PracticeDomain"]
    ),
  ],
  swiftLanguageModes: [.v6]
)
