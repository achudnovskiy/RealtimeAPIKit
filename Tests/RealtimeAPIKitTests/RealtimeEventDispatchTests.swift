import Foundation
import RealtimeAPIKit
import Testing

@Suite("Realtime event dispatch")
struct RealtimeEventDispatchTests {
    @Test func decodesAudioDeltaByType() throws {
        let payload = Data(
            """
            {"type":"response.output_audio.delta","event_id":"event_1","response_id":"resp_1",
             "item_id":"item_1","output_index":0,"content_index":1,"delta":"AA=="}
            """.utf8)

        let event = try JSONDecoder().decode(RealtimeServerEvent.self, from: payload)
        guard case .audioDelta(let audio) = event else {
            Issue.record("Expected an audio delta.")
            return
        }
        #expect(audio.response_id == "resp_1")
        #expect(audio.content_index == 1)
        #expect(audio.delta == "AA==")
    }

    @Test func decodesNestedConversationItemContent() throws {
        let payload = Data(
            """
            {
              "type":"conversation.item.added",
              "event_id":"event_1",
              "item":{
                "type":"message","role":"user","id":"item_1","status":"completed",
                "content":[{"type":"input_text","text":"hello"}]
              }
            }
            """.utf8)

        let event = try JSONDecoder().decode(RealtimeServerEvent.self, from: payload)
        guard case .conversationItemAdded(let added) = event else {
            Issue.record("Expected a conversation item.")
            return
        }
        let message = try #require(added.item.value2)
        #expect(message.id == "item_1")
        #expect(message.content.first?.text == "hello")
    }

    @Test func preservesUnknownEventPayload() throws {
        let payload = Data(
            """
            {
              "type":"response.future", "event_id":"event_2",
              "extra":{"list":[null,true,4,1.25,{"label":"hello"}], "unset":null}
            }
            """.utf8)

        let event = try JSONDecoder().decode(RealtimeServerEvent.self, from: payload)
        guard case .unknown(let type, let object) = event else {
            Issue.record("Expected an unknown event.")
            return
        }
        #expect(type == "response.future")
        #expect(object.value["event_id"] as? String == "event_2")
        let encoded = try JSONEncoder().encode(event)
        let expected = try #require(JSONSerialization.jsonObject(with: payload) as? NSDictionary)
        let actual = try #require(JSONSerialization.jsonObject(with: encoded) as? NSDictionary)
        #expect(actual == expected)
    }

    @Test(arguments: [
        #"{"type":"response.output_audio.delta","event_id":"event_3"}"#,
        #"{"type":9}"#,
        #"{"event_id":"event_3"}"#,
    ])
    func rejectsMalformedEvent(payload: String) {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(RealtimeServerEvent.self, from: Data(payload.utf8))
        }
    }

    @Test func dispatchesLegacyTranscriptionEvents() throws {
        let request = Data(
            """
            {"type":"transcription_session.update","session":{"input_audio_noise_reduction":null}}
            """.utf8)
        let response = Data(
            """
            {"type":"transcription_session.updated","event_id":"event_4",
             "session":{"input_audio_format":"pcm16","input_audio_transcription":{"model":"gpt-4o-transcribe"}}}
            """.utf8)

        let decoder = JSONDecoder()
        let clientEvent = try decoder.decode(RealtimeClientEvent.self, from: request)
        guard case .transcriptionSessionUpdate(let update) = clientEvent else {
            Issue.record("Expected a transcription session update.")
            return
        }
        #expect(update.session.input_audio_noise_reduction == .null)

        let serverEvent = try decoder.decode(RealtimeServerEvent.self, from: response)
        guard case .transcriptionSessionUpdated(let updated) = serverEvent else {
            Issue.record("Expected a transcription session updated event.")
            return
        }
        #expect(updated.session.input_audio_transcription?.model?.value1 == "gpt-4o-transcribe")
    }
}
