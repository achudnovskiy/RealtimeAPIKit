# Schema repairs applied before Swift code generation.

apply_numeric_fixups() {
  local input_path="$1"
  local output_path="$2"

  perl -pe '
    s/\bminimum: -9223372036854776000\b/minimum: -9223372036854775808/g;
    s/\bmaximum: 9223372036854776000\b/maximum: 9223372036854775807/g;
  ' "${input_path}" > "${output_path}"
}

apply_noise_reduction_fixup() {
  local input_path="$1"
  local output_path="$2"

  # Swift OpenAPI Generator skips `not` schemas. Keep the object and null forms.
  perl -0pe '
    s/^( +)(noise_reduction|input_audio_noise_reduction):\n\1  not:\n\1    type:\n\1      - array\n\1      - string\n\1      - number\n\1      - boolean$/"$1$2:\n$1  type: [object, \"null\"]"/gme;
  ' "${input_path}" > "${output_path}"
}

apply_exclusive_minimum_fixup() {
  local input_path="$1"
  local output_path="$2"

  awk '
    function leading_spaces(line_text, i, ch, count) {
      count = 0
      for (i = 1; i <= length(line_text); i++) {
        ch = substr(line_text, i, 1)
        if (ch == " ") {
          count++
        } else {
          break
        }
      }
      return count
    }

    function flush_pending_as_original(i) {
      if (!pending_minimum) {
        return
      }
      print pending_line
      for (i = 1; i <= buffered_count; i++) {
        print buffered_lines[i]
      }
      pending_minimum = 0
      pending_indent_level = -1
      pending_indent = ""
      pending_minimum_value = ""
      pending_line = ""
      buffered_count = 0
      delete buffered_lines
    }

    {
      if (pending_minimum) {
        current_indent = leading_spaces($0)
        if ($0 ~ "^" pending_indent "exclusiveMinimum: true[[:space:]]*$") {
          for (i = 1; i <= buffered_count; i++) {
            print buffered_lines[i]
          }
          print pending_indent "exclusiveMinimum: " pending_minimum_value
          pending_minimum = 0
          pending_indent_level = -1
          pending_indent = ""
          pending_minimum_value = ""
          pending_line = ""
          buffered_count = 0
          delete buffered_lines
          next
        }

        if ($0 !~ /^[[:space:]]*$/ && current_indent < pending_indent_level) {
          flush_pending_as_original()
        } else {
          buffered_lines[++buffered_count] = $0
          next
        }
      }

      if ($0 ~ /^[[:space:]]*minimum:[[:space:]]*-?[0-9]+([.][0-9]+)?([eE][+-]?[0-9]+)?[[:space:]]*$/) {
        pending_minimum = 1
        pending_indent = $0
        sub(/minimum:.*$/, "", pending_indent)
        pending_indent_level = length(pending_indent)
        pending_minimum_value = $0
        sub(/^[[:space:]]*minimum:[[:space:]]*/, "", pending_minimum_value)
        sub(/[[:space:]]*$/, "", pending_minimum_value)
        pending_line = $0
        buffered_count = 0
        delete buffered_lines
        next
      }

      print
    }

    END {
      flush_pending_as_original()
    }
  ' "${input_path}" > "${output_path}"
}

