Attribute VB_Name = "modSettings"
' Per-user settings (Werm.Core.Configuration.WermSettingsStore and the
' settings part of Werm.App.ApplicationServices): defaults from Werm.config
' beside the program, then %LOCALAPPDATA%\WERM\settings.xml, then the WERM_*
' environment variables. The XML file is the one the C# application writes.
Option Explicit

Public Function SettingNames() As Variant
    SettingNames = Array("DatabasePath", "OdbcDriverName", "OdbcDsn", "WordTemplatePath")
End Function

Public Function SettingsFilePath() As String
    SettingsFilePath = Environ$("LOCALAPPDATA") & "\WERM\settings.xml"
End Function

Private Function NewXmlDocument() As Object
    Dim document As Object
    Set document = CreateObject("MSXML2.DOMDocument.6.0")
    document.async = False
    document.validateOnParse = False
    document.resolveExternals = False
    document.setProperty "ProhibitDTD", True
    Set NewXmlDocument = document
End Function

' The appSettings of Werm.config beside the program (the App.config of the C#
' application), and %ProgramData%\WERM\werm.db when no database is named.
Public Function DefaultSettings() As CSettings
    Dim settings As New CSettings, document As Object, node As Object, configPath As String, name As Variant
    configPath = ProgramFolder() & "\Werm.config"
    If FileExists(configPath) Then
        Set document = NewXmlDocument()
        If document.Load(configPath) Then
            For Each name In SettingNames()
                Set node = document.selectSingleNode("/configuration/appSettings/add[@key='" & name & "']")
                If Not node Is Nothing Then settings.Item(CStr(name)) = Trim$(TextOrEmpty(node.getAttribute("value")))
            Next
        End If
    End If
    If Len(Trim$(settings.DatabasePath)) = 0 Then
        settings.DatabasePath = Environ$("ProgramData") & "\WERM\werm.db"
    End If
    If Len(Trim$(settings.OdbcDriverName)) = 0 And Len(Trim$(settings.OdbcDsn)) = 0 Then
        On Error Resume Next
        settings.OdbcDriverName = PickSqliteDriver(InstalledOdbcDrivers())
        On Error GoTo 0
    End If
    Set DefaultSettings = settings
End Function

' The SQLite ODBC driver to use when none is configured: a driver a WERM
' package registered (the newest version), else another SQLite3 ODBC driver;
' "" when none is installed.
Public Function PickSqliteDriver(ByVal installed As Collection) As String
    Dim name As Variant, best As String, bestVersion As Double, version As Double
    For Each name In installed
        If name Like "WERM #*.#*.#* SQLite3 ODBC Driver *" Then
            version = VersionNumber(Split(CStr(name), " ")(1))
            If Len(best) = 0 Or Not best Like "WERM *" Or version > bestVersion Then
                best = CStr(name)
                bestVersion = version
            End If
        ElseIf Len(best) = 0 And InStr(1, CStr(name), "SQLite3 ODBC Driver", vbTextCompare) > 0 Then
            best = CStr(name)
        End If
    Next
    PickSqliteDriver = best
End Function

Private Function VersionNumber(ByVal text As String) As Double
    Dim parts() As String
    parts = Split(Split(text, "-")(0), ".")
    If UBound(parts) = 2 Then VersionNumber = CDbl(parts(0)) * 1000000# + CDbl(parts(1)) * 1000# + CDbl(parts(2))
End Function

' Whether WERM is being started for the first time: nothing is saved for this
' user, and the database the settings name does not exist yet.
Public Function NeedsFirstRunSetup(ByVal settingsFile As String, ByVal databasePath As String) As Boolean
    NeedsFirstRunSetup = Not FileExists(settingsFile) And Not FileExists(FullPath(databasePath))
End Function

' The settings file over the fallback; an unreadable or foreign file is an error.
Public Function LoadSettingsFile(ByVal path As String, ByVal fallback As CSettings) As CSettings
    Dim settings As CSettings, document As Object, root As Object, element As Object, name As Variant
    If fallback Is Nothing Then Set settings = New CSettings Else Set settings = fallback.Clone()
    If Not FileExists(path) Then
        Set LoadSettingsFile = settings
        Exit Function
    End If
    Set document = NewXmlDocument()
    If Not document.Load(path) Then
        RaiseWerm WERM_ERR_DATA, "The WERM settings file could not be read: " & document.parseError.reason
    End If
    Set root = document.documentElement
    If root Is Nothing Then RaiseWerm WERM_ERR_DATA, "The WERM settings file has an unsupported format."
    If root.nodeName <> "WermSettings" Or TextOrEmpty(root.getAttribute("version")) <> "1" Then
        RaiseWerm WERM_ERR_DATA, "The WERM settings file has an unsupported format."
    End If
    For Each name In SettingNames()
        Set element = root.selectSingleNode(CStr(name))
        If Not element Is Nothing Then settings.Item(CStr(name)) = Trim$(element.Text)
    Next
    Set LoadSettingsFile = settings
End Function

' Writes the settings file through a temporary file that replaces it.
Public Sub SaveSettingsFile(ByVal path As String, ByVal settings As CSettings)
    Dim document As Object, root As Object, element As Object, name As Variant, temporaryPath As String
    If settings Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'settings')"
    CreateDirectories ParentDirectory(path)
    Set document = NewXmlDocument()
    document.appendChild document.createProcessingInstruction("xml", "version=""1.0"" encoding=""utf-8""")
    Set root = document.createElement("WermSettings")
    root.setAttribute "version", "1"
    document.appendChild root
    For Each name In SettingNames()
        Set element = document.createElement(CStr(name))
        element.Text = Trim$(settings.Item(CStr(name)))
        root.appendChild element
    Next
    temporaryPath = path & ".tmp"
    On Error GoTo failed
    document.Save temporaryPath
    If FileExists(path) Then Kill path
    Name temporaryPath As path
    Exit Sub
