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
    If LCase$(Left$(Trim$(Command$), 6)) = "/check" Then
        WriteSelfCheck Replace(Trim$(Mid$(Trim$(Command$), 7)), """", "")
        End
    End If
    Me.Caption = WERM_SHORT_NAME & " " & WERM_VERSION & " - Label Printing"
    tabMain.Tabs.Clear
    tabMain.Tabs.Add , "print", "Print label"
    tabMain.Tabs.Add , "database", "Database configuration"
    tabMain.Tabs.Add , "maintenance", "Maintenance"
    ' A TabStrip is not a container: the pages are frames kept above it.
    fraPrint.ZOrder 0
    fraDatabase.ZOrder 0
    fraMaintenance.ZOrder 0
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
        If NeedsFirstRunSetup(mServices.SettingsFilePath, mServices.DatabasePath) Then SetUpDatabase
    End If
End Sub

' First-time setup: create (or adopt) the database, save the settings, and
' go on to the maintenance password. Cancel leaves it for the Database
' configuration tab.
Private Sub SetUpDatabase()
    Dim answer As VbMsgBoxResult, path As String, settings As CSettings, services As New CServices
    Dim name As Variant
    For Each name In mServices.EnvironmentOverrides
        If name = "WERM_DATABASE_PATH" Then
            ' The variable decides the database: create it there or not at all.
            answer = MsgBox("WERM keeps products, customers and prices in a database, and needs one to start." & vbCrLf & vbCrLf & _
                "WERM_DATABASE_PATH names this database, which does not exist yet:" & vbCrLf & mServices.DatabasePath & vbCrLf & vbCrLf & _
                "Create it?", vbOKCancel + vbQuestion, "Set up WERM")
            If answer <> vbOK Then
                SetStatus "The database is not set up yet: create it on the Database configuration tab."
                Exit Sub
            End If
            path = mServices.DatabasePath
            GoTo create
        End If
    Next
    answer = MsgBox("WERM keeps products, customers and prices in a database, and needs one to start." & vbCrLf & vbCrLf & _
        "Create a new database here?" & vbCrLf & mServices.DatabasePath & vbCrLf & vbCrLf & _
        "Yes: create it there." & vbCrLf & _
        "No: choose another file, new or an existing WERM database." & vbCrLf & _
        "Cancel: set it up later on the Database configuration tab.", _
        vbYesNoCancel + vbQuestion, "Set up WERM")
    Select Case answer
        Case vbYes
            path = mServices.DatabasePath
        Case vbNo
            path = ShowFileDialog(mServices.DatabasePath, "SQLite databases|*.db;*.sqlite;*.sqlite3|All files|*.*", False, True)
        Case Else
            SetStatus "The database is not set up yet: create or choose one on the Database configuration tab."
            Exit Sub
    End Select
    If Len(path) = 0 Then
        SetStatus "The database is not set up yet: create or choose one on the Database configuration tab."
        Exit Sub
    End If
create:
    On Error GoTo failed
    ' Create with the settings in effect; save only the user's own choices
    ' (not values that WERM_* variables supply).
    Set settings = mServices.Settings.Clone()
    settings.DatabasePath = path
    services.CreateFrom settings
    services.DemandConfigured
    services.InstallOrValidateDatabase
    Set settings = LoadSettingsFile(mServices.SettingsFilePath, DefaultSettings())
    settings.DatabasePath = path
    SaveSettingsFile mServices.SettingsFilePath, settings
    ApplySavedSettings
    If mServices.Authorizer.IsCredentialConfigured Then
        SetStatus "Ready. Database: " & mServices.DatabasePath
    Else
        Set tabMain.SelectedItem = tabMain.Tabs("maintenance")
        ShowPage 3
        txtMaintenancePassword.SetFocus
        SetStatus "Database ready. Last step: choose the maintenance password (15 characters or more), type it in " & _
            "Password and First-time confirmation, and click Initialize password."
    End If
    Exit Sub
failed:
    ReportError
    lblStatus.Caption = lblStatus.Caption & " Choose another place on the Database configuration tab."
End Sub

Private Sub tabMain_Click()
    If Not tabMain.SelectedItem Is Nothing Then ShowPage tabMain.SelectedItem.Index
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
    If Len(selected) > 0 Then txtTemplatePath.Text = selected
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
    txtMaintenancePassword.Text = ""
    txtConfirmPassword.Text = ""
    On Error GoTo failed
    mServices.DemandConfigured
    If StrComp(password, confirmation, vbBinaryCompare) <> 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "The password confirmation does not match."
    End If
    If mServices.Authorizer.IsCredentialConfigured Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The maintenance password is already initialized."
    End If
    mServices.Authorizer.InitializePassword password
    SetStatus "Maintenance password initialized. Unlock maintenance to make changes."
    Exit Sub
failed:
    ReportError
End Sub

Private Sub cmdUnlock_Click()
    Dim operatorName As String, password As String, session As CSession
    operatorName = Trim$(txtOperator.Text)
    password = txtMaintenancePassword.Text
    txtMaintenancePassword.Text = ""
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