apply_realtime_client_secret_response_fixup() {
  local input_path="$1"
  local output_path="$2"

  awk '
    function leading_spaces(line_text, i, ch, count) {
      count = 0
      for (i = 1; i <= length(line_text); i++) {
        ch = substr(line_text, i, 1)
        if (ch == " ") {
          count++
        } else {
          break
        }
      }
      return count
    }

    function print_session_discriminator_mapping() {
      print "            mapping:"
      print "              realtime: '\''#/components/schemas/RealtimeSessionCreateResponse'\''"
      print "              transcription: '\''#/components/schemas/RealtimeTranscriptionSessionCreateResponseGA'\''"
    }

    function print_realtime_session_response_ref() {
      if (!printed_realtime_session_response_ref) {
        print "            - $ref: '\''#/components/schemas/RealtimeSessionCreateResponse'\''"
        printed_realtime_session_response_ref = 1
      }
    }

    {
      line = $0

      if (skip_existing_mapping) {
        current_indent = leading_spaces(line)
        if (current_indent == mapping_indent && line ~ /^[[:space:]]*mapping:[[:space:]]*$/) {
          next
        }
        if (line !~ /^[[:space:]]*$/ && current_indent <= mapping_indent) {
          skip_existing_mapping = 0
        } else {
          next
        }
      }

      if (in_target_schema && line ~ /^    [A-Za-z0-9_.-]+:[[:space:]]*$/ && line !~ /^    RealtimeCreateClientSecretResponse:[[:space:]]*$/) {
        in_target_schema = 0
        in_session_property = 0
        in_session_discriminator = 0
      }

      if (!in_target_schema && line ~ /^    RealtimeCreateClientSecretResponse:[[:space:]]*$/) {
        in_target_schema = 1
        in_session_property = 0
        print line
        next
      }

      if (in_target_schema && line ~ /^        session:[[:space:]]*$/) {
        in_session_property = 1
        printed_realtime_session_response_ref = 0
        print line
        next
      }

      if (in_target_schema && in_session_property && line !~ /^[[:space:]]*$/ && line !~ /^          /) {
        in_session_property = 0
        in_session_discriminator = 0
      }

      if (in_target_schema && in_session_property && line ~ /^            - \$ref: ["'\'']?#\/components\/schemas\/RealtimeSessionCreateResponse(GA)?["'\'']?[[:space:]]*$/) {
        print_realtime_session_response_ref()
        next
      }

      if (in_target_schema && in_session_property && line ~ /^          discriminator:[[:space:]]*$/) {
        in_session_discriminator = 1
        print line
        next
      }

      if (in_session_discriminator && line ~ /^            propertyName:[[:space:]]*type[[:space:]]*$/) {
        print line
        print_session_discriminator_mapping()
        in_session_discriminator = 0
        skip_existing_mapping = 1
        mapping_indent = 12
        next
      }

      print line
    }
  ' "${input_path}" > "${output_path}"
}

split_transcription_session_schemas() {
  local input_path="$1"
  local output_path="$2"

  # Keep the REST secret required. WebSocket updates use a copy without that requirement.
  awk '
    function print_update_schema(   i, line, in_required, printed_required) {
      for (i = 1; i <= session_line_count; i++) {
        line = session_lines[i]
        if (i == 1) {
          sub(/RealtimeTranscriptionSessionCreateResponse:$/, "RealtimeTranscriptionSessionUpdatedResponse:", line)
        }
        if (line == "      required:") { in_required = 1; printed_required = 0; continue }
        if (in_required && line ~ /^        - /) {
          if (line == "        - client_secret") continue
          if (!printed_required) { print "      required:"; printed_required = 1 }
          print line
          continue
        }
        in_required = 0
        print line
      }
    }
    /^    [A-Za-z0-9_.-]+:$/ {
      if (in_session) print_update_schema()
      in_session = ($0 == "    RealtimeTranscriptionSessionCreateResponse:")
      in_event = ($0 == "    RealtimeServerEventTranscriptionSessionUpdated:")
    }
    {
      line = $0
      if (in_session) session_lines[++session_line_count] = line
      if (in_event && line ~ /^          \$ref: ["\047]?#\/components\/schemas\/RealtimeTranscriptionSessionCreateResponse["\047]?$/) {
        line = "          $ref: \"#/components/schemas/RealtimeTranscriptionSessionUpdatedResponse\""
      }
      print line
    }
    END { if (in_session) print_update_schema() }
  ' "${input_path}" > "${output_path}"
}

