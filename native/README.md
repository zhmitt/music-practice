# ToneTrainer Native

Apple-first SwiftUI rebuild targeting iOS 18, iPadOS 18, and macOS 15.

## Generate the Xcode project

The checked-in project is reproducible with the locally available `xcodeproj`
Ruby package:

```bash
ruby native/scripts/generate_xcode_project.rb
```

The generator intentionally uses no network-installed project tool. Regeneration
replaces only `native/ToneTrainer.xcodeproj` and
`native/ToneTrainer.xcworkspace`.

## Verify shared modules

```bash
swift test --package-path native/Packages/ToneTrainerCore
```

Formatting uses the `swift format` command bundled with the selected Swift
toolchain, so no Homebrew-only linter is required:

```bash
swift format lint --strict --recursive native/Apps native/Packages/ToneTrainerCore
```

## Verify app targets

Use `xcodebuild -showdestinations` to select installed simulator devices, then
build the `ToneTrainer` iOS scheme and `ToneTrainerMac` macOS scheme with code
signing disabled for local verification.

The repository-level verification command performs formatting, package tests,
generic iOS Simulator compilation, and native macOS compilation:

```bash
workflow/scripts/native-verify.sh
```
