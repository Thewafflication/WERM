# REQ-0001: WFC VB6 Program

**Content type:** Project requirement

**Status:** Accepted

**Source:** Stakeholder decision and ADR-0014 (superseding ADR-0001)

## Scope

This requirement applies to the WERM program from version 0.1.0.

## Requirement

WERM shall be a Windows x64 desktop program built from the VB6
project `src/Werm.vbp` with WFC 0.9.10 or later, identifying itself as
Waughtal Enterprise Resource Management with its release version.

## Rationale

The stakeholder decided that WERM continues as a VB6 program built with WFC,
the stakeholder's VB6-compatible toolchain (ADR-0014).

## Verification

**Method:** Inspection and test

**References:** `TC-0001`, `TC-0002`, `TC-0028`

Inspect the project and the toolchain the tests run with, and install the
built package. Verification passes when the project is a Windows program
started from its main form, built with WFC 0.9.10 or later, carries its release
version and the product name, and the installed program starts.

## Relationships

- **Derived from:** Stakeholder decision
- **Depends on:** [ADR-0014](../adr-0014-build-werm-as-a-vb6-program-with-wfc.md)
- **Conflicts with:** None known

## Tailoring

None.

## Implementation Record

`src/Werm.vbp` is built by `tools/Build-Werm.ps1` with the
WFC release pinned in `tools/Get-Wfc.ps1`. Until 2026-12-03 this requirement
targeted .NET Framework 4.8 (ADR-0001).
