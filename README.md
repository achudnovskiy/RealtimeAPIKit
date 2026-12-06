# RealtimeAPIKit

[![Swift 6.4 or later](https://img.shields.io/badge/Swift-6.4%2B-blue?logo=swift&logoColor=white)](Package.swift)
[![Platforms: iOS, macOS, watchOS, and visionOS](https://img.shields.io/badge/Platforms-iOS%20%7C%20macOS%20%7C%20watchOS%20%7C%20visionOS-blue?logo=swift&logoColor=white)](Package.swift)
[![Package CI on main](https://github.com/achudnovskiy/RealtimeAPIKit/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/achudnovskiy/RealtimeAPIKit/actions/workflows/ci.yml?query=branch%3Amain)

RealtimeAPIKit provides a Swift HTTP client and `Codable` models for the OpenAI Realtime API. Use it to create client secrets, make call requests, and encode or decode Realtime and translation events. Your app supplies the WebSocket or WebRTC connection.

## Requirements

Requires Swift 6.4, Xcode 27.2 or later, and iOS, macOS, watchOS, or visionOS 27 or later.

## Installation

In Xcode, choose **File → Add Package Dependencies**, enter `https://github.com/achudnovskiy/RealtimeAPIKit.git`, and select the `RealtimeAPIKit` product. Choose **Up to Next Minor Version** from `0.2.0`.

In `Package.swift`, add the package dependency.

```swift
.package(url: "https://github.com/achudnovskiy/RealtimeAPIKit.git", .upToNextMinor(from: "0.2.0"))
```

Add its product to your target’s dependencies.

```swift
.product(name: "RealtimeAPIKit", package: "RealtimeAPIKit")
```

This version range accepts `0.2.x` fixes. Review the release notes before moving to a new minor version in the `0.x` series.

## Quick start

### Create a client secret

Use a standard OpenAI API key in a trusted process to create a short-lived client secret for your app. See the credential flow in the [OpenAI WebRTC guide](https://developers.openai.com/api/docs/guides/voice-webrtc?voice-api=realtime).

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

### Decode an event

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

## Releases

See [GitHub Releases](https://github.com/achudnovskiy/RealtimeAPIKit/releases) for changes and upgrade instructions. Use the README at the release tag for examples that match that version.

## Development

Run `swift test --only-use-versions-from-resolved-file` to test with synthetic fixtures and an in-memory HTTP transport. Run `scripts/check_consumer.sh` to build the examples in a separate Swift package.

This project uses Codex for development assistance. See the [contribution guide](CONTRIBUTING.md) for AI disclosure and review.

The repository scripts generate the Swift API from the checked-in OpenAI spec. They apply the spec fixes and use the pinned Apple Swift OpenAPI Generator and the repository’s event generator. Run `scripts/generate_openapi.sh` to regenerate the sources or add `--check` to verify them. See the [spec fixes](OpenAPI/README.md) and [release checklist](RELEASING.md).

## License

RealtimeAPIKit is an independent package under the [MIT license](LICENSE). The vendored OpenAI specification retains [OpenAI's MIT license](OpenAPI/LICENSE).
