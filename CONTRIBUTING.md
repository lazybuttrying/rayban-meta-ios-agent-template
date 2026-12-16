# Contributing

Keep changes small and testable without glasses first.

## Rules

- Keep display-only features out of this template.
- Put vendor SDK calls behind protocols.
- Add a mock implementation for every hardware or network service.
- Require confirmation for external writes.
- Do not commit API keys, tokens, photos, transcripts, or personal data.
- Update docs when setup, permissions, or data flow changes.

## Before opening a pull request

1. Generate the project with XcodeGen.
2. Build the app target.
3. Run unit tests.
4. Test the changed flow with mock services.
5. If hardware behavior changed, state the glasses model, firmware, Meta AI app version, iPhone model, and iOS version.
