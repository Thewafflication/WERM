# Waughtal Enterprise Resource Management

WERM is a Windows label-printing application. It maintains product, customer,
and customer-specific price data in SQLite through ODBC, populates a Microsoft
Word label template, and prints through Word to a label printer.

WERM is a Visual Basic 6 program, built into a native x64 executable with
[WFC](https://github.com/Thewafflication/wfc)
([ADR-0014](docs/adr-0014-build-werm-as-a-vb6-program-with-wfc.md)). Version
0.1.0 deliberately excludes barcode and PDF behavior.

## Install

WERM needs 64-bit Windows, 64-bit Microsoft Word, and the
[Microsoft Visual C++ runtime (x64)](https://aka.ms/vs/17/release/vc_redist.x64.exe),
which a new Windows installation does not have. Each
[release](https://github.com/Thewafflication/WERM/releases) is a signed WPM
package with its own SQLite ODBC driver. From an administrator prompt:

```powershell
Invoke-WebRequest https://github.com/Thewafflication/WERM/releases/latest/download/werm-release.public -OutFile werm-release.public
wpm trust add werm-release.public
wpm repo add https://github.com/Thewafflication/WERM/releases/latest/download
wpm update
wpm install werm
```

The first three commands are needed once; afterwards `wpm update` finds each new
release. On its first start, WERM's setup dialog creates or selects a database
and initializes the maintenance password in the same step.
The installer adds a WERM shortcut to the all-users Start Menu and removes it
when the package is uninstalled.

On the **Print label** page, search active products by PLU or description.
Tagged Word examples for several common DYMO LabelWriter sizes are included in
[`docs/examples/`](docs/examples/); review the
[template contract](docs/word-template-contract.md) and test each layout with
the actual printer and stock before production use.

Set up a workstation with
[`docs/workstation-configuration.md`](docs/workstation-configuration.md) and
author label templates against
[`docs/word-template-contract.md`](docs/word-template-contract.md).

## Build and test

```powershell
.\tools\Build-SqliteOdbc.ps1 -Architecture x64   # the SQLite ODBC driver, from pinned source
.\tools\Build-Werm.ps1                           # out\bin\x64\Werm.exe
.\tools\Run-WermTests.ps1 -Interpret             # the controlled tests
.\tools\Test-WermGui.ps1                         # drives the real window
.\tools\Build-WpmPackage.ps1 -Version 0.1.6-dev  # out\packages
```

The scripts download the pinned WFC release into `out\tools`; pass `-Wfc` to
use another `wfc.exe`. The sources are in `src/`, the tests in `tests/`; see
the [implementation notes](docs/vb6-port.md).

Project decisions, requirements, installation instructions, the milestone plan
and the [release records](docs/releases/README.md) are indexed in
[`docs/README.md`](docs/README.md).