comment_webhook_sections() {
  local input_path="$1"
  local output_path="$2"

  awk '
    function comment_line(line_text) {
      if (line_text ~ /^#/) {
        return line_text
      }
      if (line_text == "") {
        return "#"
      }
      return "# " line_text
    }

    function leading_spaces(line_text, i, ch, count) {
      count = 0
      for (i = 1; i <= length(line_text); i++) {
        ch = substr(line_text, i, 1)
        if (ch == " ") {
          count++
        } else {
          break
        }
      }
      return count
    }

    {
      line = $0

      if (in_webhooks_block) {
        if (line ~ /^[A-Za-z0-9_.-]+:[[:space:]]*$/) {
          in_webhooks_block = 0
        } else {
          print comment_line(line)
          next
        }
      }

      if (in_webhook_events_block) {
        current_indent = leading_spaces(line)
        if ((current_indent == webhook_events_indent && line ~ /^[[:space:]]*- id:[[:space:]]+/ && line !~ /webhook-events[[:space:]]*$/) || (line !~ /^[[:space:]]*$/ && current_indent < webhook_events_indent)) {
          in_webhook_events_block = 0
        } else {
          print comment_line(line)
          next
        }
      }

      if (line ~ /^webhooks:[[:space:]]*$/) {
        in_webhooks_block = 1
        print comment_line(line)
        next
      }

      if (line ~ /^[[:space:]]*- id: webhook-events[[:space:]]*$/) {
        in_webhook_events_block = 1
        webhook_indent_text = line
        sub(/- id: webhook-events[[:space:]]*$/, "", webhook_indent_text)
        webhook_events_indent = length(webhook_indent_text)
        print comment_line(line)
        next
      }

      print line
    }
  ' "${input_path}" > "${output_path}"
}

# The generator omits these nullable unions. Keep the non-null schema and let
# optional Swift fields represent absence. Remove the inline VAD discriminator
# because the generator requires referenced cases for discriminated unions.
# OpenAI can also label a successful WebRTC SDP answer as text/plain.
apply_realtime_control_fixups() {
  awk '
    call_created && (/^  [^ ]/ || /^      [^ ]/ || /^        [^ ]/) {
      if (call_has_sdp && !call_has_text) {
        print "            text/plain:"
        print "              schema:"
        print "                type: string"
        print "                description: SDP answer produced by OpenAI for the peer connection."
      }
      call_created = call_has_sdp = call_has_text = 0
    }
    /^  [^ ]/ { realtime_call = ($0 == "  /realtime/calls:") }
    realtime_call && $0 == "        \"201\":" { call_created = 1 }
    call_created && /^            application\/sdp:$/ { call_has_sdp = 1 }
    call_created && /^            text\/plain:$/ { call_has_text = 1 }
    /^    [A-Za-z0-9_.-]+:$/ {
      target = ($0 == "    RealtimeResponse:" || $0 == "    RealtimeResponseCreateParams:")
      turn_detection = ($0 == "    RealtimeTurnDetection:")
      realtime_error = ($0 == "    RealtimeServerEventError:")
    }
    realtime_error && /^              anyOf:$/ {
      print "              type: string"; skip_error_union = 1; next
    }
    skip_error_union && /^                / { next }
    { skip_error_union = 0 }
    turn_detection && /^      anyOf:$/ { next }
    turn_detection && /^        - title:/ { sub(/^        - /, "      "); print; next }
    turn_detection && /^        - type: "null"$/ { next }
    turn_detection && /^          discriminator:$/ { next }
    turn_detection && /^            propertyName: type$/ { next }
    turn_detection && /^          / {
      sub(/^    /, ""); print; next
    }
    target && /^      properties:$/ {
      print
      print "        metadata:"
      print "          type: object"
      print "          description: Client values echoed on response events."
      print "          additionalProperties:"
      print "            type: string"
      next
    }
    target && /^        metadata:$/ { skip_metadata = 1; next }
    skip_metadata && /^          / { next }
    { skip_metadata = 0; print }
  ' "$1" > "$2"
}

