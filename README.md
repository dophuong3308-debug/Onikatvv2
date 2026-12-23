# Nova AI

Nova AI is an iOS SwiftUI assistant starter project for iOS 16 and later. It includes a text-chat interface, on-device speech recognition, Apple text-to-speech, and a local file-import interface.

## Build

1. Open this repository on GitHub.
2. Select Actions, then Nova AI iOS Build, then Run workflow.
3. Download the NovaAI-unsigned-IPA artifact after a successful run.
4. Sign the unsigned IPA with a compatible signing tool before installing it.

## Implementation notes

- The chat UI calls an HTTPS backend. It does not generate canned AI replies. Configure NOVA_AI_ENDPOINT in the app build settings and implement an endpoint accepting a JSON message and conversation, returning a JSON reply.
- Never put provider API keys in public app source. Keep credentials on the backend.
- Voice uses Apple's Speech and AVFoundation frameworks. Available voices depend on the voices installed on the iPhone. Adam is not an Apple system voice by default; it requires a separate licensed voice provider and secure backend integration.
- The Library currently imports and lists local file names. Persistent file management, media playback, and export-to-Photos are not implemented yet.
- GitHub Actions uses macOS 15 and Xcode to compile and package the unsigned app. Uploading source code does not itself mean an IPA has been built.

## Project

- Bundle ID: com.novaai.assistant
- Minimum iOS: 16.0
- Starter version: 1.0.0
