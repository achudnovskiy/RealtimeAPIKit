#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SOURCE_DIR="$REPO_ROOT/OpenAPI"
GENERATOR_DIR="$REPO_ROOT/APIGenerator"
TARGET_DIR="$REPO_ROOT/Sources/RealtimeAPIKit/Generated"
UPSTREAM="https://raw.githubusercontent.com/openai/openai-openapi"

usage() {
  cat <<'HELP'
Usage: scripts/generate_openapi.sh [--check | --upstream-revision <commit>]

With no arguments, regenerate from the checked-in spec.
--check compares the result with the checked-in spec and Swift sources.
--upstream-revision downloads and records a specific OpenAI commit, then regenerates.
HELP
}

CHECK=false
REVISION=
case "${1:-}" in
  "")
    [[ $# -eq 0 ]] || { usage >&2; exit 2; }
    ;;
  -h|--help)
    usage
    exit 0
    ;;
  --check)
    [[ $# -eq 1 ]] || { usage >&2; exit 2; }
    CHECK=true
    ;;
  --upstream-revision)
    [[ $# -eq 2 && "$2" =~ ^[a-f0-9]{40}$ ]] || { usage >&2; exit 2; }
    REVISION="$2"
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac

STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/realtime-api-generator.XXXXXX")"
trap 'rm -rf "$STAGING_DIR"' EXIT
RAW_SPEC_PATH="$STAGING_DIR/openapi.documented.yml"
FIXED_SPEC_PATH="$STAGING_DIR/openapi.yaml"
GENERATOR_INPUT="$STAGING_DIR/APIGenerator/Sources/APIGenerator"
GENERATED_OUTPUT="$GENERATOR_INPUT/GeneratedSources"

strip_trailing_whitespace() {
  perl -pi -e 's/[ \t]+$//' "$@"
}

checksum() {
  shasum -a 256 "$1" | cut -d ' ' -f 1
}

if [[ -n "$REVISION" ]]; then
  curl --fail --silent --show-error --location --retry 3 \
    "$UPSTREAM/$REVISION/openapi.yaml" --output "$RAW_SPEC_PATH"
  strip_trailing_whitespace "$RAW_SPEC_PATH"
  printf '%s\n%s\n' "$REVISION" "$(checksum "$RAW_SPEC_PATH")" > "$STAGING_DIR/upstream.txt"
else
  cp "$SOURCE_DIR/openapi.documented.yml" "$RAW_SPEC_PATH"
  EXPECTED_CHECKSUM="$(sed -n '2p' "$SOURCE_DIR/upstream.txt")"
  if [[ "$(checksum "$RAW_SPEC_PATH")" != "$EXPECTED_CHECKSUM" ]]; then
    echo "OpenAI spec checksum differs from OpenAPI/upstream.txt." >&2
    exit 1
  fi
fi

source "$SCRIPT_DIR/openapi-fixups.sh"
apply_spec_fixups
validate_fixups

mkdir -p "$GENERATOR_INPUT"
cp "$GENERATOR_DIR/Package.swift" "$GENERATOR_DIR/Package.resolved" "$STAGING_DIR/APIGenerator/"
cp "$GENERATOR_DIR/Sources/APIGenerator/APIGenerator.swift" "$GENERATOR_INPUT/"
cp "$SOURCE_DIR/configs/openai-api.yaml" "$GENERATOR_INPUT/openapi-generator-config.yaml"
cp "$FIXED_SPEC_PATH" "$GENERATOR_INPUT/openapi.yaml"

swift package --package-path "$STAGING_DIR/APIGenerator" \
  --scratch-path "$GENERATOR_DIR/.build" \
  --only-use-versions-from-resolved-file \
  plugin --allow-writing-to-package-directory generate-code-from-openapi

if [[ ! -f "$GENERATED_OUTPUT/Client.swift" || ! -f "$GENERATED_OUTPUT/Types.swift" ]]; then
  echo "Swift OpenAPI Generator did not produce the expected client and types." >&2
  exit 1
fi
strip_trailing_whitespace "$GENERATED_OUTPUT"/*.swift
SCHEMAS="$GENERATED_OUTPUT/Types+Components+Schemas.swift"
perl "$SCRIPT_DIR/preserve_session_update_nulls.pl" "$SCHEMAS" > "$STAGING_DIR/schemas.swift"
mv "$STAGING_DIR/schemas.swift" "$SCHEMAS"
python3 "$SCRIPT_DIR/generate_realtime_events.py" \
  "$FIXED_SPEC_PATH" "$SCHEMAS" "$GENERATED_OUTPUT/RealtimeEvents.swift"

if [[ "$CHECK" == true ]]; then
  diff -q "$SOURCE_DIR/openapi.yaml" "$FIXED_SPEC_PATH"
  diff -qr "$TARGET_DIR" "$GENERATED_OUTPUT"
  echo "The checked-in spec and generated sources match."
else
  mkdir -p "$TARGET_DIR"
  for existing_file in "$TARGET_DIR"/*.swift; do
    if [[ -f "$existing_file" && ! -f "$GENERATED_OUTPUT/${existing_file##*/}" ]]; then
      rm "$existing_file"
    fi
  done
  cp "$GENERATED_OUTPUT"/*.swift "$TARGET_DIR/"
  cp "$FIXED_SPEC_PATH" "$SOURCE_DIR/openapi.yaml"
  if [[ -n "$REVISION" ]]; then
    cp "$RAW_SPEC_PATH" "$SOURCE_DIR/openapi.documented.yml"
    cp "$STAGING_DIR/upstream.txt" "$SOURCE_DIR/upstream.txt"
  fi
  echo "Regenerated RealtimeAPIKit."
fi