apply_response_input_fixup() {
  # Generate discriminated choices for input items, message roles, and content.
  # Each message role supplies its own required content schema.
  perl -0pe '
    s{^    RealtimeResponseInputFunctionCall:\n.*?(?=^    RealtimeServerEvent:)}{
      my $input = $&;
      $input =~ s/^( +)anyOf:$/${1}oneOf:/gm;
      $input =~ s/^          not:\n            enum:\n              - root\n//gm;
      $input =~ s/^      not:\n(?:^        [^\n]*\n)+//gm;
      $input =~ s/^      type: object\n      properties:\n        type:\n          type: string\n          enum:\n            - message\n      required:\n        - type\n(?=      discriminator:)//gm;
      $input =~ s/^        role:\n          type: string\n        content:\n          type: array\n          minItems: 1\n      required:\n        - type\n        - role\n        - content\n      additionalProperties: false/      required:\n        - type/gm;
      $input =~ s/^(                (?:additionalProperties: false|\$ref: .*\/RealtimeResponseInputText")\n|                  - \$ref: .*\/RealtimeResponseInputImage"\n)(?=    RealtimeResponseInput(?:Message|Text))/$1          required:\n            - role\n            - content\n/gm;
      $input;
    }gmse;
  ' "$1" > "$2"
}

apply_translation_fixups() {
  # The generator skips anyOf with a null branch. Use the OpenAPI type array.
  perl -0pe '
    s{^    RealtimeTranslation(?:ServerEventSession\w+Delta|Session(?:CreateRequest|UpdateRequest)?):\n.*?(?=^    \w+:)}{
      my $schema = $&;
      $schema =~ s{^( +)(elapsed_ms|transcription|noise_reduction):\n\1  anyOf:\n\1    - type: (object|integer)\n(.*?)^\1    - type: "null"$}{
        my ($indent, $field, $type, $details) = ($1, $2, $3, $4);
        $details =~ s/^$indent    /$indent/gm;
        "$indent$field:\n$indent  type: [$type, \"null\"]\n" . $details =~ s/\n\z//r;
      }gmse;
      $schema;
    }gmse;
  ' "$1" > "$2"
}

apply_spec_fixups() {
  local stage_one="$STAGING_DIR/stage1.yaml"
  local stage_two="$STAGING_DIR/stage2.yaml"
  local stage_three="$STAGING_DIR/stage3.yaml"
  local stage_four="$STAGING_DIR/stage4.yaml"
  local stage_five="$STAGING_DIR/stage5.yaml"
  local stage_six="$STAGING_DIR/stage6.yaml"
  local stage_seven="$STAGING_DIR/stage7.yaml"
  local stage_eight="$STAGING_DIR/stage8.yaml"
  apply_numeric_fixups "${RAW_SPEC_PATH}" "${stage_one}"
  apply_exclusive_minimum_fixup "${stage_one}" "${stage_two}"
  apply_realtime_client_secret_response_fixup "${stage_two}" "${stage_three}"
  split_transcription_session_schemas "${stage_three}" "${stage_four}"
  apply_noise_reduction_fixup "${stage_four}" "${stage_five}"
  apply_realtime_control_fixups "${stage_five}" "${stage_six}"
  apply_response_input_fixup "${stage_six}" "${stage_seven}"
  apply_translation_fixups "${stage_seven}" "${stage_eight}"
  comment_webhook_sections "${stage_eight}" "${FIXED_SPEC_PATH}"
  strip_trailing_whitespace "${FIXED_SPEC_PATH}"
}

validate_fixups() {
  if ! awk '
    /^    [A-Za-z0-9_.-]+:$/ {
      response = ($0 == "    RealtimeResponse:" || $0 == "    RealtimeResponseCreateParams:")
      turn_detection = ($0 == "    RealtimeTurnDetection:")
    }
    response && /^        metadata:$/ { metadata_count++ }
    turn_detection && /^      oneOf:$/ { vad_union++ }
    turn_detection && /^      discriminator:$/ { invalid_discriminator++ }
    END { exit !(metadata_count == 2 && vad_union == 1 && invalid_discriminator == 0) }
  ' "${FIXED_SPEC_PATH}"; then
    echo "Fixup validation failed: missing Realtime response metadata or VAD union." >&2
    exit 1
  fi

  if grep -Eq 'minimum: -9223372036854776000' "${FIXED_SPEC_PATH}"; then
    echo "Fixup validation failed: found unsupported minimum value in ${FIXED_SPEC_PATH}." >&2
    exit 1
  fi

  if grep -Eq 'maximum: 9223372036854776000' "${FIXED_SPEC_PATH}"; then
    echo "Fixup validation failed: found unsupported maximum value in ${FIXED_SPEC_PATH}." >&2
    exit 1
  fi

  if grep -Eq '^webhooks:[[:space:]]*$' "${FIXED_SPEC_PATH}"; then
    echo "Fixup validation failed: webhooks block was not commented out." >&2
    exit 1
  fi

  if grep -Eq '^[[:space:]]*- id: webhook-events[[:space:]]*$' "${FIXED_SPEC_PATH}"; then
    echo "Fixup validation failed: webhook-events section was not commented out." >&2
    exit 1
  fi

  if grep -Eq 'exclusiveMinimum: true' "${FIXED_SPEC_PATH}"; then
    echo "Fixup validation failed: found boolean exclusiveMinimum in ${FIXED_SPEC_PATH}." >&2
    exit 1
  fi

  if ! awk '
    function validate_ref(ref) {
      if (ref ~ /#\/components\/schemas\/RealtimeSessionCreateResponse$/) {
        legacy_ref = 1
      } else if (ref ~ /#\/components\/schemas\/RealtimeSessionCreateResponseGA$/) {
        ga_ref = 1
      } else if (ref !~ /#\/components\/schemas\/RealtimeTranscriptionSessionCreateResponseGA$/) {
        unexpected_ref = 1
      }
    }
    /^    RealtimeCreateClientSecretResponse:[[:space:]]*$/ { in_target = 1; next }
    in_target && /^    [A-Za-z0-9_.-]+:[[:space:]]*$/ { in_target = 0; in_session = 0; in_oneof = 0 }
    in_target && /^        session:[[:space:]]*$/ { in_session = 1; next }
    in_target && in_session && /^[[:space:]]*$/ { next }
    in_target && in_session && !/^          / { in_session = 0; in_oneof = 0 }
    in_target && in_session && /^          oneOf:[[:space:]]*$/ { in_oneof = 1; next }
    in_target && in_oneof && /^            - \$ref:[[:space:]]*>-[[:space:]]*$/ { pending_ref = 1; next }
    in_target && in_oneof && pending_ref && /^                #\/components\/schemas\// { ref = $0; sub(/^[[:space:]]*/, "", ref); validate_ref(ref); pending_ref = 0; next }
    in_target && in_oneof && /^            - \$ref:/ { ref = $0; sub(/^            - \$ref:[[:space:]]*/, "", ref); gsub(/["'\'']/, "", ref); validate_ref(ref); next }
    in_target && in_session && /^            mapping:[[:space:]]*$/ { mapping_count++ }
    in_target && in_session && /^              realtime: ["'\'']#\/components\/schemas\/RealtimeSessionCreateResponse["'\''][[:space:]]*$/ { realtime_mapping = 1 }
    in_target && in_session && /^              transcription: ["'\'']#\/components\/schemas\/RealtimeTranscriptionSessionCreateResponseGA["'\''][[:space:]]*$/ { transcription_mapping = 1 }
    END { exit(!pending_ref && legacy_ref && !ga_ref && !unexpected_ref && mapping_count == 1 && realtime_mapping && transcription_mapping ? 0 : 1) }
  ' "${FIXED_SPEC_PATH}"; then
    echo "Fixup validation failed: unexpected RealtimeCreateClientSecretResponse.session oneOf refs or invalid discriminator mapping in ${FIXED_SPEC_PATH}." >&2
    exit 1
  fi

  if ! awk '
    /^    RealtimeServerEventTranscriptionSessionUpdated:$/ { in_event = 1; found_event = 1; next }
    in_event && /^    [A-Za-z0-9_.-]+:$/ { in_event = 0 }
    in_event && /^          \$ref:/ {
      if ($0 == "          $ref: \"#/components/schemas/RealtimeTranscriptionSessionUpdatedResponse\"") {
        updated_ref++
      } else {
        unexpected_ref++
      }
    }
    END { exit !(found_event && updated_ref == 1 && unexpected_ref == 0) }
  ' "${FIXED_SPEC_PATH}"; then
    echo "Fixup validation failed: transcription session update does not use the WebSocket schema in ${FIXED_SPEC_PATH}." >&2
    exit 1
  fi

}
