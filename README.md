# Zero2One

iOS app project.

## Build

Requires a current Xcode with the iOS Simulator SDK.

```bash
xcodebuild -project Zero2One.xcodeproj -scheme Zero2One -configuration Debug \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

The project deployment target is iOS 15. The vendored `iflyMSC` static library is realigned automatically during the build so 64-bit linkers can use it.
