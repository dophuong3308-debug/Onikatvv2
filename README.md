# Nova AI

Nova AI is a SwiftUI iOS application project for iOS 16 and later.

![Nova AI app icon](https://raw.githubusercontent.com/dophuong3308-debug/Onikatvv2/main/assets/nova-ai-app-icon.svg)

## Direct iOS download

**Nova AI — unsigned IPA, Build 32**  
[Download NovaAI_UNSIGNED.ipa](https://github.com/dophuong3308-debug/Onikatvv2/releases/download/novaai-build-32/NovaAI_UNSIGNED.ipa) · [Open release page](https://github.com/dophuong3308-debug/Onikatvv2/releases/tag/novaai-build-32)

Sign the IPA with your own valid certificate and provisioning profile before installing it.

## App version

- Version: **1.4.7**
- Build: **147**

## Included functionality

- Persistent text conversation history on the device.
- Three selectable AI tiers: Nova Standard, Nova Astra and Nova Astra Ultra.
- No in-app subscription, paywall or paid model lock; access is designed to remain free without a time limit.
- HTTPS AI backend client sends the selected model identifier with each request.
- Speech recognition and system text-to-speech using Apple frameworks.
- Local document, image, video and audio import into the app's Documents/NovaLibrary folder.
- Share imported files and export supported images/videos to the iOS Photos library.
- Unsigned IPA build workflow using macOS GitHub Actions.

## AI backend contract

The app sends an HTTPS POST request with JSON:

```json
{
  "message": "User message",
  "model": "nova-standard",
  "conversation": [
    { "role": "user", "text": "Hello", "createdAt": "2026-01-01T00:00:00Z" }
  ]
}
```

Supported model identifiers:

- `nova-standard`
- `nova-astra`
- `nova-astra-ultra`

The backend must return:

```json
{ "reply": "Assistant response" }
```

Configure the endpoint in Nova AI > Settings. Keep provider credentials on the server; never commit secrets to this public repository. This repository does not include or host an AI model/backend, so online AI replies will not work until a compatible HTTPS service is deployed. The backend must map the model identifier to an actual model; changing the display name alone does not increase model capability.

## Free-use policy

The app contains no subscription or in-app paywall for any of the three model tiers, and is designed for access without a time-based expiry. Continuous online availability and unlimited compute cannot be guaranteed by the client app; those depend on the deployed backend, provider terms, capacity and operating costs.

## Voice notes

Speech recognition and speech synthesis use voices available from iOS. A named third-party voice such as Adam requires a separately licensed provider and a secure backend integration; it is not included in this source.

## Build

Run the **Nova AI iOS Build** workflow in GitHub Actions. It generates an Xcode project with XcodeGen, compiles for iOS using Apple's SDK on macOS, packages an unsigned IPA and uploads it as an artifact. Sign the IPA before installing it on a device.

- Display name: Nova AI
- Repository/project name: Onikatvv2
- Bundle ID: com.novaai.assistant
- Minimum iOS: 16.0
