# Architecture

## Product boundary

The iPhone app owns state, networking, storage, confirmation, and error handling.
The glasses are an input and output surface: camera, microphone, speaker, and button.
No business logic should depend on a display.

## State machine

```text
idle
  -> listening
  -> capturing
  -> thinking
  -> speaking
  -> idle
```

Rules:

- One run at a time.
- A new trigger cancels the active run.
- Listening, capturing, and thinking each have a timeout.
- The spoken answer is capped at two sentences by prompt and by client-side trimming.
- Detail text stays on iPhone.

## Provider contract

Request to your proxy:

```json
{
  "mode": "ask",
  "question": "What does this sign say?",
  "imageBase64": "...",
  "locale": "en-US"
}
```

Response from your proxy:

```json
{
  "spoken": "The sign says the museum closes at six.",
  "detail": "Opening hours are listed as nine to six.",
  "confidence": 0.9,
  "needsClarification": false,
  "proposedAction": null
}
```

Action proposal example:

```json
{
  "spoken": "I can save a note about this.",
  "detail": "Note text prepared from the scene.",
  "confidence": 0.84,
  "needsClarification": false,
  "proposedAction": {
    "tool": "save_note",
    "arguments": {
      "title": "Museum hours",
      "body": "Closes at six."
    },
    "summary": "Save a note titled Museum hours"
  }
}
```

The client validates the tool name against `ToolRegistry`.
Unknown tools are ignored and logged locally.

## Tool safety levels

- `readOnly`: may run without confirmation.
- `localWrite`: writes only inside the app or user data store. Confirm by default.
- `externalWrite`: sends, buys, deletes, unlocks, or controls another system. Always confirm.
- `disabled`: visible in code for planning, never executable.

## Notification intake

Supported intake paths:

- Paste or type text in the inbox.
- App Intent from Shortcuts.
- Your backend webhook or sync service.
- A share extension you add for your product.

Unsupported assumption:

- Reading another app's notifications or SMS directly on iOS.

Triage is deterministic and local by default.
Urgent keywords, sender allowlists, and quiet hours decide whether an item is spoken now, batched, or stored silently.

## Experimental API isolation

Button input, on-glasses speech recognition, voice invocation, high-resolution photo capture, and in-stream audio may be experimental in a given DAT release.
Keep them behind `GlassesService` and `SpeechInputService`.
Ship a stable fallback:

- Start from the iPhone button.
- Transcribe on iPhone.
- Capture the latest camera stream frame.
- Speak with iPhone text to speech routed to the glasses.
