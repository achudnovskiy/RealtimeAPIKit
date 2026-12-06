import Foundation
import HTTPTypes
import OpenAPIRuntime
import RealtimeAPIKit
import Testing

@Suite("Authenticated client secret requests")
struct ClientSecretRequestTests {
    @Test func createsRealtimeClientSecret() async throws {
        let transport = SecretTransport(
            path: "/realtime/client_secrets",
            requestJSON: #"{"expires_after":{"seconds":90},"session":{"type":"realtime","instructions":"Say hello."}}"#,
            responseJSON: """
                {"value":"ek_test","expires_at":1756310470,
                 "session":{"type":"realtime","object":"realtime.session","id":"sess_test"}}
                """
        )
        let client = try Client(bearerToken: "test-token", transport: transport)
        let session = Components.Schemas.RealtimeSessionCreateRequestGA(_type: .realtime, instructions: "Say hello.")

        let response = try await client.createClientSecret(for: session, expiresAfter: .init(seconds: 90))

        #expect(response.value == "ek_test")
    }

    @Test func createsTranscriptionClientSecret() async throws {
        let transport = SecretTransport(
            path: "/realtime/client_secrets",
            requestJSON: #"{"session":{"type":"transcription"}}"#,
            responseJSON: """
                {"value":"ek_test","expires_at":1756310470,
                 "session":{"type":"transcription","object":"realtime.transcription_session","id":"sess_test"}}
                """
        )
        let client = try Client(bearerToken: "test-token", transport: transport)
        let session = Components.Schemas.RealtimeTranscriptionSessionCreateRequestGA(_type: .transcription)

        let response = try await client.createClientSecret(for: session)

        #expect(response.value == "ek_test")
    }

    @Test func createsTranslationClientSecret() async throws {
        let transport = SecretTransport(
            path: "/realtime/translations/client_secrets",
            requestJSON: #"{"session":{"model":"gpt-realtime-translate","audio":{"output":{"language":"fr"}}}}"#,
            responseJSON: """
                {"value":"ek_test","expires_at":1756310470,"session":{"type":"translation","id":"sess_test",
                 "expires_at":1756310470,"model":"gpt-realtime-translate","audio":{"output":{"language":"fr"}}}}
                """
        )
        let client = try Client(bearerToken: "test-token", transport: transport)
        let session = Components.Schemas.RealtimeTranslationSessionCreateRequest(
            model: "gpt-realtime-translate",
            audio: .init(output: .init(language: "fr"))
        )

        let response = try await client.createClientSecret(for: session)

        #expect(response.value == "ek_test")
        #expect(response.session.audio.output?.language == "fr")
    }

    private struct SecretTransport: ClientTransport {
        let path: String
        let requestJSON: String
        let responseJSON: String

        func send(
            _ request: HTTPRequest,
            body: HTTPBody?,
            baseURL: URL,
            operationID: String
        ) async throws -> (HTTPResponse, HTTPBody?) {
            #expect(request.method == .post)
            #expect(request.path == path)
            #expect(baseURL == URL(string: "https://api.openai.com/v1"))
            #expect(request.headerFields[.authorization] == "Bearer test-token")
            #expect(request.headerFields[.contentType]?.split(separator: ";").first == "application/json")
            let requestBody = try #require(body)
            let data = try await Data(collecting: requestBody, upTo: 4096)
            let expected = try #require(JSONSerialization.jsonObject(with: Data(requestJSON.utf8)) as? NSDictionary)
            let actual = try #require(JSONSerialization.jsonObject(with: data) as? NSDictionary)
            #expect(actual == expected)

            return (HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"]), HTTPBody(responseJSON))
        }
    }
}
