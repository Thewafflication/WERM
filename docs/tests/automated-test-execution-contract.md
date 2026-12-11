# Automated Controlled-Test Execution Contract

**Applies to:** `TC-0001` through `TC-0024`, `TC-0029`, and `TC-0030`

This controlled contract supplies the common test-case content incorporated by
reference into each automated WERM specification. A case-specific document's
objective, preconditions, procedure, expected result, or postcondition takes
precedence when it is more specific.

## Design and implementation references

- `tests/WermTests.vbp` and `tests/modTests.bas` contain the controlled case
  registration (identifier, references, title), deterministic fixtures,
  procedure implementation, and assertions, built from the same `src/`
  modules and classes as WERM.
- `tools/Run-WermTests.ps1` checks the WFC version, registers the SQLite ODBC
  driver as a temporary per-user data source, passes the source revision, WFC
  version and architecture to the tests, runs them compiled and (with
  `-Interpret`) in the WFC interpreter, and returns their status.
- `.github/workflows/build.yml` runs both executions on an x64 runner and
  retains the program, package, dependencies, and XML evidence for 30 days.

## Preconditions, environment, and assumptions

- The repository and WSP submodule are at the test baseline identified by the
  execution record.
- The pinned WFC release (`tools/Get-Wfc.ps1`, 0.9.10 or later) and the
  source-built SQLite ODBC driver for x64 are available.
- The tests, program modules, migration, and scripts come from the same source
  revision.
- Tests use real disposable SQLite databases through the SQLite ODBC driver,
  and in-process doubles for Word documents and credential stores unless the
  case names an external process or filesystem fixture. Microsoft Word and a
  physical printer are not assumed for automated cases.

## Inputs and initial state

The runner sets `WERM_TEST_ODBC_DSN`, `WERM_SOURCE_REVISION`,
`WERM_TEST_WFC_VERSION`, `WERM_TEST_ARCHITECTURE`, and a new XML result path.
Each case creates its stated objects or disposable databases and files in a
new temporary folder from controlled values in `tests/modTests.bas`; it does
not consume production database data or settings.

## Procedure and objective pass criteria

1. Run `tools/Run-WermTests.ps1 -Interpret` for x64.
2. The program executes every registered case exactly once per execution and
   compares actual results with the case-specific expected result.
3. A case passes only when every assertion holds and no unexpected error is
   raised.
4. The execution passes only when all required cases pass, the program exits
   zero, and the XML contains the exact source revision, architecture, WFC
   version and execution mode, case IDs, references, verdicts, timings, and
   failure diagnostics.

The test-design technique is a requirements-based scenario using equivalence
partitioning, boundary values, decision-table combinations, or fault injection
where named by the case objective and controlled fixture.

## Postconditions and cleanup

Production data and configuration remain unchanged; the temporary data source
is removed. Machine-readable evidence remains only at the declared
`out/test-results/x64/` path (`werm-test-results.xml` compiled,
`werm-test-results-interpreter.xml` interpreted) and in the corresponding
GitHub Actions artifact.
