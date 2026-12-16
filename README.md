# Ray-Ban Meta iOS Agent Template

A SwiftUI template for displayless Meta AI glasses, built for iPhone first.
It targets Ray-Ban Meta and Oakley Meta models without a display.
The phone app is the product. The glasses provide camera, microphone, speaker, and button input through Meta Wearables Device Access Toolkit.

This template combines three patterns used by independent developers:

1. Replace Meta AI with your own AI provider.
2. Turn voice requests into real actions through safe tools.
3. Use audio for accessibility and notification triage.

## What works out of the box

- Mock glasses service, so the full flow runs in the iOS Simulator.
- Four modes: Ask, Act, Describe, and Read Text.
- A provider protocol for vision models, with a mock provider and an HTTP proxy provider.
- A tool registry with confirmation rules for actions that change state.
- A notification inbox with urgency scoring, quiet hours, and spoken summaries.
- Accessibility-first audio output, large controls, and VoiceOver labels.
- Local history with opt-in photo storage.
- Unit tests for triage, confirmation policy, response decoding, and state flow.

## What you must add

- The Meta DAT adapter for your exact SDK version. See `Integrations/MetaDAT/README.md`.
- Your AI backend or proxy endpoint. Never ship a provider API key inside the app.
- Real tool integrations, such as reminders, notes, search, or smart home control.
- Your bundle identifier, signing team, privacy policy, and review materials.

## Quick start

Requirements for the template app:

- macOS with Xcode 26.4 or later
- iOS 17.2 or later
- XcodeGen

Generate and open the project:

```bash
brew install xcodegen
xcodegen generate
open RayBanMetaAgent.xcodeproj
```

Run the `RayBanMetaAgent` scheme on an iPhone simulator.
The default build uses mock glasses and a mock AI provider, so no glasses, account, or API key are needed for the first run.

## Architecture

```text
Displayless glasses
  camera, microphone, speaker, button
              |
              | Meta DAT adapter
              v
iPhone app
  GlassesService      connection, capture, device state
  SpeechInputService  question transcription
  SpeechOutputService short spoken answers
  VisionProvider      mock or HTTP proxy model call
  ToolRegistry        allowlisted actions with confirmation
  NotificationInbox   urgency scoring and spoken digest
  HistoryStore        local records and optional photos
```

The core flow is a small state machine:

```text
idle -> listening -> capturing -> thinking -> speaking -> idle
```

Any failure returns to `idle` with a short spoken error.
A second trigger cancels the current run.

## The three patterns

### 1. Bring your own AI

`VisionProvider` isolates the model vendor.
The app sends one photo, one question, and one mode.
The provider must return a short spoken answer plus optional detail for the phone screen.

```json
{
  "spoken": "Two sentences at most.",
  "detail": "Longer text for the iPhone.",
  "confidence": 0.82,
  "needsClarification": false,
  "proposedAction": null
}
```

### 2. Voice to action

The model may propose an action, but it cannot execute one directly.
`ToolRegistry` checks an allowlist.
Read-only tools may run immediately.
Tools that send, buy, delete, unlock, or control a home require explicit confirmation on iPhone.

### 3. Accessibility and notifications

Describe mode asks for a concise scene summary.
Read Text mode asks for exact text first, then a short summary.
The notification inbox accepts text from paste, Shortcuts, a share flow, or your backend.
iOS does not let a normal third-party app read other apps' notifications or SMS, so this template does not pretend otherwise.

## Repository layout

```text
App/                 SwiftUI app, views, and app model
Core/                shared models and state machine
Glasses/             glasses service protocol and mock service
AI/                  vision provider protocol, mock, and HTTP proxy client
Agent/               tool definitions, registry, and confirmation policy
Notifications/       inbox model and triage scoring
Speech/              speech input and output services
Integrations/MetaDAT adapter guide and copy-in Swift template
Tests/               unit tests
docs/                setup, architecture, privacy, and review notes
```

## Safety defaults

- No face recognition or person identification.
- Photos are not stored unless the user turns history photos on.
- Side-effect actions require confirmation.
- API keys belong on a server, not in the app bundle.
- Experimental DAT features are isolated behind protocols because they may not be publishable yet.

## License

MIT. See `LICENSE`.

This project is not affiliated with or endorsed by Meta, Ray-Ban, or Oakley.
