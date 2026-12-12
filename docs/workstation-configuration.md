# Workstation Configuration

WERM 0.1.0 requires 64-bit Windows, 64-bit Microsoft Word desktop, and an
installed Windows label-printer driver. WERM is a native x64 program built
with WFC; it needs no other runtime. The WPM package installs its pinned
SQLite ODBC 0.99991 runtime (x64). Mixed-bitness components cannot
communicate, so Word and the ODBC driver must be 64-bit.

Install WERM with the commands in the [README](../README.md#install). On its first
start it offers to create its database (in `%ProgramData%\WERM` by default, or
a file you choose), saves that choice for the user, and asks for the
maintenance password.

Before starting WERM:

1. Install Microsoft Word desktop and confirm it can open the reviewed label
   template and print a test page to the label printer.
2. Install the WERM WPM package as an administrator. It registers the matching
   versioned SQLite ODBC driver. An approved DSN may be configured instead.
3. Start WERM. On the first start it offers to create the database: **Yes**
   creates it at the default place, **No** lets you choose another file (a new
   one, or an existing WERM database, which is validated), and **Cancel**
   leaves it for later. The choice is saved for the Windows user. To change it
   later, use **Database configuration**: choose the SQLite file and a
   registered driver or DSN, **Create or validate database**, then **Save
   settings**.
4. Optionally use the Waughtal Shell installer described in
   [Database installation](database-installation.md) for scripted deployment.
5. After creating the database, WERM opens the Maintenance tab: initialize the
   maintenance password once, then unlock maintenance with an operator name
   and that password.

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

See the [Word template contract](word-template-contract.md) for the exact
content-control tags and output rules.

SQLite ODBC and SQLite provenance and license details are in the
[third-party notices](third-party-notices.md).
