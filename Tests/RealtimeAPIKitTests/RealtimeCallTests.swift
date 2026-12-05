import Foundation
import HTTPTypes
import OpenAPIRuntime
import RealtimeAPIKit
import Testing

@Suite("Realtime call signaling")
struct RealtimeCallTests {
    @Test(arguments: ["application/sdp", "text/plain"])
    func decodesCreatedAnswer(contentType: String) async throws {
        let client = Client(
            serverURL: try Servers.Server1.url(),
            transport: SignalingTransport(contentType: contentType)
        )

        let output = try await client.create_hyphen_realtime_hyphen_call(
            body: .application_sdp(HTTPBody("v=0\r\ns=offer\r\n"))
        )
        let created = try output.created
        let answer: HTTPBody
        switch created.body {
        case .application_sdp(let body), .plainText(let body):
            answer = body
        }
        #expect(try await String(collecting: answer, upTo: 1024) == "v=0\r\ns=answer\r\n")
    }

    private struct SignalingTransport: ClientTransport {
        let contentType: String

        func send(
            _ request: HTTPRequest,
            body: HTTPBody?,
            baseURL: URL,
            operationID: String
        ) async throws -> (HTTPResponse, HTTPBody?) {
            #expect(request.method == .post)
            #expect(request.path == "/realtime/calls")
            #expect(baseURL.path == "/v1")
            #expect(request.headerFields[.contentType] == "application/sdp")
            let offer = try #require(body)
            #expect(try await String(collecting: offer, upTo: 1024) == "v=0\r\ns=offer\r\n")
            return (
                HTTPResponse(status: .created, headerFields: [.contentType: contentType]),
                HTTPBody("v=0\r\ns=answer\r\n")
            )
        }
    }
}
