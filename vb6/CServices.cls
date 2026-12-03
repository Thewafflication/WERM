VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CServices"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' The services the main form uses, built from one set of settings
' (Werm.App.ApplicationServices). When the settings are incomplete the
' services are Nothing and ConfigurationError says why.
Option Explicit

Public Authorizer As CAuthorizer
Public MaintenanceService As CMaintenanceService
Public LabelWorkflow As CLabelWorkflow
Public Settings As CSettings
Public SettingsFilePath As String
Public EnvironmentOverrides As Collection
Public ConfigurationError As String

Private mDatabase As CDatabase

Public Property Get IsConfigured() As Boolean
    IsConfigured = (Len(ConfigurationError) = 0)
End Property

Public Property Get DatabasePath() As String
    DatabasePath = Settings.DatabasePath
End Property

Public Property Get DefaultTemplatePath() As String
    DefaultTemplatePath = Settings.WordTemplatePath
End Property

' The effective per-user settings (ApplicationServices.Create()).
Public Sub CreateFromUserSettings()
    Dim overrides As New Collection, loaded As CSettings
    SettingsFilePath = modSettings.SettingsFilePath()
    On Error GoTo failed
    Set loaded = LoadEffectiveSettings(overrides)
    On Error GoTo 0
    CreateFrom loaded, overrides
    Exit Sub
failed:
    Set Settings = DefaultSettings()
    Set EnvironmentOverrides = New Collection
    ConfigurationError = "The per-user settings could not be loaded: " & Err.Description
End Sub

' Services for the given settings (ApplicationServices.Create(settings)).
Public Sub CreateFrom(ByVal source As CSettings, Optional ByVal overrides As Collection)
    Dim store As CDataStore, credentials As CCredentialStore, factory As CWordDocumentFactory
    If Len(SettingsFilePath) = 0 Then SettingsFilePath = modSettings.SettingsFilePath()
    If overrides Is Nothing Then Set EnvironmentOverrides = New Collection Else Set EnvironmentOverrides = overrides
    If source Is Nothing Then Set Settings = New CSettings Else Set Settings = source.Clone()
    On Error GoTo failed
    ValidateSettings Settings
    Set mDatabase = DatabaseFor(Settings)
    Set store = New CDataStore
    store.Init mDatabase
    Set credentials = New CCredentialStore
    credentials.Init mDatabase
    Set Authorizer = New CAuthorizer
    Authorizer.Init credentials
    Set MaintenanceService = New CMaintenanceService
    MaintenanceService.Init store, Authorizer
    Set factory = New CWordDocumentFactory
    Set LabelWorkflow = New CLabelWorkflow
    LabelWorkflow.Init store, factory
    ConfigurationError = ""
    Exit Sub
failed:
    ConfigurationError = Err.Description
    Set Authorizer = Nothing
    Set MaintenanceService = Nothing
    Set LabelWorkflow = Nothing
    Set mDatabase = Nothing
End Sub

Public Sub DemandConfigured()
    If Not IsConfigured Then RaiseWerm WERM_ERR_INVALID_OPERATION, ConfigurationError
End Sub

Public Sub VerifyDatabase()
    Dim installer As New CInstaller
    DemandConfigured
    installer.Init mDatabase
    installer.VerifyExisting Settings.DatabasePath
End Sub

' True when the database file was created.
Public Function InstallOrValidateDatabase() As Boolean
    Dim installer As New CInstaller
    DemandConfigured
    installer.Init mDatabase
    InstallOrValidateDatabase = installer.InstallOrValidate(Settings.DatabasePath, MigrationPath())
End Function
