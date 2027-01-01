# Workstation Configuration

WERM 0.1.6 requires 64-bit Windows, 64-bit Microsoft Word desktop, and an
installed Windows label-printer driver. WERM is a native x64 program built
with WFC; it needs the
[Microsoft Visual C++ runtime (x64)](https://aka.ms/vs/17/release/vc_redist.x64.exe),
which a new Windows installation does not have. The WPM package installs its pinned
SQLite ODBC 0.99991 runtime (x64). Mixed-bitness components cannot
communicate, so Word and the ODBC driver must be 64-bit.

Install WERM with the commands in the [README](../README.md#install). On its
first start, one setup dialog lets the user create or select a database (in
`%ProgramData%\WERM` by default, or a file they choose) and initialize the
maintenance password before WERM becomes ready.

Before starting WERM:

1. Install Microsoft Word desktop and confirm it can open the reviewed label
   template and print a test page to the label printer.
2. Install the WERM WPM package as an administrator. It registers the matching
   versioned SQLite ODBC driver and creates an all-users Start Menu shortcut.
   An approved DSN may be configured instead.
3. Start WERM. On the first start, choose or browse to a new or existing WERM
   database, then set and confirm a maintenance password of 15 to 256
   characters. For a database that already has a maintenance password, leave
   both password fields blank. WERM validates the database, initializes a
   password if needed, and saves the database choice for the Windows user.
   Use **Show password** to verify entry; passwords are hidden by default and
   the toggle is not saved.
   If setup is interrupted after the database is created, WERM resumes the
   setup dialog on the next start when no maintenance password exists.
   **Set up later** defers setup to the **Database configuration** page.
   To change the database later, choose the SQLite file and a registered
   driver or DSN, select **Create or validate database**, then **Save
   settings**.
4. Optionally use the Waughtal Shell installer described in
   [Database installation](database-installation.md) for scripted deployment.
5. After first-run setup, unlock maintenance with an operator name and the
   password initialized in the setup dialog.

## Configuration values

Interactive choices are stored in `%LOCALAPPDATA%\WERM\settings.xml` for the
current Windows user. Environment variables take precedence over the user
file and keys in `Werm.config` beside the program; the screen identifies active overrides.

| Environment variable | Configuration key | Meaning |
| --- | --- | --- |
| `WERM_DATABASE_PATH` | `DatabasePath` | Full path to the initialized SQLite file; defaults to `%ProgramData%\WERM\werm.db` |
| `WERM_ODBC_DRIVER` | `OdbcDriverName` | Registered SQLite ODBC driver name for a driver connection |
| `WERM_ODBC_DSN` | `OdbcDsn` | Configured SQLite ODBC DSN; when set, it takes precedence over the driver name |
| `WERM_WORD_TEMPLATE` | `WordTemplatePath` | Optional default label-template path |

The WPM package configures its exact versioned driver as the default, and
settings saved by an earlier package move to it. When no driver or DSN is
configured, WERM uses an installed SQLite3 ODBC driver, preferring the newest
one a WERM package registered. A user may select another registered driver or
DSN and save that per-user choice. WERM shows a configuration error when no
driver can be found.

The settings file contains only paths and ODBC registration names. It does not
contain a maintenance password or verifier. Database creation safely applies
the packaged version-1 migration to a missing or empty file, validates a
current WERM database, and refuses to replace an unrecognized or newer file.

Printing itself does not require the maintenance password. Product, customer,
and customer-price changes do. Maintenance authorization expires after ten
minutes and can be ended immediately with the **Lock** button.

On the **Print label** page, use **Search...** beside the product PLU to find
active products by part of their PLU or description, then select a result to
fill the PLU. Choose a customer ID, Word label template, printer, and copy
count before printing.

See the [Word template contract](word-template-contract.md) for the exact
content-control tags and output rules.

SQLite ODBC and SQLite provenance and license details are in the
[third-party notices](third-party-notices.md).
