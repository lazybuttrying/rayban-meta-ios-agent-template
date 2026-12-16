# Continuous integration

Add this workflow as `.github/workflows/ci.yml` in your generated repository.
It builds the mock app and runs unit tests on a simulator.
It does not prove real glasses behavior.

```yaml
name: CI

on:
  push:
  pull_request:

jobs:
  build:
    runs-on: macos-26
    steps:
      - uses: actions/checkout@v4
      - name: Install XcodeGen
        run: brew install xcodegen
      - name: Generate project
        run: xcodegen generate
      - name: Build and test
        run: |
          xcodebuild test \
            -project RayBanMetaAgent.xcodeproj \
            -scheme RayBanMetaAgent \
            -destination 'platform=iOS Simulator,name=iPhone 17' \
            CODE_SIGNING_ALLOWED=NO
```

Adjust the runner, Xcode version, and simulator name to the versions available in your GitHub account.
