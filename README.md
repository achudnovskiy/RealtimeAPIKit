# RealtimeAPIKit

RealtimeAPIKit provides a generated Swift HTTP client and Codable models for the OpenAI Realtime API. It includes client-secret and call operations, session models, and client and server event payloads. Use the event models with a WebSocket or WebRTC data channel supplied by your app.

Requires Swift 6.4, Xcode 27.2 or later, and iOS, macOS, watchOS, or visionOS 27 or later.

## Install

Add `https://github.com/achudnovskiy/RealtimeAPIKit.git` in Xcode and select the `RealtimeAPIKit` product. In a Swift package, add the dependency and product:

```swift
.package(url: "https://github.com/achudnovskiy/RealtimeAPIKit.git", from: "0.1.0")
```

```swift
.product(name: "RealtimeAPIKit", package: "RealtimeAPIKit")
```

The package builds from committed Swift sources.

## Make a typed request

Use a standard OpenAI API key in a trusted process to mint a short-lived client secret. Give the client app the short-lived secret. See OpenAI's [WebRTC guide](https://developers.openai.com/api/docs/guides/voice-webrtc?voice-api=realtime) for the credential flow.

```swift
import Foundation
import RealtimeAPIKit

func createClientSecret(
    apiKey: String,
    session: Components.Schemas.RealtimeSessionCreateRequestGA
) async throws -> Components.Schemas.RealtimeCreateClientSecretResponse {
    let client = try Client(bearerToken: apiKey)
    return try await client.createClientSecret(for: session)
}
```

## Decode an event

Decode a WebSocket packet as `RealtimeServerEvent` and switch on the result.

```swift
import Foundation
import RealtimeAPIKit

func handleEvent(_ payload: Data) throws {
    switch try JSONDecoder().decode(RealtimeServerEvent.self, from: payload) {
    case .audioDelta(let event):
        print(event.delta)
    case .unknown(let type, let packet):
        print("Unknown event \(type) with \(packet.value.count) fields")
    default:
        break
    }
}
```

Use `RealtimeClientEvent` for outgoing Realtime events. Translation connections use `RealtimeTranslationClientEvent` and `RealtimeTranslationServerEvent`. Decoding throws when a known event has a malformed payload.

For noise reduction in a session update, use `nil` to keep the current setting, `.null` to clear it, or `.value(settings)` to set it. Translation transcription settings use the same form.

## Regenerate the client

Run `scripts/generate_openapi.sh` from a checkout. The script applies [the spec fixes](OpenAPI/README.md) to the checked-in OpenAI snapshot and uses the locked Apple Swift OpenAPI Generator. To check reproducibility, run `scripts/generate_openapi.sh --check`. To review an upstream update, run `scripts/generate_openapi.sh --upstream-revision <40-character-commit>` and review the spec and generated diff before releasing it.

Generated names and model shapes can change when the upstream spec changes. The release notes call out source changes in the 0.x series.

Run `swift test --only-use-versions-from-resolved-file` to test with synthetic fixtures and an in-memory HTTP transport.

## License

RealtimeAPIKit is an independent package under the [MIT license](LICENSE). The vendored OpenAI specification retains [OpenAI's MIT license](OpenAPI/LICENSE).
