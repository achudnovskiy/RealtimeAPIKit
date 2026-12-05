# RealtimeAPIKit

RealtimeAPIKit provides a generated Swift HTTP client and Codable models for the OpenAI Realtime API. It includes client-secret and call operations, session models, and client and server event payloads. Use the event models with a WebSocket or WebRTC data channel supplied by your app. The package comes from the API layer that Mneme uses for Realtime signaling and event payloads.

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
import HTTPTypes
import OpenAPIRuntime
import OpenAPIURLSession
import RealtimeAPIKit

struct BearerAuthentication: ClientMiddleware {
    let token: String

    func intercept(
        _ request: HTTPRequest,
        body: HTTPBody?,
        baseURL: URL,
        operationID: String,
        next: (HTTPRequest, HTTPBody?, URL) async throws -> (HTTPResponse, HTTPBody?)
    ) async throws -> (HTTPResponse, HTTPBody?) {
        var authenticatedRequest = request
        authenticatedRequest.headerFields[.authorization] = "Bearer \(token)"
        return try await next(authenticatedRequest, body, baseURL)
    }
}

func createClientSecret(
    apiKey: String,
    session: Components.Schemas.RealtimeSessionCreateRequestGA
) async throws -> Components.Schemas.RealtimeCreateClientSecretResponse {
    let client = Client(
        serverURL: try Servers.Server1.url(),
        transport: URLSessionTransport(),
        middlewares: [BearerAuthentication(token: apiKey)]
    )
    let output = try await client.create_hyphen_realtime_hyphen_client_hyphen_secret(
        body: .json(.init(session: .RealtimeSessionCreateRequestGA(session)))
    )
    return try output.ok.body.json
}
```

## Decode an event

Use the event's `type` field to select a model. For example, decode a `response.output_audio.delta` payload received on a connection:

```swift
import Foundation
import RealtimeAPIKit

func decodeAudioDelta(
    _ payload: Data
) throws -> Components.Schemas.RealtimeServerEventResponseAudioDelta {
    try JSONDecoder().decode(
        Components.Schemas.RealtimeServerEventResponseAudioDelta.self,
        from: payload
    )
}
```

## Regenerate the client

Run `scripts/generate_openapi.sh` from a checkout. The script applies [the spec fixes](OpenAPI/README.md) to the checked-in OpenAI snapshot and uses the locked Apple Swift OpenAPI Generator. To check reproducibility, run `scripts/generate_openapi.sh --check`. To review an upstream update, run `scripts/generate_openapi.sh --upstream-revision <40-character-commit>` and review the spec and generated diff before releasing it.

Generated names and model shapes can change when the upstream spec changes. The release notes call out source changes in the 0.x series.

Run `swift test --only-use-versions-from-resolved-file` to test with synthetic fixtures and an in-memory HTTP transport.

## License

RealtimeAPIKit is an independent package under the [MIT license](LICENSE). The vendored OpenAI specification retains [OpenAI's MIT license](OpenAPI/LICENSE).
