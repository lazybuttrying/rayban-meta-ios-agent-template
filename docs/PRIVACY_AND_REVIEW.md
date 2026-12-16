# Privacy and review checklist

## Data defaults

- Capture only after an explicit trigger.
- Play a tone and show iPhone state while listening or capturing.
- Do not store photos unless the user enables photo history.
- Store history locally by default.
- Delete photo files together with their history record.
- Do not identify people or infer sensitive traits.
- Send the smallest useful image to the provider.
- Strip location metadata unless location is essential and consented.

## Permissions to explain

- Bluetooth: connect to glasses.
- Camera: capture the scene the user asks about.
- Microphone: hear the question.
- Speech recognition: transcribe the question on iPhone when that path is used.
- Notifications: only if your product sends its own alerts.

Write permission reasons in plain language.
Name the exact feature each permission enables.

## Review materials to prepare

- Privacy policy URL
- Terms of service URL
- Data deletion instructions URL
- Capability and data-use declarations
- Demo account or demo mode, if login exists
- Short video showing trigger, capture, answer, confirmation, and deletion
- Explanation of every external tool and its confirmation step

## Security rules

- No provider API key in the app bundle, git history, screenshots, or logs.
- No raw photo or transcript in analytics by default.
- Authenticate proxy requests and rate-limit by user and device.
- Treat model output as untrusted input.
- Validate tool names and argument types on the client and server.
- Require fresh confirmation for external writes, even if the model sounds certain.
