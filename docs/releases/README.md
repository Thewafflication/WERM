# Release Records

This directory contains WSP-aligned candidate status, manual execution results,
and release decisions. A successful GitHub Actions run also retains the
generated cross-architecture test report, JSON report, and traceability record
for 30 days in its `werm-release-evidence-<source-revision>` artifact.

- [0.1.0 readiness record](0.1.0-readiness.md)
- [0.1.0 manual result inventory](0.1.0-manual-results.json)

The current readiness decision is **Reject / not ready**. Engineering builds
and WPM packages exist, but they are not an approved product release.

## Publishing a release

Pushing a tag `v<version>` runs the Build and Test workflow, which builds and
tests both applications, builds the WPM packages `werm-x86`, `werm-x64` and
`werm-vb6-x64` at that version, and publishes them as a GitHub release with
`index.json` (the WPM repository index), `SHA256SUMS` and the candidate test
report.

- The tag's `<major>.<minor>.<patch>` must equal the version in
  `src/Werm.VersionInfo.cs`, or the build fails.
- A pre-release tag, such as `v0.1.0-rc.1`, is published as a GitHub
  pre-release.
- A full release tag, such as `v0.1.0`, is published only when
  `docs/releases/<version>-manual-results.json` records every manual test as
  `Passed` (`tools/Test-WermReleaseGate.ps1`). Otherwise the publish job fails
  and nothing is released.
- The packages are signed when the repository has the secret
  `WPM_RELEASE_PRIVATE_KEY` (a WPM private key); without it they are published
  unsigned, and `wpm install` needs `--allow-unsigned`.

```powershell
git tag v0.1.0-rc.1
git push origin v0.1.0-rc.1
```
