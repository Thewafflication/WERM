VERSION 5.00
Object = "{F9043C88-F6F2-101A-A3C9-08002B2F49FB}#1.2#0"; "comdlg32.ocx"
Begin VB.Form frmMain
   Caption         =   "WERM - Label Printing"
   ClientHeight    =   11520
   ClientLeft      =   60
   ClientTop       =   405
   ClientWidth     =   15780
   StartUpPosition =   2  'CenterScreen
   Begin VB.Frame fraNavigation
      Caption         =   ""
      BorderStyle     =   0
      Height          =   480
      Left            =   240
      Top             =   120
      Width           =   15300
      Begin VB.OptionButton optPagePrint
         Caption         =   "Print label"
         Value           =   -1
         Height          =   315
         Left            =   120
         Top             =   45
         Width           =   1695
      End
      Begin VB.OptionButton optPageDatabase
         Caption         =   "Database configuration"
         Value           =   0
         Height          =   315
         Left            =   1900
         Top             =   45
         Width           =   2400
      End
      Begin VB.OptionButton optPageMaintenance
         Caption         =   "Maintenance"
         Value           =   0
         Height          =   315
         Left            =   4390
         Top             =   45
         Width           =   1800
      End
   End
   Begin VB.Frame fraPrint
      BackColor       =   &H8000000F&
      Caption         =   ""
      Visible         =   0
      BorderStyle     =   0
      Height          =   10140
      Left            =   240
      Top             =   600
      Width           =   15300
      Begin VB.Label lblPrintPlu
         Caption         =   "Product PLU"
         Height          =   255
         Left            =   120
         Top             =   285
         Width           =   1800
      End
      Begin VB.TextBox txtPrintPlu
         Text            =   ""
         Height          =   315
         Left            =   2400
         Top             =   240
         Width           =   3000
      End
      Begin VB.CommandButton cmdSearchPlu
         Caption         =   "Search..."
         Height          =   375
         Left            =   5520
         Top             =   210
         Width           =   1500
      End
      Begin VB.Label lblPrintCustomerId
         Caption         =   "Customer ID"
         Height          =   255
         Left            =   120
         Top             =   765
         Width           =   1800
      End
      Begin VB.TextBox txtPrintCustomerId
         Text            =   ""
         Height          =   315
         Left            =   2400
         Top             =   720
         Width           =   3000
      End
      Begin VB.Label lblPrintPriceType
         Caption         =   "Price type"
         Height          =   255
         Left            =   120
         Top             =   1245
         Width           =   1800
      End
      Begin VB.TextBox txtPrintPriceType
         Text            =   "MARKED"
         Height          =   315
         Left            =   2400
         Top             =   1200
         Width           =   3000
      End
      Begin VB.Label lblTemplatePath
         Caption         =   "Word template"
         Height          =   255
         Left            =   120
         Top             =   1725
         Width           =   1800
      End
      Begin VB.TextBox txtTemplatePath
         Text            =   ""
         Height          =   315
         Left            =   2400
         Top             =   1680
         Width           =   9000
      End
      Begin VB.CommandButton cmdBrowseTemplate
         Caption         =   "Browse..."
         Height          =   375
         Left            =   11520
         Top             =   1650
         Width           =   1500
      End
      Begin VB.Label lblPrinter
         Caption         =   "Printer"
         Height          =   255
         Left            =   120
         Top             =   2205
         Width           =   1800
      End
      Begin VB.ComboBox cboPrinter
         Text            =   ""
         Style           =   0
         Height          =   315
         Left            =   2400
         Top             =   2160
         Width           =   6000
      End
      Begin VB.Label lblCopies
         Caption         =   "Copies"
         Height          =   255
         Left            =   120
         Top             =   2685
         Width           =   1800
      End
      Begin VB.TextBox txtCopies
         Text            =   "1"
         Height          =   315
         Left            =   2400
         Top             =   2640
         Width           =   1200
      End
      Begin VB.CommandButton cmdPrintLabel
         Caption         =   "Print label"
         Height          =   375
         Left            =   2400
         Top             =   3210
         Width           =   2000
      End
   End
   Begin VB.Frame fraDatabase
      BackColor       =   &H8000000F&
      Caption         =   ""
      Visible         =   0
      BorderStyle     =   0
      Height          =   10140
      Left            =   240
      Top             =   600
      Width           =   15300
      Begin VB.Label lblDatabaseIntro
         Caption         =   "Choose the SQLite file and the matching-bitness ODBC connection. Settings are saved for this Windows user; no database credentials are stored."
         Height          =   255
         Left            =   120
         Top             =   285
         Width           =   14800
      End
      Begin VB.Label lblDatabasePath
         Caption         =   "SQLite database file"
         Height          =   255
         Left            =   120
         Top             =   765
         Width           =   2200
      End
      Begin VB.TextBox txtDatabasePath
         Text            =   ""
         Height          =   315
         Left            =   3000
         Top             =   720
         Width           =   9000
      End
      Begin VB.CommandButton cmdBrowseDatabase
         Caption         =   "Browse..."
         Height          =   375
         Left            =   12120
         Top             =   690
         Width           =   1500
      End
      Begin VB.OptionButton optDriverMode
         Caption         =   "Registered ODBC driver"
         Value           =   -1
         Height          =   315
         Left            =   120
         Top             =   1200
         Width           =   2800
      End
      Begin VB.ComboBox cboOdbcDriver
         Text            =   ""
         Style           =   0
         Height          =   315
         Left            =   3000
         Top             =   1200
         Width           =   6000
      End
      Begin VB.OptionButton optDsnMode
         Caption         =   "ODBC data source (DSN)"
         Value           =   0
         Height          =   315
         Left            =   120
         Top             =   1680
         Width           =   2800
      End
      Begin VB.ComboBox cboOdbcDsn
         Text            =   ""
         Style           =   0
         Height          =   315
         Left            =   3000
         Top             =   1680
         Width           =   6000
      End
      Begin VB.CommandButton cmdRefreshOdbc
         Caption         =   "Refresh ODBC list"
         Height          =   375
         Left            =   9120
         Top             =   1650
         Width           =   2000
      End
      Begin VB.Label lblConfigTemplate
         Caption         =   "Default Word template"
         Height          =   255
         Left            =   120
         Top             =   2205
         Width           =   2200
      End
      Begin VB.TextBox txtConfigTemplatePath
         Text            =   ""
         Height          =   315
         Left            =   3000
         Top             =   2160
         Width           =   9000
      End
      Begin VB.CommandButton cmdBrowseConfigTemplate
         Caption         =   "Browse..."
         Height          =   375
         Left            =   12120
         Top             =   2130
         Width           =   1500
      End
      Begin VB.CommandButton cmdTestDatabase
         Caption         =   "Test existing database"
         Height          =   375
         Left            =   120
         Top             =   2730
         Width           =   2600
      End
      Begin VB.CommandButton cmdCreateDatabase
         Caption         =   "Create or validate database"
         Height          =   375
         Left            =   2880
         Top             =   2730
         Width           =   3000
      End
      Begin VB.CommandButton cmdSaveSettings
         Caption         =   "Save settings"
         Height          =   375
         Left            =   6040
         Top             =   2730
         Width           =   2000
      End
      Begin VB.Label lblCreateNote
         Caption         =   "A missing or empty file receives the controlled WERM schema. An existing WERM file is validated. Unrecognized, newer, or partially-created databases are rejected and are never replaced."
         Height          =   480
         Left            =   120
         Top             =   3285
         Width           =   14800
      End
      Begin VB.Label lblCreateNote2
         Caption         =   "A new database needs a maintenance password before business-data changes."
         Height          =   255
         Left            =   120
         Top             =   3765
         Width           =   14800
      End
      Begin VB.Label lblSettingsLocation
         Caption         =   ""
         Height          =   255
         Left            =   120
         Top             =   4125
         Width           =   14800
      End
      Begin VB.Label lblEnvironmentOverrides
         Caption         =   ""
         Height          =   255
         Left            =   120
         Top             =   4605
         Width           =   14800
      End
   End
   Begin VB.Frame fraMaintenance
      BackColor       =   &H8000000F&
      Caption         =   ""
      Visible         =   0
      BorderStyle     =   0
      Height          =   10140
      Left            =   240
      Top             =   600
      Width           =   15300
      Begin VB.Label lblOperator
         Caption         =   "Operator"
         Height          =   255
         Left            =   120
         Top             =   165
         Width           =   900
      End
      Begin VB.TextBox txtOperator
         Text            =   ""
         Height          =   315
         Left            =   1080
         Top             =   120
         Width           =   2400
      End
      Begin VB.Label lblMaintenancePassword
         Caption         =   "Password"
         Height          =   255
         Left            =   3600
         Top             =   165
         Width           =   1000
      End
      Begin VB.TextBox txtMaintenancePassword
         Text            =   ""
         PasswordChar    =   "*"
         Height          =   315
         Left            =   4620
         Top             =   120
         Width           =   3000
      End
      Begin VB.CommandButton cmdUnlock
         Caption         =   "Unlock"
         Height          =   375
         Left            =   7740
         Top             =   90
         Width           =   1200
      End
      Begin VB.CommandButton cmdLock
         Caption         =   "Lock"
         Height          =   375
         Left            =   9060
         Top             =   90
         Width           =   1200
      End
      Begin VB.CheckBox chkMaintenanceShowPassword
         Caption         =   "Show password"
         Value           =   0
         Height          =   315
         Left            =   10440
         Top             =   120
         Width           =   2400
      End
      Begin VB.Label lblConfirm
         Caption         =   "First-time confirmation"
         Height          =   255
         Left            =   120
         Top             =   645
         Width           =   2200
      End
      Begin VB.TextBox txtConfirmPassword
         Text            =   ""
         PasswordChar    =   "*"
         Height          =   315
         Left            =   2400
         Top             =   600
         Width           =   3000
      End
      Begin VB.CommandButton cmdInitializePassword
         Caption         =   "Initialize password"
         Height          =   375
         Left            =   5520
         Top             =   570
         Width           =   2200
      End
      Begin VB.Label lblMaintenanceNote
         Caption         =   "Business-data changes require an unlocked maintenance session."
         Height          =   255
         Left            =   7860
         Top             =   645
         Width           =   7300
      End
      Begin VB.Frame fraProduct
         BackColor       =   &H8000000F&
         Caption         =   "Product"
         Height          =   8940
         Left            =   120
         Top             =   1080
         Width           =   7300
         Begin VB.Label lblProductPlu
            Caption         =   "PLU"
            Height          =   255
            Left            =   120
            Top             =   345
            Width           =   1620
         End
         Begin VB.TextBox txtProductPlu
            Text            =   ""
            Height          =   315
            Left            =   1800
            Top             =   300
            Width           =   3000
         End
         Begin VB.CommandButton cmdLoadProduct
            Caption         =   "Load"
            Height          =   375
            Left            =   4920
            Top             =   270
            Width           =   1200
         End
         Begin VB.Label lblProductDescription
            Caption         =   "Description"
            Height          =   255
            Left            =   120
            Top             =   825
            Width           =   1620
         End
         Begin VB.TextBox txtProductDescription
            Text            =   ""
            Height          =   315
            Left            =   1800
            Top             =   780
            Width           =   5300
         End
         Begin VB.Label lblIngredients
            Caption         =   "Ingredients statement"
            Height          =   255
            Left            =   120
            Top             =   1305
            Width           =   1620
         End
         Begin VB.TextBox txtIngredients
            Text            =   ""
            MultiLine       =   -1
            ScrollBars      =   2
            Height          =   900
            Left            =   1800
            Top             =   1260
            Width           =   5300
         End
         Begin VB.CheckBox chkSafeHandling
            Caption         =   "Safe handling required"
            Value           =   0
            Height          =   315
            Left            =   1800
            Top             =   2280
            Width           =   2600
         End
         Begin VB.CheckBox chkProductActive
            Caption         =   "Active"
            Value           =   1
            Height          =   315
            Left            =   4500
            Top             =   2280
            Width           =   1500
         End
         Begin VB.Label lblProductChangeReason
            Caption         =   "Change reason"
            Height          =   255
            Left            =   120
            Top             =   2805
            Width           =   1620
         End
         Begin VB.TextBox txtProductChangeReason
            Text            =   "GUI product maintenance"
            Height          =   315
            Left            =   1800
            Top             =   2760
            Width           =   5300
         End
         Begin VB.CommandButton cmdSaveProduct
            Caption         =   "Save product"
            Enabled         =   0
            Height          =   375
            Left            =   1800
            Top             =   3270
            Width           =   1800
         End
         Begin VB.CommandButton cmdLoadAuditHistory
            Caption         =   "Load audit history"
            Height          =   375
            Left            =   3720
            Top             =   3270
            Width           =   2200
         End
         Begin VB.ListBox lstAuditHistory
            Height          =   4980
            Left            =   120
            Top             =   3780
            Width           =   7000
         End
      End
      Begin VB.Frame fraCustomer
         BackColor       =   &H8000000F&
         Caption         =   "Customer"
         Height          =   1800
         Left            =   7560
         Top             =   1080
         Width           =   7700
         Begin VB.Label lblCustomerId
            Caption         =   "Customer ID (0 = new)"
            Height          =   255
            Left            =   120
            Top             =   345
            Width           =   2000
         End
         Begin VB.TextBox txtCustomerId
            Text            =   "0"
            Height          =   315
            Left            =   2200
            Top             =   300
            Width           =   1700
         End
         Begin VB.CommandButton cmdLoadCustomer
            Caption         =   "Load"
            Height          =   375
            Left            =   4000
            Top             =   270
            Width           =   1200
         End
         Begin VB.Label lblCustomerCode
            Caption         =   "Customer code"
            Height          =   255
            Left            =   120
            Top             =   825
            Width           =   1800
         End
         Begin VB.TextBox txtCustomerCode
            Text            =   ""
            Height          =   315
            Left            =   2200
            Top             =   780
            Width           =   1700
         End
         Begin VB.Label lblCustomerName
            Caption         =   "Customer name"
            Height          =   255
            Left            =   4000
            Top             =   825
            Width           =   1400
         End
         Begin VB.TextBox txtCustomerName
            Text            =   ""
            Height          =   315
            Left            =   5400
            Top             =   780
            Width           =   2200
         End
         Begin VB.CheckBox chkCustomerActive
            Caption         =   "Active"
            Value           =   1
            Height          =   315
            Left            =   2200
            Top             =   1260
            Width           =   1500
         End
         Begin VB.CommandButton cmdSaveCustomer
            Caption         =   "Save customer"
            Enabled         =   0
            Height          =   375
            Left            =   4000
            Top             =   1260
            Width           =   1800
         End
      End
      Begin VB.Frame fraPrice
         BackColor       =   &H8000000F&
         Caption         =   "Customer product price"
         Height          =   3300
         Left            =   7560
         Top             =   3000
         Width           =   7700
         Begin VB.Label lblPriceCustomerId
            Caption         =   "Customer ID"
            Height          =   255
            Left            =   120
            Top             =   345
            Width           =   1800
         End
         Begin VB.TextBox txtPriceCustomerId
            Text            =   ""
            Height          =   315
            Left            =   2200
            Top             =   300
            Width           =   1700
         End
         Begin VB.Label lblPriceProductPlu
            Caption         =   "Product PLU"
            Height          =   255
            Left            =   4000
            Top             =   345
            Width           =   1400
         End
         Begin VB.TextBox txtPriceProductPlu
            Text            =   ""
            Height          =   315
            Left            =   5400
            Top             =   300
            Width           =   2200
         End
         Begin VB.Label lblPriceType
            Caption         =   "Price type"
            Height          =   255
            Left            =   120
            Top             =   825
            Width           =   1800
         End
         Begin VB.TextBox txtPriceType
            Text            =   "MARKED"
            Height          =   315
            Left            =   2200
            Top             =   780
            Width           =   1700
         End
         Begin VB.CommandButton cmdLoadPrice
            Caption         =   "Load"
            Height          =   375
            Left            =   4000
            Top             =   750
            Width           =   1200
         End
         Begin VB.Label lblPriceAmount
            Caption         =   "Amount"
            Height          =   255
            Left            =   120
            Top             =   1305
            Width           =   1800
         End
         Begin VB.TextBox txtPriceAmount
            Text            =   ""
            Height          =   315
            Left            =   2200
            Top             =   1260
            Width           =   1700
         End
         Begin VB.Label lblCurrencyCode
            Caption         =   "Currency"
            Height          =   255
            Left            =   4000
            Top             =   1305
            Width           =   1400
         End
         Begin VB.TextBox txtCurrencyCode
            Text            =   "USD"
            Height          =   315
            Left            =   5400
            Top             =   1260
            Width           =   900
         End
         Begin VB.Label lblPriceBasis
            Caption         =   "Price basis"
            Height          =   255
            Left            =   120
            Top             =   1785
            Width           =   1800
         End
         Begin VB.TextBox txtPriceBasis
            Text            =   ""
            Height          =   315
            Left            =   2200
            Top             =   1740
            Width           =   5400
         End
         Begin VB.CheckBox chkPriceActive
            Caption         =   "Active"
            Value           =   1
            Height          =   315
            Left            =   2200
            Top             =   2220
            Width           =   1500
         End
         Begin VB.Label lblPriceChangeReason
            Caption         =   "Change reason"
            Height          =   255
            Left            =   120
            Top             =   2745
            Width           =   1800
         End
         Begin VB.TextBox txtPriceChangeReason
            Text            =   "GUI price maintenance"
            Height          =   315
            Left            =   2200
            Top             =   2700
            Width           =   3200
         End
         Begin VB.CommandButton cmdSavePrice
            Caption         =   "Save price"
            Enabled         =   0
            Height          =   375
            Left            =   5520
            Top             =   2700
            Width           =   1800
         End
      End
   End
   Begin VB.Label lblStatus
      Caption         =   ""
      BorderStyle     =   1
      Height          =   315
      Left            =   120
      Top             =   11040
      Width           =   15540
   End
   Begin MSComDlg.CommonDialog dlgFile
      Height          =   735
      Left            =   14880
      Top             =   11400
      Width           =   735
   End
