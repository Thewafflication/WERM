# Release Records

This directory contains the release readiness records, manual test results, and
release decisions. Each GitHub Actions run also keeps its package, test
results, test report, and traceability record for 30 days in its
`werm-x64-<source-revision>` artifact.

- [0.1.0 readiness record](0.1.0-readiness.md): approved with exceptions
- [0.1.0 manual result inventory](0.1.0-manual-results.json)

## Publishing a release

Pushing a tag `v<version>` runs the Build and Test workflow, which builds and
tests WERM, builds the WPM package `werm-x64` at that version, and publishes it
as a GitHub release with `index.json` (the WPM repository index), `SHA256SUMS`
and the test report.

- The tag's `<major>.<minor>.<patch>` must equal the version in
  `src/Werm.vbp`, or the build fails.
- A pre-release tag, such as `v0.1.0-rc.1`, is published as a GitHub
  pre-release.
- A full release tag, such as `v0.1.0`, is published only when
  `docs/releases/<version>-manual-results.json` records every manual test as
  `Pass`, or as `Waived` with the owner's rationale
  (`tools/Test-WermReleaseGate.ps1`). Otherwise nothing is released. The
  release notes list the waived tests.
- The package is signed when the repository has the secret
  `WPM_RELEASE_PRIVATE_KEY` (a WPM private key); without it the package is
  unsigned, and `wpm install` needs `--allow-unsigned`.
