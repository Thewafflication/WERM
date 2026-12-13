# WERM Installed Package

WERM is a Windows label-printing application. It reads and maintains
SQLite data through ODBC, populates tagged Microsoft Word content controls, and
prints directly through Word. It does not generate a PDF or store/generate/
print a barcode.

The WPM installer creates a WERM shortcut in the all-users Start Menu and
removes it when the package is uninstalled.

Before launching WERM, read:

- `docs/workstation-configuration.md` for Windows,
  Word, SQLite ODBC, printer, bitness, and environment settings;
- `docs/database-installation.md` for the Waughtal Shell
  entry point and recovery behavior; and
- `docs/word-template-contract.md` for the nine exact
  required content-control tags.

On first launch, use the setup dialog to create or choose a SQLite database and
initialize the maintenance password. The packaged ODBC driver is the default;
the **Database configuration** page can change and test the saved connection.
On the **Print label** page, **Search...** finds active products by PLU or
description. Printing remains available while maintenance is locked. Product,
customer, and price Save buttons require an initialized password and
authenticated operator session. Product audit history is read-only in the
Product area.

The package includes tagged Word examples under `docs/examples/` for nominal
DYMO LabelWriter 30384, 30256, 30252, and 30334 stock sizes. These are test
layouts, not approved production labels. Review each layout and driver setting
against the actual printer and stock before printing.

Managed deployments may set the documented `WERM_*` environment variables;
they take precedence over the screen's per-user settings and are identified on
the screen.

The package identity and source revision are in `.wpm/package.txt`. A CI or
engineering-candidate version is not an approved release unless accompanied by
the project's passing readiness and release records.

Driver source identity, input and output digests, and license terms are under
`drivers/` and `docs/third-party-notices.md`. WPM removal unregisters only the
driver name and path owned by that package version.
