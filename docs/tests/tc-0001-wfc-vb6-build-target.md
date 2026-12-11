# TC-0001: WFC VB6 Build Target

**Status:** Controlled

**Requirement:** `REQ-0001`

**Level:** Build verification

**Priority:** Required release gate

**Implementation:** `tests/modTests.bas`

**Execution contract:** [Automated controlled-test execution contract](automated-test-execution-contract.md)

**Technique:** Requirements-based attribute inspection

## Objective

Verify that WERM is the VB6 Windows program `src/Werm.vbp`, started from its
main form, and that the tests run with WFC 0.9.10 or later.

## Preconditions

- `tools/Run-WermTests.ps1` runs the tests with the WFC that builds WERM; and
- the project and the tests come from the same source revision.

## Procedure

1. Run `tools/Run-WermTests.ps1`. It passes the WFC version to the tests.
2. The case reads `src/Werm.vbp` and checks its type, startup form and main
   form, and checks the WFC version.
3. Retain the generated `werm-test-results.xml` evidence.

## Expected Result

The project is `Type=Exe`, starts with `frmMain` and includes `frmMain.frm`;
the WFC version is 0.9.10 or later; the test records `PASS`, and the runner
returns zero when all cases pass.

## Postconditions

The source tree is unchanged. Test evidence remains under `out/test-results/`.
