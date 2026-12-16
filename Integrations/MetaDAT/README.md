# Meta DAT adapter guide

This folder is intentionally outside the app target.
Meta SDK APIs change between releases, and experimental APIs may not be publishable.
Copy the adapter template into `Glasses/` only after you pin an SDK version and read its sample app.

## Add the package

1. In Xcode, choose File, then Add Package Dependencies.
2. Enter Meta's iOS DAT repository URL from the current developer documentation.
3. Pin an exact version for the prototype.
4. Add `MWDATCore` and `MWDATCamera` to the app target.
5. Add `MWDATMockDevice` to test or debug configurations if available.
6. Do not add the display module.

## Configure the app

Follow the sample app for the pinned version.
Expect to configure:

- App link URL scheme for registration callbacks
- Meta App ID and Client Token for release channels
- Apple Team ID
- Bluetooth, camera, microphone, and speech usage descriptions
- Background modes required by the SDK
- External accessory protocol entries required by the SDK

Keep credentials in local configuration that git ignores.

## Implement the adapter in this order

1. Configure the SDK at app launch.
2. Register the app and handle the callback URL.
3. Discover the selected glasses and publish connection state.
4. Request camera permission.
5. Start a device session.
6. Start the camera stream only for an active run.
7. Capture one photo or take the latest stream frame.
8. Stop the stream and end the session.
9. Map every SDK error to `GlassesError`.
10. Publish button events only if the pinned SDK supports them for your release channel.

## Acceptance checks

- Registration survives app restart.
- Permission denial shows a recovery path.
- Capture works with the phone locked if your product promises it.
- Disconnect during capture fails within the timeout.
- Reconnect does not duplicate a run.
- The mock service and real adapter pass the same `GlassesService` tests.