failed:
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    On Error Resume Next
    If FileExists(temporaryPath) Then Kill temporaryPath
    On Error GoTo 0
    Err.Raise number, source, description
End Sub

' Defaults, the per-user file, then WERM_DATABASE_PATH, WERM_ODBC_DRIVER,
' WERM_ODBC_DSN and WERM_WORD_TEMPLATE; `overrides` gets the variables used.
Public Function LoadEffectiveSettings(ByVal overrides As Collection) As CSettings
    Dim settings As CSettings, defaults As CSettings
    Set defaults = DefaultSettings()
    Set settings = LoadSettingsFile(SettingsFilePath(), defaults)
    settings.OdbcDriverName = CurrentPackageDriver(settings.OdbcDriverName, defaults.OdbcDriverName)
    ApplyOverride settings, "DatabasePath", "WERM_DATABASE_PATH", overrides
    ApplyOverride settings, "OdbcDriverName", "WERM_ODBC_DRIVER", overrides
    ApplyOverride settings, "OdbcDsn", "WERM_ODBC_DSN", overrides
    ApplyOverride settings, "WordTemplatePath", "WERM_WORD_TEMPLATE", overrides
    Set LoadEffectiveSettings = settings
End Function

' The driver to use for a saved driver name. Each WERM package registers its
' driver under a name with its version, and names it in Werm.config. Settings
' saved by another version name a driver that went with that package, so they
' move to this package's driver; any other driver stays as chosen.
Public Function CurrentPackageDriver(ByVal savedName As String, ByVal packageName As String) As String
    Const PACKAGE_DRIVER As String = "WERM #*.#*.#* SQLite3 ODBC Driver *"
    CurrentPackageDriver = savedName
    If savedName Like PACKAGE_DRIVER And packageName Like PACKAGE_DRIVER Then CurrentPackageDriver = packageName
End Function

' Werm.exe /check <file>: writes what the program finds beside itself (its
' folder, Werm.config, the migration, the default driver) to the file, one
' "name=value" per line, and whether all of it is there ("ok=1"). The package
' install test runs it on the installed program.
Public Sub WriteSelfCheck(ByVal path As String)
    Dim f As Integer, folder As String, migration As String, defaults As CSettings, ok As Boolean
    folder = ProgramFolder()
    migration = MigrationPath()
    Set defaults = DefaultSettings()
    ok = FileExists(folder & "\Werm.exe") And FileExists(folder & "\Werm.config") And FileExists(migration)
    f = FreeFile
    Open path For Output As #f
    Print #f, "programFolder=" & folder
    Print #f, "config=" & BooleanText(FileExists(folder & "\Werm.config"))
    Print #f, "migration=" & migration
    Print #f, "migrationFound=" & BooleanText(FileExists(migration))
    Print #f, "defaultDriver=" & defaults.OdbcDriverName
    Print #f, "defaultDatabase=" & defaults.DatabasePath
    Print #f, "version=" & WERM_VERSION
    Print #f, "ok=" & BooleanText(ok)
    Close #f
End Sub

Private Sub ApplyOverride(ByVal settings As CSettings, ByVal propertyName As String, ByVal variable As String, _
                          ByVal overrides As Collection)
    Dim value As String
    value = Trim$(Environ$(variable))
    If Len(value) = 0 Then Exit Sub
    settings.Item(propertyName) = value
    overrides.Add variable
End Sub

' Normalizes the settings and requires a database and a driver or DSN.
Public Sub ValidateSettings(ByVal settings As CSettings)
    If settings Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'settings')"
    If Len(Trim$(settings.DatabasePath)) = 0 Then
        RaiseWerm WERM_ERR_CONFIGURATION, "Select a SQLite database file."
    End If
    settings.DatabasePath = FullPath(Trim$(settings.DatabasePath))
    settings.OdbcDriverName = Trim$(settings.OdbcDriverName)
    settings.OdbcDsn = Trim$(settings.OdbcDsn)
    settings.WordTemplatePath = Trim$(settings.WordTemplatePath)
    If Len(settings.OdbcDsn) = 0 And Len(settings.OdbcDriverName) = 0 Then
        RaiseWerm WERM_ERR_CONFIGURATION, "Select a registered ODBC driver or data-source name (DSN)."
    End If
End Sub

Public Sub SaveUserSettings(ByVal settings As CSettings)
    ValidateSettings settings
    SaveSettingsFile SettingsFilePath(), settings
End Sub

' The database the settings name: by DSN when one is given, else by driver.
Public Function DatabaseFor(ByVal settings As CSettings) As CDatabase
    Dim database As New CDatabase
    If Len(Trim$(settings.OdbcDsn)) > 0 Then
        database.InitForDsn settings.DatabasePath, settings.OdbcDsn
    Else
        database.InitForDriver settings.DatabasePath, settings.OdbcDriverName
    End If
    Set DatabaseFor = database
End Function

' The migration beside the program, as the C# package lays it out, or in the
' source tree (src\ and tests\ sit beside the database\ folder).
Public Function MigrationPath() As String
    Dim base As String, candidate As Variant
    base = ProgramFolder() & "\"
    For Each candidate In Array("", "..\", "..\..\")
        MigrationPath = base & candidate & "database\migrations\0001-initial-schema.sql"
        If FileExists(MigrationPath) Then Exit Function
    Next
    MigrationPath = base & "database\migrations\0001-initial-schema.sql"
End Function
