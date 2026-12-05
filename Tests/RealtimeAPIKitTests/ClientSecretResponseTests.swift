import Foundation
import RealtimeAPIKit
import Testing

@Suite("Client Secret Response")
struct ClientSecretResponseTests {
    @Test func decodesRealtimeSessionDiscriminator() throws {
        let payload = Data(
            """
            {
              "value": "ek_test",
              "expires_at": 1756310470,
              "session": {
                "type": "realtime",
                "object": "realtime.session",
                "id": "sess_test",
                "model": "gpt-realtime",
                "output_modalities": ["audio"]
              }
            }
            """.utf8)

        let response = try JSONDecoder().decode(
            Components.Schemas.RealtimeCreateClientSecretResponse.self,
            from: payload)

        #expect(response.value == "ek_test")
        #expect(response.expires_at == 1_756_310_470)

        guard case .realtime(let session) = response.session else {
            Issue.record("Expected realtime session payload.")
            return
        }

        #expect(session.id == "sess_test")
    }
}
