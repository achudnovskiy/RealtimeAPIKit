import Foundation
import RealtimeAPIKit
import Testing

@Suite("Realtime event payloads")
struct RealtimeEventPayloadTests {
    private typealias Schemas = Components.Schemas

    @Test func encodesResponseInputWithReferenceAndInlineMessage() throws {
        let message = Schemas.RealtimeResponseInputMessageUser(
            value1: .init(_type: .message),
            value2: .init(role: .user, content: [.input_text(.init(_type: .input_text, text: "Summarize this."))])
        )
        let response = Schemas.RealtimeResponseCreateParams(input: [
            .item_reference(.init(_type: .item_reference, id: "item_existing")),
            .message(.user(message)),
        ])
        let event = Schemas.RealtimeClientEventResponseCreate(_type: .response_period_create, response: response)

        try expectPayload(
            event,
            matches: """
                {
                  "type": "response.create",
                  "response": {
                    "input": [
                      {"type": "item_reference", "id": "item_existing"},
                      {"type": "message", "role": "user", "content": [{"type": "input_text", "text": "Summarize this."}]}
                    ]
                  }
                }
                """)
    }

    @Test func encodesEmptyResponseInput() throws {
        let event = Schemas.RealtimeClientEventResponseCreate(
            _type: .response_period_create,
            response: .init(input: [])
        )
        try expectPayload(event, matches: #"{"type":"response.create","response":{"input":[]}}"#)
    }

    enum NoiseReductionChange: CaseIterable {
        case omit, clear, set

        func field<Value>(_ value: Value) -> RealtimeNullable<Value>? {
            switch self {
            case .omit: nil
            case .clear: .null
            case .set: .value(value)
            }
        }

        func inputJSON(key: String = "noise_reduction", includesStrength: Bool = true) -> String {
            switch self {
            case .omit: "{}"
            case .clear: #"{"\#(key)":null}"#
            case .set:
                includesStrength
                    ? #"{"\#(key)":{"type":"near_field","strength":0.5}}"#
                    : #"{"\#(key)":{"type":"near_field"}}"#
            }
        }
    }

    @Test(arguments: NoiseReductionChange.allCases)
    func distinguishesNoiseReductionChanges(change: NoiseReductionChange) throws {
        let realtimeSession = Schemas.RealtimeSessionCreateRequestGA(
            _type: .realtime,
            audio: .init(input: .init(noise_reduction: change.field(.init(_type: .near_field, strength: 0.5))))
        )
        let realtime = Schemas.RealtimeClientEventSessionUpdate(
            _type: .session_period_update,
            session: .RealtimeSessionCreateRequestGA(realtimeSession)
        )
        let transcriptionSession = Schemas.RealtimeTranscriptionSessionCreateRequestGA(
            _type: .transcription,
            audio: .init(input: .init(noise_reduction: change.field(.init(_type: .near_field, strength: 0.5))))
        )
        let transcription = Schemas.RealtimeClientEventSessionUpdate(
            _type: .session_period_update,
            session: .RealtimeTranscriptionSessionCreateRequestGA(transcriptionSession)
        )
        let translationSession = Schemas.RealtimeTranslationSessionUpdateRequest(
            audio: .init(input: .init(noise_reduction: change.field(.init(_type: .near_field, strength: 0.5))))
        )
        let translation = Schemas.RealtimeTranslationClientEventSessionUpdate(
            _type: .session_period_update,
            session: translationSession
        )
        let legacy = Schemas.RealtimeClientEventTranscriptionSessionUpdate(
            _type: .transcription_session_period_update,
            session: .init(input_audio_noise_reduction: change.field(.init(_type: .near_field)))
        )

        try expectPayload(
            realtime,
            matches: """
                {"type":"session.update","session":{"type":"realtime","audio":{"input":\(change.inputJSON())}}}
                """)
        try expectPayload(
            transcription,
            matches: """
                {"type":"session.update","session":{"type":"transcription","audio":{"input":\(change.inputJSON())}}}
                """)
        try expectPayload(
            translation,
            matches: """
                {"type":"session.update","session":{"audio":{"input":\(change.inputJSON())}}}
                """)
        let legacySession = change.inputJSON(key: "input_audio_noise_reduction", includesStrength: false)
        try expectPayload(
            legacy,
            matches: """
                {"type":"transcription_session.update","session":\(legacySession)}
                """)
    }

    @Test func encodesTranslationTranscriptionSettings() throws {
        let event = Schemas.RealtimeTranslationClientEventSessionUpdate(
            _type: .session_period_update,
            session: .init(
                audio: .init(
                    input: .init(transcription: .value(.init(model: "gpt-realtime-whisper"))),
                    output: .init(language: "fr")
                ))
        )
        try expectPayload(
            event,
            matches: """
                {
                  "type": "session.update",
                  "session": {"audio": {
                    "input": {"transcription": {"model": "gpt-realtime-whisper"}},
                    "output": {"language": "fr"}
                  }}
                }
                """)
    }

    @Test func clearsTranslationTranscriptionSettings() throws {
        let event = Schemas.RealtimeTranslationClientEventSessionUpdate(
            _type: .session_period_update,
            session: .init(audio: .init(input: .init(transcription: .null)))
        )
        try expectPayload(
            event,
            matches: """
                {"type":"session.update","session":{"audio":{"input":{"transcription":null}}}}
                """)
    }

    @Test(arguments: ["1200", "null"])
    func decodesTranslationDeltaTiming(timing: String) throws {
        let decoder = JSONDecoder()
        let input = try decoder.decode(
            Schemas.RealtimeTranslationServerEventSessionInputTranscriptDelta.self,
            from: Data(
                """
                {"type":"session.input_transcript.delta","event_id":"in","delta":"hello","elapsed_ms":\(timing)}
                """.utf8)
        )
        let transcript = try decoder.decode(
            Schemas.RealtimeTranslationServerEventSessionOutputTranscriptDelta.self,
            from: Data(
                """
                {"type":"session.output_transcript.delta","event_id":"out","delta":"bonjour","elapsed_ms":\(timing)}
                """.utf8)
        )
        let audio = try decoder.decode(
            Schemas.RealtimeTranslationServerEventSessionOutputAudioDelta.self,
            from: Data(
                """
                {"type":"session.output_audio.delta","event_id":"audio","delta":"AA==","elapsed_ms":\(timing),
                 "sample_rate":24000,"channels":1,"format":"pcm16"}
                """.utf8)
        )

        #expect(input.delta == "hello")
        #expect(input.elapsed_ms == Int(timing))
        #expect(transcript.delta == "bonjour")
        #expect(transcript.elapsed_ms == Int(timing))
        #expect(audio.delta == "AA==")
        #expect(audio.elapsed_ms == Int(timing))
        #expect(audio.sample_rate == 24_000)
        #expect(audio.channels == 1)
        #expect(audio.format == .pcm16)
    }

    private func expectPayload<Event: Codable & Equatable>(_ event: Event, matches fixture: String) throws {
        let encoded = try JSONEncoder().encode(event)
        let actual = try #require(JSONSerialization.jsonObject(with: encoded) as? NSDictionary)
        let expected = try #require(JSONSerialization.jsonObject(with: Data(fixture.utf8)) as? NSDictionary)

        #expect(actual == expected)
        #expect(try JSONDecoder().decode(Event.self, from: Data(fixture.utf8)) == event)
    }
}