End
Attribute VB_Name = "frmMain"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False
' The WERM main window (Werm.App.MainWindow): print a label, configure the
' database connection, and maintain products, customers and prices through
' a password-gated maintenance session.
Option Explicit

Private Const cdlOFNFileMustExist As Long = &H1000
Private Const cdlOFNPathMustExist As Long = &H800
Private Const cdlOFNHideReadOnly As Long = &H4
Private Const cdlCancel As Long = 32755
Private Const cdlOFNOverwritePrompt As Long = &H2

Private mServices As CServices
Private mSession As CSession
Private mFirstRunOffered As Boolean

' ----- Start-up and tabs -------------------------------------------------------

Private Sub Form_Load()
    Me.Icon = LoadPicture(App.Path & "\Werm.ico")
    If LCase$(Left$(Trim$(Command$), 6)) = "/check" Then
        WriteSelfCheck Replace(Trim$(Mid$(Trim$(Command$), 7)), """", "")
        End
    End If
    Me.Caption = WERM_SHORT_NAME & " " & WERM_VERSION & " - Label Printing"
    fraPrint.ZOrder 0
    fraDatabase.ZOrder 0
    fraMaintenance.ZOrder 0
    optPagePrint.Value = True
    ShowPage 1

    Set mServices = New CServices
    mServices.CreateFromUserSettings
    txtTemplatePath.Text = mServices.DefaultTemplatePath
    LoadConfigurationForm
    If mServices.IsConfigured Then
        SetStatus "Ready. Database: " & mServices.DatabasePath
    Else
        SetStatus "Configuration required: " & mServices.ConfigurationError
    End If
    LoadInstalledPrinters
    RefreshOdbcCatalog
End Sub

' The first start offers to set up the database once the window is shown.
Private Sub Form_Activate()
    If mFirstRunOffered Or mServices Is Nothing Then Exit Sub
    mFirstRunOffered = True
    If mServices.IsConfigured Then
        If NeedsFirstRunSetup(mServices.SettingsFilePath, mServices.DatabasePath) Then
            ShowFirstRunSetup
        ElseIf FileExists(FullPath(mServices.DatabasePath)) Then
            If NeedsFirstRunPassword() Then ShowFirstRunSetup
        End If
    End If
End Sub

' Resume setup when an earlier first start created the database but did not
' initialize its maintenance credential.
Private Function NeedsFirstRunPassword() As Boolean
    On Error GoTo failed
    mServices.VerifyDatabase
    NeedsFirstRunPassword = Not mServices.Authorizer.IsCredentialConfigured
    Exit Function
failed:
    SetStatus "Database validation failed: " & Err.Description
End Function

Private Sub ShowFirstRunSetup()
    Dim completed As Boolean, deferred As Boolean, passwordInitialized As Boolean
    frmSetup.Prepare mServices
    frmSetup.Show vbModal, Me
    completed = frmSetup.Completed
    deferred = frmSetup.Deferred
    passwordInitialized = frmSetup.PasswordInitialized
    Unload frmSetup
    If completed Then
        On Error GoTo failed
        ApplySavedSettings
        optPagePrint.Value = True
        ShowPage 1
        If passwordInitialized Then
            SetStatus "Maintenance password initialized. Ready. Database: " & mServices.DatabasePath
        Else
            SetStatus "Ready. Database: " & mServices.DatabasePath
        End If
        Exit Sub
    End If
    If deferred Then
        SetStatus "First-run setup was deferred. Configure the database on the Database configuration page."
    End If
    Exit Sub
failed:
    SetStatus "First-run setup completed, but settings could not be applied: " & Err.Description
End Sub

Private Sub chkMaintenanceShowPassword_Click()
    If chkMaintenanceShowPassword.Value = vbChecked Then
        txtMaintenancePassword.PasswordChar = ""
        txtConfirmPassword.PasswordChar = ""
    Else
        txtMaintenancePassword.PasswordChar = "*"
        txtConfirmPassword.PasswordChar = "*"
    End If
End Sub

Private Sub HideMaintenancePasswords()
    chkMaintenanceShowPassword.Value = vbUnchecked
    txtMaintenancePassword.PasswordChar = "*"
    txtConfirmPassword.PasswordChar = "*"
End Sub

Private Sub optPagePrint_Click()
    ShowPage 1
End Sub

Private Sub optPageDatabase_Click()
    ShowPage 2
End Sub

Private Sub optPageMaintenance_Click()
    ShowPage 3
End Sub

Private Sub ShowPage(ByVal index As Long)
    fraPrint.Visible = (index = 1)
    fraDatabase.Visible = (index = 2)
    fraMaintenance.Visible = (index = 3)
End Sub

' ----- Database configuration ----------------------------------------------------

Private Sub LoadConfigurationForm()
    Dim settings As CSettings, names As String, name As Variant
    Set settings = mServices.Settings
    txtDatabasePath.Text = settings.DatabasePath
    cboOdbcDriver.Text = settings.OdbcDriverName
    cboOdbcDsn.Text = settings.OdbcDsn
    txtConfigTemplatePath.Text = settings.WordTemplatePath
    If Len(Trim$(settings.OdbcDsn)) > 0 Then
        optDsnMode.Value = True
    Else
        optDriverMode.Value = True
    End If
    lblSettingsLocation.Caption = "Per-user settings file: " & mServices.SettingsFilePath
    If mServices.EnvironmentOverrides.Count = 0 Then
        lblEnvironmentOverrides.Caption = "No WERM environment-variable overrides are active."
    Else
        For Each name In mServices.EnvironmentOverrides
            If Len(names) > 0 Then names = names & ", "
            names = names & name
        Next
        lblEnvironmentOverrides.Caption = "Environment overrides are active and take precedence: " & names
    End If
    UpdateConnectionMode
End Sub

Private Function ReadConfigurationForm() As CSettings
    Dim settings As New CSettings
    settings.DatabasePath = txtDatabasePath.Text
    If optDriverMode.Value Then settings.OdbcDriverName = cboOdbcDriver.Text
    If optDsnMode.Value Then settings.OdbcDsn = cboOdbcDsn.Text
    settings.WordTemplatePath = txtConfigTemplatePath.Text
    Set ReadConfigurationForm = settings
End Function

Private Function CreateServicesFromForm() As CServices
    Dim services As New CServices
    services.CreateFrom ReadConfigurationForm()
    If Not services.IsConfigured Then RaiseWerm WERM_ERR_INVALID_OPERATION, services.ConfigurationError
    Set CreateServicesFromForm = services
End Function

Private Sub cmdBrowseDatabase_Click()
    Dim selected As String
    selected = ShowFileDialog(txtDatabasePath.Text, "SQLite databases|*.db;*.sqlite;*.sqlite3|All files|*.*", False, False)
    If Len(selected) > 0 Then txtDatabasePath.Text = selected
End Sub

Private Sub cmdBrowseConfigTemplate_Click()
    Dim selected As String
    selected = SelectWordTemplate(txtConfigTemplatePath.Text)
    If Len(selected) > 0 Then txtConfigTemplatePath.Text = selected
End Sub

Private Sub optDriverMode_Click()
    UpdateConnectionMode
End Sub

Private Sub optDsnMode_Click()
    UpdateConnectionMode
End Sub

Private Sub UpdateConnectionMode()
    cboOdbcDriver.Enabled = optDriverMode.Value
    cboOdbcDsn.Enabled = optDsnMode.Value
End Sub

Private Sub cmdRefreshOdbc_Click()
    RefreshOdbcCatalog
End Sub

Private Sub RefreshOdbcCatalog()
    Dim selectedDriver As String, selectedDsn As String, name As Variant
    selectedDriver = cboOdbcDriver.Text
    selectedDsn = cboOdbcDsn.Text
    On Error GoTo failed
    cboOdbcDriver.Clear
    For Each name In InstalledOdbcDrivers()
        cboOdbcDriver.AddItem CStr(name)
    Next
    cboOdbcDsn.Clear
    For Each name In OdbcDataSourceNames()
        cboOdbcDsn.AddItem CStr(name)
    Next
    cboOdbcDriver.Text = selectedDriver
    cboOdbcDsn.Text = selectedDsn
    Exit Sub
failed:
    SetStatus "ODBC registrations could not be enumerated: " & Err.Description
End Sub

Private Sub cmdTestDatabase_Click()
    On Error GoTo failed
    CreateServicesFromForm().VerifyDatabase
    SetStatus "Connection succeeded and the WERM schema is valid."
    Exit Sub
failed:
    ReportError
End Sub

Private Sub cmdCreateDatabase_Click()
    On Error GoTo failed
    CreateServicesFromForm().InstallOrValidateDatabase
    SetStatus "Database creation/validation succeeded. Save these settings to use it."
    Exit Sub
failed:
    ReportError
End Sub

Private Sub cmdSaveSettings_Click()
    On Error GoTo failed
    SaveUserSettings ReadConfigurationForm()
    ApplySavedSettings
    mServices.DemandConfigured
    SetStatus "Database settings saved and applied."
    Exit Sub
failed:
    ReportError
End Sub

' Reloads the services from the saved settings; an open session ends.
Private Sub ApplySavedSettings()
    If Not mServices.Authorizer Is Nothing Then mServices.Authorizer.EndSession mSession
    Set mSession = Nothing
    SetMaintenanceWritesEnabled False
    Set mServices = New CServices
    mServices.CreateFromUserSettings
    LoadConfigurationForm
    txtTemplatePath.Text = mServices.DefaultTemplatePath
End Sub

' ----- Printing ----------------------------------------------------------------

Private Sub LoadInstalledPrinters()
    Dim name As Variant, defaultPrinter As String
    On Error GoTo failed
    For Each name In InstalledPrinters()
        cboPrinter.AddItem CStr(name)
    Next
    defaultPrinter = DefaultPrinterName()
    If Len(defaultPrinter) > 0 Then cboPrinter.Text = defaultPrinter
    Exit Sub
failed:
    SetStatus "Windows printers could not be enumerated: " & Err.Description
End Sub

Private Sub cmdBrowseTemplate_Click()
    Dim selected As String
    selected = SelectWordTemplate(txtTemplatePath.Text)
    If Len(selected) > 0 Then
        txtTemplatePath.Text = selected
        SetStatus "Word template selected."
    End If
End Sub

Private Sub cmdSearchPlu_Click()
    Dim selectedPlu As String
    On Error GoTo failed
    frmProductSearch.Prepare mServices, txtPrintPlu.Text
    frmProductSearch.Show vbModal, Me
    selectedPlu = frmProductSearch.SelectedPlu
    Unload frmProductSearch
    If Len(selectedPlu) > 0 Then
        txtPrintPlu.Text = selectedPlu
        SetStatus "Selected product " & selectedPlu & "."
    End If
    Exit Sub
failed:
    SetStatus "Product search failed: " & Err.Description
End Sub

Private Function SelectWordTemplate(ByVal currentPath As String) As String
    SelectWordTemplate = ShowFileDialog(currentPath, _
        "Word templates and documents|*.dotx;*.dotm;*.docx;*.docm|All files|*.*", True, False)
End Function

' The chosen file, or "" when the dialog was cancelled. A Save dialog
' (asSave) lets the user name a new file as well as pick an existing one.
Private Function ShowFileDialog(ByVal currentPath As String, ByVal filter As String, ByVal mustExist As Boolean, _
                                ByVal asSave As Boolean) As String
    Dim directory As String
    On Error GoTo cancelled
    dlgFile.CancelError = True
    dlgFile.Filter = filter
    dlgFile.FileName = FileNameOf(currentPath)
    directory = ParentDirectory(currentPath)
    If Len(directory) > 0 Then
        If DirectoryExists(directory) Then dlgFile.InitDir = directory
    End If
    dlgFile.Flags = cdlOFNHideReadOnly Or cdlOFNPathMustExist Or IIf(mustExist, cdlOFNFileMustExist, 0)
    If asSave Then
        dlgFile.DialogTitle = "Choose the WERM database"
        dlgFile.ShowSave
    Else
        dlgFile.DialogTitle = ""
        dlgFile.ShowOpen
    End If
    ShowFileDialog = dlgFile.FileName
    Exit Function
cancelled:
    If Err.Number <> cdlCancel Then SetStatus "Error: " & Err.Description
    ShowFileDialog = ""
End Function

Private Sub cmdPrintLabel_Click()
    On Error GoTo failed
    mServices.DemandConfigured
    If Len(Trim$(txtPrintPlu.Text)) = 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "Search for and select a product PLU before printing."
    End If
    If Len(Trim$(txtPrintCustomerId.Text)) = 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "Enter a customer ID before printing."
    End If
    If Len(Trim$(txtTemplatePath.Text)) = 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "Choose a Word label template before printing."
    End If
    mServices.LabelWorkflow.PrintLabel txtPrintPlu.Text, ParsePositiveWhole(txtPrintCustomerId.Text, "Customer ID"), _
        txtPrintPriceType.Text, txtTemplatePath.Text, cboPrinter.Text, ParsePositiveInt(txtCopies.Text, "Copies")
    SetStatus "Label submitted to Word and the selected printer."
    Exit Sub
failed:
    ReportError
End Sub

' ----- Maintenance session -------------------------------------------------------

Private Sub cmdInitializePassword_Click()
    Dim password As String, confirmation As String
    password = txtMaintenancePassword.Text
    confirmation = txtConfirmPassword.Text
    On Error GoTo failed
    mServices.DemandConfigured
    If StrComp(password, confirmation, vbBinaryCompare) <> 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "The password confirmation does not match."
    End If
    If mServices.Authorizer.IsCredentialConfigured Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The maintenance password is already initialized."
    End If
    mServices.Authorizer.InitializePassword password
    txtMaintenancePassword.Text = ""
    txtConfirmPassword.Text = ""
    HideMaintenancePasswords
    SetStatus "Maintenance password initialized. Unlock maintenance to make changes."
    Exit Sub
failed:
    password = ""
    confirmation = ""
    ReportError
End Sub

Private Sub cmdUnlock_Click()
    Dim operatorName As String, password As String, session As CSession
    operatorName = Trim$(txtOperator.Text)
    password = txtMaintenancePassword.Text
    txtMaintenancePassword.Text = ""
    HideMaintenancePasswords
    On Error GoTo failed
    mServices.DemandConfigured
    Set session = mServices.Authorizer.TryAuthenticate(password, operatorName)
    If session Is Nothing Then
        RaiseWerm WERM_ERR_AUTHORIZATION, "Authentication failed or maintenance is temporarily locked."
    End If
    Set mSession = session
    SetMaintenanceWritesEnabled True
    SetStatus "Maintenance unlocked for " & operatorName & "."
    Exit Sub
failed:
    ReportError
End Sub

Private Sub cmdLock_Click()
    If Not mServices.Authorizer Is Nothing Then mServices.Authorizer.EndSession mSession
    Set mSession = Nothing
    SetMaintenanceWritesEnabled False
    txtMaintenancePassword.Text = ""
    txtConfirmPassword.Text = ""
    HideMaintenancePasswords
    SetStatus "Maintenance locked."
End Sub

' ----- Products ----------------------------------------------------------------

Private Sub cmdLoadProduct_Click()
    Dim product As CProduct
    On Error GoTo failed
    mServices.DemandConfigured
    Set product = mServices.MaintenanceService.GetProduct(txtProductPlu.Text)
    If product Is Nothing Then RaiseWerm WERM_ERR_INVALID_OPERATION, "Product was not found."
    txtProductDescription.Text = product.Description
    txtIngredients.Text = TextOrEmpty(product.IngredientsStatement)
    chkSafeHandling.Value = IIf(product.SafeHandlingRequired, vbChecked, vbUnchecked)
    chkProductActive.Value = IIf(product.IsActive, vbChecked, vbUnchecked)
    SetStatus "Product loaded."
    Exit Sub
failed:
    ReportError
End Sub

Private Sub cmdSaveProduct_Click()
    Dim product As New CProduct
    On Error GoTo failed
    mServices.DemandConfigured
    product.Init txtProductPlu.Text, txtProductDescription.Text, txtIngredients.Text, _
        chkSafeHandling.Value = vbChecked, chkProductActive.Value = vbChecked
    mServices.MaintenanceService.SaveProduct mSession, product, txtProductChangeReason.Text
    SetStatus "Product save completed; changed values are recorded in append-only audit history."
    Exit Sub
failed:
    ReportError
End Sub

Private Sub cmdLoadAuditHistory_Click()
    Dim auditEvent As CAuditEvent, change As CAuditChange, parent As String
    On Error GoTo failed
    mServices.DemandConfigured
    lstAuditHistory.Clear
    For Each auditEvent In mServices.MaintenanceService.GetProductAuditHistory(txtProductPlu.Text)
        If IsNull(auditEvent.ParentAuditEventId) Then parent = "root" Else parent = CStr(auditEvent.ParentAuditEventId)
        lstAuditHistory.AddItem "Revision " & auditEvent.RevisionNumber & " | Event " & auditEvent.AuditEventId & _
            " | Parent " & parent & " | " & FormatUniversalSortable(auditEvent.ChangedAtUtc) & " | " & _
            auditEvent.ChangeType & " | " & auditEvent.ChangedBy & " | " & TextOrEmpty(auditEvent.ChangeReason)
        For Each change In auditEvent.Changes
            lstAuditHistory.AddItem "  " & change.EntityType & ":" & change.EntityKey & "  " & change.FieldName & _
                "  [" & NullText(change.OldValue) & "] -> [" & NullText(change.NewValue) & "]"
        Next
    Next
    SetStatus "Product audit history loaded."
    Exit Sub
failed:
    ReportError
End Sub

Private Function NullText(ByVal value As Variant) As String
    If IsNull(value) Then NullText = "<null>" Else NullText = CStr(value)
End Function

' ----- Customers ---------------------------------------------------------------

Private Sub cmdLoadCustomer_Click()
    Dim customer As CCustomer
    On Error GoTo failed
    mServices.DemandConfigured
    Set customer = mServices.MaintenanceService.GetCustomer(ParsePositiveWhole(txtCustomerId.Text, "Customer ID"))
    If customer Is Nothing Then RaiseWerm WERM_ERR_INVALID_OPERATION, "Customer was not found."
    txtCustomerCode.Text = customer.CustomerCode
    txtCustomerName.Text = customer.CustomerName
    chkCustomerActive.Value = IIf(customer.IsActive, vbChecked, vbUnchecked)
    SetStatus "Customer loaded."
    Exit Sub
failed:
    ReportError
End Sub

Private Sub cmdSaveCustomer_Click()
    Dim customer As New CCustomer, savedId As Double
    On Error GoTo failed
    mServices.DemandConfigured
    customer.Init ParseNonNegativeWhole(txtCustomerId.Text, "Customer ID"), txtCustomerCode.Text, _
        txtCustomerName.Text, chkCustomerActive.Value = vbChecked
    savedId = mServices.MaintenanceService.SaveCustomer(mSession, customer)
    txtCustomerId.Text = CStr(savedId)
    SetStatus "Customer saved."
    Exit Sub
failed:
    ReportError
End Sub

' ----- Prices ------------------------------------------------------------------

Private Sub cmdLoadPrice_Click()
    Dim price As CCustomerPrice
    On Error GoTo failed
    mServices.DemandConfigured
    Set price = mServices.MaintenanceService.GetCustomerProductPrice( _
        ParsePositiveWhole(txtPriceCustomerId.Text, "Customer ID"), txtPriceProductPlu.Text, txtPriceType.Text)
    If price Is Nothing Then RaiseWerm WERM_ERR_INVALID_OPERATION, "Customer product price was not found."
    txtPriceAmount.Text = FormatMinorUnits(price.AmountMinorUnits)
    txtCurrencyCode.Text = price.CurrencyCode
    txtPriceBasis.Text = TextOrEmpty(price.PriceBasis)
    chkPriceActive.Value = IIf(price.IsActive, vbChecked, vbUnchecked)
    SetStatus "Customer product price loaded."
    Exit Sub
failed:
    ReportError
End Sub

Private Sub cmdSavePrice_Click()
    Dim price As New CCustomerPrice
    On Error GoTo failed
    mServices.DemandConfigured
    price.Init ParsePositiveWhole(txtPriceCustomerId.Text, "Customer ID"), txtPriceProductPlu.Text, txtPriceType.Text, _
        ParseAmountMinorUnits(txtPriceAmount.Text), txtCurrencyCode.Text, txtPriceBasis.Text, chkPriceActive.Value = vbChecked
    mServices.MaintenanceService.SaveCustomerProductPrice mSession, price, txtPriceChangeReason.Text
    SetStatus "Price save completed; changed values are recorded in append-only audit history."
    Exit Sub
failed:
    ReportError
End Sub

' ----- Status --------------------------------------------------------------------

' The Run(...) error handling of the C# window: an authorization failure locks
' maintenance; anything else is reported.
Private Sub ReportError()
    If Err.Number = WERM_ERR_AUTHORIZATION Then
        Set mSession = Nothing
        SetMaintenanceWritesEnabled False
        SetStatus "Maintenance locked: " & Err.Description
    Else
        SetStatus "Error: " & Err.Description
    End If
End Sub

Private Sub SetStatus(ByVal message As String)
    lblStatus.Caption = message
End Sub

Private Sub SetMaintenanceWritesEnabled(ByVal enabled As Boolean)
    cmdSaveProduct.Enabled = enabled
    cmdSaveCustomer.Enabled = enabled
    cmdSavePrice.Enabled = enabled
End Sub
