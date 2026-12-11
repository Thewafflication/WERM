# ADR-0014: Build WERM as a VB6 Program with WFC

**Status:** Accepted

**Date:** 2026-12-03

**Supersedes:** [ADR-0001](adr-0001-target-dotnet-framework-4-8.md),
[ADR-0008](adr-0008-use-wpf-and-x86-x64-packages.md)

## Context

WERM 0.1.0 was first written as a C# WPF application for .NET Framework 4.8,
packaged for x86 and x64 (ADR-0001, ADR-0008). The owner develops WFC, a
toolchain that compiles and runs Visual Basic 6 projects, with VB6 forms, ADO
over ODBC (wfc-adodb), the common dialogs, MSComctlLib and late-bound COM
Automation. A VB6 port of WERM was written and verified against the same
database schema, settings file, Word template contract and controlled tests,
and was published beside the C# application in `v0.1.0-rc.1`.

The owner decided that WERM continues as the VB6 program only.

## Decision

- WERM is the VB6 project `src/Werm.vbp`, built with WFC 0.9.0 or later into
  a native Windows x64 program (`tools/Build-Werm.ps1`). The C# solution is
  removed; it remains in the git history and in `v0.1.0-rc.1`.
- The controlled automated tests are the VB6 project `tests/WermTests.vbp`,
  run with WFC both compiled and in the WFC interpreter
  (`tools/Run-WermTests.ps1`), against real SQLite databases through the
  SQLite ODBC driver.
- One WPM package, `werm-x64`, is built and released. The x86 package is
  dropped: the maintenance-password hash calls Windows CNG with a 64-bit
  iteration count, which the x64 declaration carries.
- The decisions on SQLite, ODBC, Word, the audit model, PBKDF2-HMAC-SHA512,
  tagged content controls and per-user settings (ADR-0002 to ADR-0007,
  ADR-0009 to ADR-0013) stand, implemented in VB6: ADO for the ODBC access,
  Windows CNG (`BCryptDeriveKeyPBKDF2`) for the password hash, late-bound
  `Word.Application` for the labels, MSXML for the settings file.

## Consequences

- Databases, settings files and maintenance-password verifiers written by the
  C# application work unchanged.
- Building WERM needs WFC; CI downloads the pinned WFC release and checks its
  digest (`tools/Get-Wfc.ps1`).
- `REQ-0001` now requires the WFC-built VB6 program; `TC-0001` and `TC-0003`
  verify the build target and the x64 process.
- Requirements that named WPF or .NET assemblies now refer to the VB6 form and
  modules; their behavior is unchanged.

## Related

- [REQ-0001: WFC VB6 program](requirements/req-0001-wfc-vb6-program.md)
- [Implementation notes](vb6-port.md)
