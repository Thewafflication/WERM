# TC-0003: Explicit Process Architecture

**Status:** Controlled

**Decision:** `ADR-0014`

**Level:** Build verification

**Priority:** Required release gate

**Implementation:** `tests/modTests.bas`

**Execution contract:** [Automated controlled-test execution contract](automated-test-execution-contract.md)

**Technique:** Decision-based configuration coverage

## Objective

Verify that the tests run as the explicitly requested x64 process, the
architecture WERM is built and packaged for.

## Procedure

Run `tools/Run-WermTests.ps1 -Architecture x64`. The wrapper supplies the
selected architecture to the tests, compiled and (with `-Interpret`) in the
WFC interpreter.

## Expected Result

The process architecture equals the requested architecture in each execution,
each execution records `PASS`, and the XML evidence identifies the actual
process architecture.
