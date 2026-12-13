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

' ----- Start-up and tabs ------------------------------------------------------

Private Sub Form_Load()
    Me.Icon = LoadPicture(App.Path & "\Werm.ico")
    If LCase$(Left$(Trim$(Command$), 6)) = "/check" Then
        WriteSelfCheck Replace(Trim$(Mid$(Trim$(Command$), 7)), """", "")
        End
    End If
    Me.Caption = WERM_SHORT_NAME & " " & WERM_VERSION & " - Label Printing"
    tabMain.Tabs.Clear
    tabMain.Tabs.Add , "print", "Print label"
    tabMain.Tabs.Add , "database", "Database configuration"
    tabMain.Tabs.Add , "maintenance", "Maintenance"
    Set tabMain.SelectedItem = tabMain.Tabs("print")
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
        Set tabMain.SelectedItem = tabMain.Tabs("print")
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

Private Sub tabMain_Click()
    If Not tabMain.SelectedItem Is Nothing Then
        ShowPage tabMain.SelectedItem.Index
    End If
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
