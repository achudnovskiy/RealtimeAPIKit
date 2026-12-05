import Foundation
import RealtimeAPIKit
import Testing

@Suite("Realtime generated surface")
struct RealtimeSurfaceTests {
    @Test func exposesCurrentEventFamiliesAndOperations() {
        let eventTypes: [Any.Type] = [
            Components.Schemas.RealtimeClientEvent.self,
            Components.Schemas.RealtimeServerEvent.self,
            Components.Schemas.RealtimeTranslationClientEvent.self,
            Components.Schemas.RealtimeTranslationServerEvent.self,
        ]
        let operationTypes: [Any.Type] = [
            Operations.create_hyphen_realtime_hyphen_call.self,
            Operations.accept_hyphen_realtime_hyphen_call.self,
            Operations.hangup_hyphen_realtime_hyphen_call.self,
            Operations.refer_hyphen_realtime_hyphen_call.self,
            Operations.reject_hyphen_realtime_hyphen_call.self,
            Operations.create_hyphen_realtime_hyphen_client_hyphen_secret.self,
            Operations.create_hyphen_realtime_hyphen_session.self,
            Operations.create_hyphen_realtime_hyphen_transcription_hyphen_session.self,
            Operations.create_hyphen_realtime_hyphen_translation_hyphen_client_hyphen_secret.self,
        ]

        #expect(eventTypes.count == 4)
        #expect(operationTypes.count == 9)
    }

    @Test func decodesTranscriptionSessionUpdatedWithoutClientSecret() throws {
        let payload = Data(
            """
            {
              "event_id": "event_5678",
              "type": "transcription_session.updated",
              "session": {
                "input_audio_format": "pcm16",
                "input_audio_transcription": {"model": "gpt-4o-transcribe"}
              }
            }
            """.utf8)

        let event = try JSONDecoder().decode(
            Components.Schemas.RealtimeServerEventTranscriptionSessionUpdated.self,
            from: payload)
        let eventType = Components.Schemas.RealtimeServerEventTranscriptionSessionUpdated._typePayload
            .transcription_session_period_updated

        #expect(event._type == eventType)
        #expect(event.session.input_audio_format == "pcm16")
        #expect(event.session.client_secret == nil)
    }

    @Test func decodesRestTranscriptionSessionClientSecret() throws {
        let payload = Data(
            """
            {
              "client_secret": {"value": "ek_test", "expires_at": 1756310470},
              "input_audio_format": "pcm16"
            }
            """.utf8)

        let session = try JSONDecoder().decode(
            Components.Schemas.RealtimeTranscriptionSessionCreateResponse.self,
            from: payload)

        #expect(session.client_secret.value == "ek_test")
    }

    @Test func rejectsRestTranscriptionSessionWithoutClientSecret() {
        let payload = Data("{\"input_audio_format\":\"pcm16\"}".utf8)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(
                Components.Schemas.RealtimeTranscriptionSessionCreateResponse.self,
                from: payload)
        }
    }

    @Test func exposesCurrentDefaultRealtimeModel() {
        let model = Components.Schemas.RealtimeSessionCreateRequestGA.modelPayload.Value2Payload
            .gpt_hyphen_realtime_hyphen_2_period_1

        #expect(model.rawValue == "gpt-realtime-2.1")
    }
}
