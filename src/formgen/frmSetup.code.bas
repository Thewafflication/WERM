' The modal first-run database and maintenance-password setup dialog.
Option Explicit

Private Const cdlOFNPathMustExist As Long = &H800
Private Const cdlOFNHideReadOnly As Long = &H4
Private Const cdlCancel As Long = 32755

Private mOriginalServices As CServices
Private mBusy As Boolean
Private mPathLocked As Boolean
Private mActivated As Boolean

Public Completed As Boolean
Public Deferred As Boolean
Public PasswordInitialized As Boolean

Private Sub Form_Load()
    Completed = False
    Deferred = False
    PasswordInitialized = False
    HideSetupPasswords
End Sub

Public Sub Prepare(ByVal originalServices As CServices)
    Dim name As Variant
    Set mOriginalServices = originalServices
    txtSetupDatabasePath.Text = mOriginalServices.DatabasePath
    lblSetupMessage.Caption = ""
    txtSetupDatabasePath.Enabled = True
    cmdSetupBrowse.Enabled = True
    mPathLocked = False
    For Each name In mOriginalServices.EnvironmentOverrides
        If name = "WERM_DATABASE_PATH" Then
            txtSetupDatabasePath.Enabled = False
            cmdSetupBrowse.Enabled = False
            mPathLocked = True
            lblSetupIntro.Caption = "WERM_DATABASE_PATH is set. Confirm this database path and choose a maintenance password to finish setup."
            Exit For
        End If
    Next
End Sub

Private Sub Form_Activate()
    If mActivated Then Exit Sub
    mActivated = True
    txtSetupPassword.SetFocus
End Sub

Private Sub chkSetupShowPassword_Click()
    If chkSetupShowPassword.Value = vbChecked Then
        txtSetupPassword.PasswordChar = ""
        txtSetupConfirmPassword.PasswordChar = ""
    Else
        txtSetupPassword.PasswordChar = "*"
        txtSetupConfirmPassword.PasswordChar = "*"
    End If
End Sub

Private Sub HideSetupPasswords()
    chkSetupShowPassword.Value = vbUnchecked
    txtSetupPassword.PasswordChar = "*"
    txtSetupConfirmPassword.PasswordChar = "*"
End Sub

Private Sub cmdSetupBrowse_Click()
    Dim path As String
    path = ShowFileDialog(txtSetupDatabasePath.Text)
    If Len(path) > 0 Then txtSetupDatabasePath.Text = path
End Sub

Private Function ShowFileDialog(ByVal currentPath As String) As String
    Dim directory As String
    On Error GoTo cancelled
    dlgFile.CancelError = True
    dlgFile.Filter = "SQLite databases|*.db;*.sqlite;*.sqlite3|All files|*.*"
    dlgFile.FileName = FileNameOf(currentPath)
    directory = ParentDirectory(currentPath)
    If Len(directory) > 0 Then
        If DirectoryExists(directory) Then dlgFile.InitDir = directory
    End If
    dlgFile.Flags = cdlOFNHideReadOnly Or cdlOFNPathMustExist
    dlgFile.DialogTitle = "Choose the WERM database"
    dlgFile.ShowSave
    ShowFileDialog = dlgFile.FileName
    Exit Function
cancelled:
    If Err.Number <> cdlCancel Then lblSetupMessage.Caption = "Error: " & Err.Description
    ShowFileDialog = ""
End Function

Private Sub cmdSetupFinish_Click()
    Dim path As String, password As String, confirmation As String
    Dim settings As CSettings, services As New CServices, initializedPassword As Boolean
    If mBusy Then Exit Sub
    path = Trim$(txtSetupDatabasePath.Text)
    password = txtSetupPassword.Text
    confirmation = txtSetupConfirmPassword.Text
    lblSetupMessage.Caption = ""
    On Error GoTo failed
    mBusy = True
    cmdSetupFinish.Enabled = False
    cmdSetupCancel.Enabled = False
    cmdSetupBrowse.Enabled = False
    txtSetupDatabasePath.Enabled = False
    txtSetupPassword.Enabled = False
    txtSetupConfirmPassword.Enabled = False
    chkSetupShowPassword.Enabled = False
    If Len(path) = 0 Then RaiseWerm WERM_ERR_ARGUMENT, "A database file is required."
    If (Len(password) = 0) Xor (Len(confirmation) = 0) Then
        RaiseWerm WERM_ERR_ARGUMENT, "Enter the password in both fields, or leave both blank for an existing database with a password."
    End If
    If Len(password) > 0 Then
        If StrComp(password, confirmation, vbBinaryCompare) <> 0 Then
            RaiseWerm WERM_ERR_ARGUMENT, "The password confirmation does not match."
        End If
        ValidatePassword password
    End If
    lblSetupMessage.Caption = "Validating the database and finishing setup..."
    DoEvents
    Set settings = mOriginalServices.Settings.Clone()
    settings.DatabasePath = path
    services.CreateFrom settings
    services.DemandConfigured
    services.InstallOrValidateDatabase
    If services.Authorizer.IsCredentialConfigured Then
        If Len(password) > 0 Or Len(confirmation) > 0 Then
            RaiseWerm WERM_ERR_INVALID_OPERATION, "This database already has a maintenance password. Leave both password fields blank."
        End If
    Else
        If Len(password) = 0 Then
            RaiseWerm WERM_ERR_ARGUMENT, "Enter a maintenance password and confirm it to finish first-run setup."
        End If
        services.Authorizer.InitializePassword password
        initializedPassword = True
    End If
    password = ""
    confirmation = ""
    Set settings = LoadSettingsFile(mOriginalServices.SettingsFilePath, DefaultSettings())
    settings.DatabasePath = path
    SaveSettingsFile mOriginalServices.SettingsFilePath, settings
    Completed = True
    PasswordInitialized = initializedPassword
    Me.Hide
    Exit Sub
failed:
    mBusy = False
    cmdSetupFinish.Enabled = True
    cmdSetupCancel.Enabled = True
    cmdSetupBrowse.Enabled = Not mPathLocked
    txtSetupDatabasePath.Enabled = Not mPathLocked
    txtSetupPassword.Enabled = True
    txtSetupConfirmPassword.Enabled = True
    chkSetupShowPassword.Enabled = True
    password = ""
    confirmation = ""
    If initializedPassword Then
        txtSetupPassword.Text = ""
        txtSetupConfirmPassword.Text = ""
        HideSetupPasswords
    End If
    lblSetupMessage.Caption = Err.Description
End Sub

Private Sub cmdSetupCancel_Click()
    Deferred = True
    Me.Hide
End Sub

Private Sub Form_QueryUnload(Cancel As Integer, UnloadMode As Integer)
    If Not Completed And UnloadMode = vbFormControlMenu Then
        Deferred = True
        Cancel = True
        Me.Hide
    End If
End Sub
