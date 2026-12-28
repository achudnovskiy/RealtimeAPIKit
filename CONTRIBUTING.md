# Contributing to RealtimeAPIKit

## AI assistance

Codex and other AI tools can help with code, tests, and documentation. If an AI tool drafts or substantially rewrites part of a change, name the tool and describe what it helped with in the pull request.

The contributor is responsible for the change and for reporting what they verified. A maintainer reviews the diff before merge.

## Generated Swift sources

The scripts generate `Sources/RealtimeAPIKit/Generated` from the checked-in OpenAPI spec using the pinned Swift OpenAPI Generator and the repository’s event generator. Change the generator inputs or scripts and regenerate the Swift files. See the [spec fixes](OpenAPI/README.md).

Run `swift test --only-use-versions-from-resolved-file` for package changes, `scripts/check_consumer.sh` for README examples, and `scripts/generate_openapi.sh --check` for generator or spec changes.
