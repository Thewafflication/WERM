# TC-0002: Application Identity

**Status:** Controlled

**Requirement:** `REQ-0001`

**Level:** Unit test

**Priority:** Required release gate

**Implementation:** `tests/modTests.bas`

**Execution contract:** [Automated controlled-test execution contract](automated-test-execution-contract.md)

**Technique:** Requirements-based example

## Objective

Verify that the program's module constants and its project (`src/Werm.vbp`)
carry one WERM identity: the name and the milestone version.

## Procedure

Run the controlled tests through `tools/Run-WermTests.ps1`.

## Expected Result

The short name is `WERM`, the product name is Waughtal Enterprise Resource
Management, the milestone identity and the project version are `0.1.0`, and
the test records `PASS`.
