"""Writes src/frmMain.frm: the control layout below plus the event code in
src/formgen/frmMain.code.bas. Run it after changing either:

    python src/formgen/genform.py
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
out = []


def emit(s, depth):
    out.append("   " * depth + s)


def ctl(kind, name, depth, left, top, width, height, **props):
    emit(f"Begin {kind} {name}", depth)
    for k in ["BackColor", "Caption", "Text", "PasswordChar", "Style", "MultiLine", "ScrollBars",
              "Value", "Enabled", "Visible", "BorderStyle", "WordWrap"]:
        if k in props:
            v = props[k]
            if isinstance(v, str) and k in ("Caption", "Text", "PasswordChar"):
                v = '"' + v.replace('"', '""') + '"'
            emit(f"   {k:<16}=   {v}", depth)
    emit(f"   {'Height':<16}=   {height}", depth)
    emit(f"   {'Left':<16}=   {left}", depth)
    emit(f"   {'Top':<16}=   {top}", depth)
    emit(f"   {'Width':<16}=   {width}", depth)
    for child in props.get("children", []):
        child(depth + 1)
    emit("End", depth)


H = 315   # text box height
LH = 255  # label height
BH = 375  # button height


def label(name, caption, left, top, width=1800, height=LH):
    return lambda d: ctl("VB.Label", name, d, left, top + 45, width, height, Caption=caption)


def text(name, left, top, width, value="", height=H, **kw):
    return lambda d: ctl("VB.TextBox", name, d, left, top, width, height, Text=value, **kw)


def button(name, caption, left, top, width=1500, **kw):
    return lambda d: ctl("VB.CommandButton", name, d, left, top - 30, width, BH, Caption=caption, **kw)


def check(name, caption, left, top, width=2600, value=0):
    return lambda d: ctl("VB.CheckBox", name, d, left, top, width, H, Caption=caption, Value=value)


def option(name, caption, left, top, width=2600, value=0):
    return lambda d: ctl("VB.OptionButton", name, d, left, top, width, H, Caption=caption, Value=value)


def combo(name, left, top, width):
    return lambda d: ctl("VB.ComboBox", name, d, left, top, width, H, Text="", Style=0)


def frame(name, caption, left, top, width, height, children, border=1, visible=None):
    props = dict(BackColor="&H8000000F&", Caption=caption, children=children)
    if border == 0:
        props["BorderStyle"] = 0
        props["Visible"] = 0  # a page: Form_Load shows the first one
    if visible is not None:
        props["Visible"] = visible
    return lambda d: ctl("VB.Frame", name, d, left, top, width, height, **props)


def row(i):
    return 240 + i * 480


L1, F1 = 120, 2400
PAGE_W, PAGE_H = 15300, 10140

print_page = frame("fraPrint", "", 240, 600, PAGE_W, PAGE_H, [
    label("lblPrintPlu", "Product PLU", L1, row(0)), text("txtPrintPlu", F1, row(0), 3000),
    button("cmdSearchPlu", "Search...", F1 + 3120, row(0), 1500),
    label("lblPrintCustomerId", "Customer ID", L1, row(1)), text("txtPrintCustomerId", F1, row(1), 3000),
    label("lblPrintPriceType", "Price type", L1, row(2)), text("txtPrintPriceType", F1, row(2), 3000, "MARKED"),
    label("lblTemplatePath", "Word template", L1, row(3)), text("txtTemplatePath", F1, row(3), 9000),
    button("cmdBrowseTemplate", "Browse...", F1 + 9120, row(3)),
    label("lblPrinter", "Printer", L1, row(4)), combo("cboPrinter", F1, row(4), 6000),
    label("lblCopies", "Copies", L1, row(5)), text("txtCopies", F1, row(5), 1200, "1"),
    button("cmdPrintLabel", "Print label", F1, row(6) + 120, 2000),
], border=0)

db_page = frame("fraDatabase", "", 240, 600, PAGE_W, PAGE_H, [
    label("lblDatabaseIntro", "Choose the SQLite file and the matching-bitness ODBC connection. "
          "Settings are saved for this Windows user; no database credentials are stored.", L1, row(0), 14800),
    label("lblDatabasePath", "SQLite database file", L1, row(1), 2200), text("txtDatabasePath", F1 + 600, row(1), 9000),
    button("cmdBrowseDatabase", "Browse...", F1 + 9720, row(1)),
    option("optDriverMode", "Registered ODBC driver", L1, row(2), 2800, -1), combo("cboOdbcDriver", F1 + 600, row(2), 6000),
    option("optDsnMode", "ODBC data source (DSN)", L1, row(3), 2800), combo("cboOdbcDsn", F1 + 600, row(3), 6000),
    button("cmdRefreshOdbc", "Refresh ODBC list", F1 + 6720, row(3), 2000),
    label("lblConfigTemplate", "Default Word template", L1, row(4), 2200), text("txtConfigTemplatePath", F1 + 600, row(4), 9000),
    button("cmdBrowseConfigTemplate", "Browse...", F1 + 9720, row(4)),
    button("cmdTestDatabase", "Test existing database", L1, row(5) + 120, 2600),
    button("cmdCreateDatabase", "Create or validate database", L1 + 2760, row(5) + 120, 3000),
    button("cmdSaveSettings", "Save settings", L1 + 5920, row(5) + 120, 2000),
    label("lblCreateNote", "A missing or empty file receives the controlled WERM schema. An existing WERM file is "
          "validated. Unrecognized, newer, or partially-created databases are rejected and are never replaced.",
          L1, row(6) + 120, 14800, 480),
    label("lblCreateNote2", "A new database needs a maintenance password before business-data changes.",
          L1, row(7) + 120, 14800),
    label("lblSettingsLocation", "", L1, row(8), 14800),
    label("lblEnvironmentOverrides", "", L1, row(9), 14800),
], border=0)

product = frame("fraProduct", "Product", 120, 1080, 7300, 8940, [
    label("lblProductPlu", "PLU", 120, 300, 1620), text("txtProductPlu", 1800, 300, 3000),
    button("cmdLoadProduct", "Load", 4920, 300, 1200),
    label("lblProductDescription", "Description", 120, 780, 1620), text("txtProductDescription", 1800, 780, 5300),
    label("lblIngredients", "Ingredients statement", 120, 1260, 1620),
    text("txtIngredients", 1800, 1260, 5300, height=900, MultiLine=-1, ScrollBars=2),
    check("chkSafeHandling", "Safe handling required", 1800, 2280, 2600),
    check("chkProductActive", "Active", 4500, 2280, 1500, 1),
    label("lblProductChangeReason", "Change reason", 120, 2760, 1620),
    text("txtProductChangeReason", 1800, 2760, 5300, "GUI product maintenance"),
    button("cmdSaveProduct", "Save product", 1800, 3300, 1800, Enabled=0),
    button("cmdLoadAuditHistory", "Load audit history", 3720, 3300, 2200),
    lambda d: ctl("VB.ListBox", "lstAuditHistory", d, 120, 3780, 7000, 4980),
])
customer = frame("fraCustomer", "Customer", 7560, 1080, 7700, 1800, [
    label("lblCustomerId", "Customer ID (0 = new)", 120, 300, 2000), text("txtCustomerId", 2200, 300, 1700, "0"),
    button("cmdLoadCustomer", "Load", 4000, 300, 1200),
    label("lblCustomerCode", "Customer code", 120, 780), text("txtCustomerCode", 2200, 780, 1700),
    label("lblCustomerName", "Customer name", 4000, 780, 1400), text("txtCustomerName", 5400, 780, 2200),
    check("chkCustomerActive", "Active", 2200, 1260, 1500, 1),
    button("cmdSaveCustomer", "Save customer", 4000, 1290, 1800, Enabled=0),
])
price = frame("fraPrice", "Customer product price", 7560, 3000, 7700, 3300, [
    label("lblPriceCustomerId", "Customer ID", 120, 300), text("txtPriceCustomerId", 2200, 300, 1700),
    label("lblPriceProductPlu", "Product PLU", 4000, 300, 1400), text("txtPriceProductPlu", 5400, 300, 2200),
    label("lblPriceType", "Price type", 120, 780), text("txtPriceType", 2200, 780, 1700, "MARKED"),
    button("cmdLoadPrice", "Load", 4000, 780, 1200),
    label("lblPriceAmount", "Amount", 120, 1260), text("txtPriceAmount", 2200, 1260, 1700),
    label("lblCurrencyCode", "Currency", 4000, 1260, 1400), text("txtCurrencyCode", 5400, 1260, 900, "USD"),
    label("lblPriceBasis", "Price basis", 120, 1740), text("txtPriceBasis", 2200, 1740, 5400),
    check("chkPriceActive", "Active", 2200, 2220, 1500, 1),
    label("lblPriceChangeReason", "Change reason", 120, 2700),
    text("txtPriceChangeReason", 2200, 2700, 3200, "GUI price maintenance"),
    button("cmdSavePrice", "Save price", 5520, 2730, 1800, Enabled=0),
])
maintenance_page = frame("fraMaintenance", "", 240, 600, PAGE_W, PAGE_H, [
    label("lblOperator", "Operator", 120, 120, 900), text("txtOperator", 1080, 120, 2400),
    label("lblMaintenancePassword", "Password", 3600, 120, 1000),
    text("txtMaintenancePassword", 4620, 120, 3000, PasswordChar="*"),
    button("cmdUnlock", "Unlock", 7740, 120, 1200), button("cmdLock", "Lock", 9060, 120, 1200),
    check("chkMaintenanceShowPassword", "Show password", 10440, 120, 2400),
    label("lblConfirm", "First-time confirmation", 120, 600, 2200),
    text("txtConfirmPassword", 2400, 600, 3000, PasswordChar="*"),
    button("cmdInitializePassword", "Initialize password", 5520, 600, 2200),
    label("lblMaintenanceNote", "Business-data changes require an unlocked maintenance session.", 7860, 600, 7300),
    product, customer, price,
], border=0)

children = [
    lambda d: ctl("VB.Frame", "fraNavigation", d, 240, 120, PAGE_W, 480, Caption="", BorderStyle=0,
                  children=[
                      option("optPagePrint", "Print label", 120, 45, 1695, -1),
                      option("optPageDatabase", "Database configuration", 1900, 45, 2400),
                      option("optPageMaintenance", "Maintenance", 4390, 45, 1800),
                  ]),
    print_page, db_page, maintenance_page,
    lambda d: ctl("VB.Label", "lblStatus", d, 120, 11040, 15540, 315, Caption="", BorderStyle=1),
    lambda d: ctl("MSComDlg.CommonDialog", "dlgFile", d, 14880, 11400, 735, 735),
]

out.append("VERSION 5.00")
out.append('Object = "{F9043C88-F6F2-101A-A3C9-08002B2F49FB}#1.2#0"; "comdlg32.ocx"')
out.append("Begin VB.Form frmMain")
for k, v in [("Caption", '"WERM - Label Printing"'), ("ClientHeight", 11520), ("ClientLeft", 60),
             ("ClientTop", 405), ("ClientWidth", 15780), ("StartUpPosition", "2  'CenterScreen")]:
    out.append(f"   {k:<16}=   {v}")
for child in children:
    child(1)
out.append("End")
out.append('Attribute VB_Name = "frmMain"')
out.append("Attribute VB_GlobalNameSpace = False")
out.append("Attribute VB_Creatable = False")
out.append("Attribute VB_PredeclaredId = True")
out.append("Attribute VB_Exposed = False")
with open(os.path.join(HERE, "frmMain.code.bas"), encoding="utf-8") as source:
    code = source.read()
with open(os.path.join(HERE, "..", "frmMain.frm"), "w", newline="\r\n", encoding="cp1252") as target:
    target.write("\n".join(out) + "\n" + code)

setup_form = r'''VERSION 5.00
Object = "{F9043C88-F6F2-101A-A3C9-08002B2F49FB}#1.2#0"; "comdlg32.ocx"
Begin VB.Form frmSetup
   BorderStyle     =   3  'Fixed Dialog
   Caption         =   "First-run setup"
   ClientHeight    =   6600
   ClientLeft      =   60
   ClientTop       =   405
   ClientWidth     =   10200
   ShowInTaskbar   =   0  'False
   StartUpPosition =   2  'CenterScreen
   Begin VB.Label lblSetupIntro
      Caption         =   "Create or choose the SQLite database and set a maintenance password to finish setup."
      Height          =   480
      Left            =   240
      Top             =   240
      Width           =   9500
   End
   Begin VB.Label lblSetupDatabasePath
      Caption         =   "Database file"
      Height          =   255
      Left            =   240
      Top             =   1065
      Width           =   1900
   End
   Begin VB.TextBox txtSetupDatabasePath
      Height          =   315
      Left            =   2280
      Top             =   1020
      Width           =   6000
   End
   Begin VB.CommandButton cmdSetupBrowse
      Caption         =   "Browse..."
      Height          =   375
      Left            =   8460
      Top             =   990
      Width           =   1500
   End
   Begin VB.Label lblSetupPassword
      Caption         =   "Maintenance password"
      Height          =   255
      Left            =   240
      Top             =   1785
      Width           =   2000
   End
   Begin VB.TextBox txtSetupPassword
      Height          =   315
      Left            =   2280
      PasswordChar    =   "*"
      Top             =   1740
      Width           =   4300
   End
   Begin VB.Label lblSetupConfirmPassword
      Caption         =   "Confirm password"
      Height          =   255
      Left            =   240
      Top             =   2265
      Width           =   2000
   End
   Begin VB.TextBox txtSetupConfirmPassword
      Height          =   315
      Left            =   2280
      PasswordChar    =   "*"
      Top             =   2220
      Width           =   4300
   End
   Begin VB.CheckBox chkSetupShowPassword
      Caption         =   "Show password"
      Height          =   315
      Left            =   6840
      Top             =   2220
      Value           =   0
      Width           =   2400
   End
   Begin VB.Label lblSetupPasswordNote
      Caption         =   "Use 15 to 256 characters. For a database that already has a maintenance password, leave both password fields blank."
      Height          =   480
      Left            =   240
      Top             =   2745
      Width           =   9500
   End
   Begin VB.Label lblSetupMessage
      Caption         =   ""
      Height          =   600
      Left            =   240
      Top             =   3585
      Width           =   9500
   End
   Begin VB.CommandButton cmdSetupFinish
      Caption         =   "Create database and finish"
      Default         =   -1  'True
      Height          =   375
      Left            =   5100
      Top             =   4890
      Width           =   3000
   End
   Begin VB.CommandButton cmdSetupCancel
      Cancel          =   -1  'True
      Caption         =   "Set up later"
      Height          =   375
      Left            =   8220
      Top             =   4890
      Width           =   1800
   End
   Begin MSComDlg.CommonDialog dlgFile
      Height          =   735
      Left            =   9360
      Top             =   5700
      Width           =   735
   End
End
Attribute VB_Name = "frmSetup"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False
'''
with open(os.path.join(HERE, "frmSetup.code.bas"), encoding="utf-8") as source:
    setup_code = source.read()
with open(os.path.join(HERE, "..", "frmSetup.frm"), "w", newline="\r\n", encoding="cp1252") as target:
    target.write(setup_form + setup_code)

product_search_form = r'''VERSION 5.00
Begin VB.Form frmProductSearch
   BorderStyle     =   3  'Fixed Dialog
   Caption         =   "Find product by PLU"
   ClientHeight    =   7290
   ClientLeft      =   120
   ClientTop       =   465
   ClientWidth     =   9600
   LinkTopic       =   "Form1"
   MaxButton       =   0
   MinButton       =   0
   ShowInTaskbar   =   0  'False
   StartUpPosition =   2  'CenterScreen
   Begin VB.Label lblSearchMessage
      Caption         =   "Search by part of a PLU or product description."
      Height          =   375
      Left            =   240
      TabIndex        =   5
      Top             =   6255
      Width           =   9000
   End
   Begin VB.CommandButton cmdCancel
      Cancel          =   -1  'True
      Caption         =   "Cancel"
      Height          =   495
      Left            =   7920
      TabIndex        =   4
      Top             =   6660
      Width           =   1455
   End
   Begin VB.CommandButton cmdSelect
      Caption         =   "Select product"
      Height          =   495
      Left            =   6240
      TabIndex        =   3
      Top             =   6660
      Width           =   1575
   End
   Begin VB.ListBox lstProducts
      Height          =   4530
      Left            =   240
      TabIndex        =   2
      Top             =   1560
      Width           =   9000
   End
   Begin VB.CommandButton cmdSearch
      Default         =   -1  'True
      Caption         =   "Search"
      Height          =   375
      Left            =   7800
      TabIndex        =   1
      Top             =   855
      Width           =   1455
   End
   Begin VB.TextBox txtProductSearch
      Height          =   375
      Left            =   1920
      TabIndex        =   0
      Top             =   855
      Width           =   5655
   End
   Begin VB.Label lblProductSearch
      Caption         =   "PLU or description:"
      Height          =   375
      Left            =   240
      TabIndex        =   6
      Top             =   855
      Width           =   1575
   End
End
Attribute VB_Name = "frmProductSearch"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False
'''
with open(os.path.join(HERE, "frmProductSearch.code.bas"), encoding="utf-8") as source:
    product_search_code = source.read()
with open(os.path.join(HERE, "..", "frmProductSearch.frm"), "w", newline="\r\n", encoding="cp1252") as target:
    target.write(product_search_form + product_search_code)
