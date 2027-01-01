# Release Records

This directory contains the release readiness records, manual test results, and
historical release decisions. For new tags, GitHub Actions derives the manual
inventory and readiness record from [manual-test-policy.json](manual-test-policy.json)
and attaches both to the GitHub release. Update that policy only when a manual
test result, waiver, rationale, or environment changes. Each GitHub Actions run
also keeps its package, test
results, test report, and traceability record for 30 days in its
`werm-x64-<source-revision>` artifact.

- [0.1.0 readiness record](0.1.0-readiness.md): approved with exceptions
- [0.1.0 manual result inventory](0.1.0-manual-results.json)
- [0.1.1 readiness record](0.1.1-readiness.md): approved with exceptions
- [0.1.1 manual result inventory](0.1.1-manual-results.json)
- [0.1.2 readiness record](0.1.2-readiness.md): approved with exceptions
- [0.1.2 manual result inventory](0.1.2-manual-results.json)
- [0.1.3 GitHub release](https://github.com/Thewafflication/WERM/releases/tag/v0.1.3):
  generated manual results and readiness record are attached
- [0.1.4 GitHub release](https://github.com/Thewafflication/WERM/releases/tag/v0.1.4):
  generated manual results and readiness record are attached
- [0.1.5 GitHub release](https://github.com/Thewafflication/WERM/releases/tag/v0.1.5):
  DYMO-size Word examples, generated manual results, and readiness record are
  attached
- [0.1.6 GitHub release](https://github.com/Thewafflication/WERM/releases/tag/v0.1.6):
  rebuilt with a newer WFC; generated manual results and readiness record are
  attached

## Publishing a release

Pushing a tag `v<version>` runs the Build and Test workflow, which builds and
tests WERM, builds the WPM package `werm-x64` at that version, and publishes it
as a GitHub release with `index.json` (the WPM repository index), `SHA256SUMS`
and the test report.

- The tag's `<major>.<minor>.<patch>` must equal the version in
  `src/Werm.vbp`, or the build fails.
- A pre-release tag, such as `v0.1.0-rc.1`, is published as a GitHub
  pre-release.
- A full release tag, such as `v0.1.0`, is published only when the generated
  manual inventory records every manual test as `Pass`, or as `Waived` with
  the owner's rationale (`tools/Test-WermReleaseGate.ps1`). Otherwise nothing
  is released. The release includes the generated manual inventory and
  readiness record; the release notes list the waived tests.
- The package is signed with the [release key](../../release_keys/README.md)
  (secret `WPM_RELEASE_PRIVATE_KEY`), and the build fails if the signature does
  not match the public key in the repository. Without the secret the package is
  unsigned, and `wpm install` needs `--allow-unsigned`.
