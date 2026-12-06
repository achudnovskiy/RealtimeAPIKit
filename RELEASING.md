# Releasing RealtimeAPIKit

SwiftPM installs the source at a Git tag. Publish one GitHub Release per version and keep the release notes there. See [Swift package publishing](https://developer.apple.com/documentation/xcode/publishing-a-swift-package-with-xcode) and [GitHub Releases](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository).

## Choose the version

- Use `MAJOR.MINOR.PATCH` tags, following the existing `0.2.0` format.
- While the package is on `0.x`, use a patch release for compatible fixes and a minor release for new features or breaking changes. Review generated public types for breaking changes. A higher minimum Swift or OS version is a breaking change.
- From `1.0.0`, follow [Semantic Versioning](https://semver.org/) for changes to the public API.
- For a release candidate, append a suffix such as `-rc.1` and mark it as a prerelease on GitHub.

## Prepare and publish

1. Review the public API and generated changes since the previous release. For an OpenAI spec update, run `scripts/generate_openapi.sh --upstream-revision <40-character-commit>` and review the spec and generated Swift diff before merging.
2. Update the README examples and requirements if they changed. For a stable release, set the minimum version in the installation snippet to the first release in the current series that supports the examples. Keep prerelease versions out of the main installation snippet.
3. Merge the release changes into `main` when ready to publish. Confirm that the **Swift package** workflow passed for the exact commit you will tag. It runs the tests, builds the README examples in a consumer package, and checks the generated sources and event coverage. [Package CI](https://github.com/achudnovskiy/RealtimeAPIKit/actions/workflows/ci.yml?query=branch%3Amain)
4. Draft a GitHub Release with `gh release create <version> --draft --target <commit-sha> --notes-file <path>`. Use the full SHA of the checked commit. Group the notes by user-facing change. Include migration steps for breaking changes, any new requirements, the upstream OpenAI spec revision if it changed, and a link to the GitHub comparison with the previous tag. GitHub provides the source archives for the tag.
5. Publish the release. Verify that the public tag points to the checked commit. In a fresh Swift package, use the public Git URL with `exact:` set to the new tag, build an example from that release’s README, and confirm `Package.resolved` records the expected version and revision.

Keep published tags at their original commits. Publish fixes under a new version.
