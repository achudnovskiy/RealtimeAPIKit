# OpenAI spec fixes

The first line of [upstream.txt](upstream.txt) records the OpenAI revision. The second line records the SHA-256 of `openapi.documented.yml` after removal of trailing whitespace. `openapi.yaml` contains the result of the fixes. The generator config selects Realtime paths and event models.

| Fix | Reason | Verification |
| --- | --- | --- |
| Client-secret session discriminator | Map the wire values `realtime` and `transcription` to the correct response models. | `ClientSecretResponseTests` and the script's discriminator check |
| Transcription session update | A WebSocket update can omit `client_secret`. The REST creation response requires it. | `RealtimeSurfaceTests` covers both forms. |
| SDP response media types | OpenAI can return a successful SDP answer as `application/sdp` or `text/plain`. | `RealtimeCallTests` sends an SDP offer and checks both answer forms. |
| Voice control schemas | Accept string-valued response metadata and error fields. Flatten the server and semantic turn-detection choices so the generator can emit usable types. | The script checks the metadata and turn-detection shape. |
| Response input | Generate choices for item references, inline messages, and function calls. | `RealtimeEventPayloadTests` |
| Noise reduction | Generate the setting object and preserve explicit null in session updates. | `RealtimeEventPayloadTests` |
| Translation | Restore transcription and noise reduction settings, and preserve delta timing. | `RealtimeEventPayloadTests` |
| Generator input compatibility | Normalize the 64-bit integer limits and numeric exclusive minimum. Skip the webhook sections outside the Realtime filter. | Script validation and the generation check |

Changes belong in the generator config or in `scripts/openapi-fixups.sh`. Regenerate the Swift files after changing either input.

The generation check also verifies that each event in the Realtime and Translation schema unions and documentation has a Swift model. The generated event enums use those models and include the legacy transcription update events that the package supports.
