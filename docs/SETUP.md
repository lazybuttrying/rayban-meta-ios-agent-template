# Setup

## 1. Run the mock app

```bash
brew install xcodegen
xcodegen generate
open RayBanMetaAgent.xcodeproj
```

Select your signing team and replace `com.example.raybanmetaagent` with your own bundle identifier.
Run on a simulator first.
The mock flow should complete Ask, Act, Describe, and Read Text without glasses.

## 2. Prepare Meta developer access

1. Create or sign in to a Wearables Developer Center account.
2. Complete identity verification for an individual developer account, or business verification for a company.
3. Create an organization and a project.
4. Add the iOS app configuration with your Apple Team ID and bundle identifier.
5. Request camera and microphone access with a plain reason.
6. Keep the Meta App ID and Client Token out of git.

Developer Mode testing and release-channel testing have different credential needs.
Check the current Meta documentation before each SDK upgrade.

## 3. Add the DAT SDK

In Xcode, add the Swift package from Meta's iOS DAT repository.
Add `MWDATCore` and `MWDATCamera` to the app target.
Add `MWDATMockDevice` for simulator and test builds if your SDK version supports it.
Do not add the display module for a displayless-only product.

Then follow `Integrations/MetaDAT/README.md` and replace `MockGlassesService` with your adapter.

## 4. Connect an AI provider

For personal testing, the HTTP provider can call your own proxy.
For distribution, put provider keys on that proxy and authenticate the app user there.
The proxy contract is documented in `docs/ARCHITECTURE.md`.

## 5. Test on hardware

Test at least these cases:

- First registration and permission denial
- Glasses folded, removed, disconnected, and reconnected
- Phone locked and app backgrounded
- Noisy street speech and quiet indoor speech
- Slow network, offline mode, and provider timeout
- Low glasses battery and low phone battery
- Confirmation accepted, rejected, and ignored
- VoiceOver navigation for every screen
