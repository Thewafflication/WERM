# WERM Installed Package

WERM 0.1.0 is a Windows label-printing application. It reads and maintains
SQLite data through ODBC, populates tagged Microsoft Word content controls, and
prints directly through Word. It does not generate a PDF or store/generate/
print a barcode.

Before launching WERM, read:

- `docs/workstation-configuration.md` for Windows,
  Word, SQLite ODBC, printer, bitness, and environment settings;
- `docs/database-installation.md` for the Waughtal Shell
  entry point and recovery behavior; and
- `docs/word-template-contract.md` for the nine exact
  required content-control tags.

Run `Werm.exe`, then use **Database configuration** to choose the SQLite file
and the package-installed ODBC driver or an approved DSN. The packaged driver
is the default. The screen can create a missing database with the WERM schema,
test it, and save the choices for the current Windows user. Printing remains
available while maintenance is locked. Product, customer, and price Save
buttons require an initialized password and authenticated operator session.
Product audit history is read-only in the Product area.

Managed deployments may set the documented `WERM_*` environment variables;
they take precedence over the screen's per-user settings and are identified on
the screen.

The package identity and source revision are in `.wpm/package.txt`. A CI or
engineering-candidate version is not an approved release unless accompanied by
the project's passing readiness and release records.

Driver source identity, input and output digests, and license terms are under
`drivers/` and `docs/third-party-notices.md`. WPM removal unregisters only the
driver name and path owned by that package version.
