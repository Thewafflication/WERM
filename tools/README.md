# WERM Tools

**Content type:** Implementation support

- [install-werm-database.wsh](install-werm-database.wsh) is the Waughtal Shell
  entry point for creating or validating the WERM SQLite database.
- [Install-WermDatabase.ps1](Install-WermDatabase.ps1) is the narrow ODBC
  worker launched by the Waughtal Shell 1.4.0 script.
- [Build-SqliteOdbc.ps1](Build-SqliteOdbc.ps1) builds the pinned SQLite ODBC
  0.99991 and SQLite 3.43.2 sources for x86 or x64 with verified inputs.
- [Install-SqliteOdbcDriver.ps1](Install-SqliteOdbcDriver.ps1) installs,
  verifies, or removes the versioned architecture-specific driver registration.
- [Set-WermStartMenuShortcut.ps1](Set-WermStartMenuShortcut.ps1) creates or
  removes the all-users WERM Start Menu shortcut for the installed executable.
- [Test-WermSqliteOdbc.ps1](Test-WermSqliteOdbc.ps1) executes controlled real
  ODBC and Waughtal Shell integration states on a disposable runner.
- [Test-WermWpmInstall.ps1](Test-WermWpmInstall.ps1) proves WPM install,
  startup, external-state preservation, and removal on a disposable runner.
- [Get-Wfc.ps1](Get-Wfc.ps1) downloads the pinned WFC release and checks its
  digest.
- [Build-Werm.ps1](Build-Werm.ps1) builds `src/Werm.vbp` with WFC for x64.
- [Run-WermTests.ps1](Run-WermTests.ps1) runs the controlled tests and writes
  source- and architecture-identified XML.
- [Test-WermGui.ps1](Test-WermGui.ps1) drives the real window with a script and
  keeps screenshots.
- [Test-WermPhysicalPrint.ps1](Test-WermPhysicalPrint.ps1) requires explicit
  confirmation and submits one synthetic label to the DYMO LabelWriter 450.
- [Install-Wpm.ps1](Install-Wpm.ps1) installs the pinned WPM on a CI runner.
- [Build-WpmPackage.ps1](Build-WpmPackage.ps1) checks the program's identity and
  builds and structurally validates the WPM package.
- [Test-WermPackageSignature.ps1](Test-WermPackageSignature.ps1) checks a
  package's signature against the release key.
- [Get-WermReleaseVersion.ps1](Get-WermReleaseVersion.ps1),
  [New-WermManualResults.ps1](New-WermManualResults.ps1),
  [Test-WermReleaseGate.ps1](Test-WermReleaseGate.ps1),
  [New-WermReadinessRecord.ps1](New-WermReadinessRecord.ps1),
  [New-WermReleaseNotes.ps1](New-WermReleaseNotes.ps1) and
  [New-WpmReleaseIndex.ps1](New-WpmReleaseIndex.ps1) decide the version, check
  the release gate, and write the generated records, notes, and WPM index of a
  release.
- [Test-WermTraceability.ps1](Test-WermTraceability.ps1) rejects missing,
  duplicate, or inconsistent requirement, test, and result relationships.
- [New-WermDymoTemplates.py](New-WermDymoTemplates.py) generates the tagged
  DYMO-size Word example templates from the existing 59 x 190 mm sample.
- [New-WermTestReport.ps1](New-WermTestReport.ps1) combines the compiled and
  interpreted XML, integration results, package digest, and manual statuses into
  Markdown and JSON.

See the [database installation instructions](../docs/database-installation.md)
for prerequisites, usage, expected results, and recovery guidance.
