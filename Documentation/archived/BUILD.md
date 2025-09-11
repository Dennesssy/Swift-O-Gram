# Build instructions  Swift-O-Gram

This document describes how to build Swift-O-Gram from the command line (macOS).

Prerequisites
- Xcode (tested with Xcode beta in this environment). Make sure command line tools are installed.
- macOS arm64 (Apple Silicon) recommended for builds.

Common build command

Use the workspace/project path and scheme used by the app. Example used in CI/local scripts:

```bash
xcodebuild -scheme Swift-O-Gram \
  -configuration Debug \
  -workspace /Users/denn/Development/Projects/Instagram/SwiftUI/Swift-O-Gram/Swift-O-Gram.xcodeproj/project.xcworkspace \
  -destination platform=macOS,arch=arm64 \
  -resultBundlePath '/Users/denn/Library/Application Support/Code - Insiders/User/workspaceStorage/<workspace-id>/sweetpad.sweetpad/bundle/Swift-O-Gram' \
  -allowProvisioningUpdates build
```

Notes and troubleshooting
- Result bundle conflicts: if xcodebuild fails with "Existing file at -resultBundlePath", remove the existing path before re-running the build. For example:

```bash
rm -rf '/Users/denn/Library/Application Support/Code - Insiders/User/workspaceStorage/<workspace-id>/sweetpad.sweetpad/bundle/Swift-O-Gram'
```

- If the compiler reports missing Combine symbols (for `ObservableObject` or `@Published`), ensure the file importing SwiftUI also imports `Combine` where needed.
- Use `xcodebuild -showBuildSettings` for environment/debugging details.

Example: full rebuild (safe)

```bash
# remove result bundle if you see conflicts
rm -rf '/Users/denn/Library/Application Support/Code - Insiders/User/workspaceStorage/<workspace-id>/sweetpad.sweetpad/bundle/Swift-O-Gram'

# run build
xcodebuild -scheme Swift-O-Gram -configuration Debug -workspace /Users/denn/Development/Projects/Instagram/SwiftUI/Swift-O-Gram/Swift-O-Gram.xcodeproj/project.xcworkspace -destination platform=macOS,arch=arm64 -resultBundlePath '/Users/denn/Library/Application Support/Code - Insiders/User/workspaceStorage/<workspace-id>/sweetpad.sweetpad/bundle/Swift-O-Gram' -allowProvisioningUpdates build
```

If you want this in a gist or a different path, tell me and I can adapt it.
