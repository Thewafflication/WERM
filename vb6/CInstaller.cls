VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CInstaller"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' Creates or validates the WERM schema (Werm.Data.WermDatabaseInstaller and
' Werm.Core.Database.SqlMigrationParser / InitialSchemaContract).
Option Explicit

Private Const SCHEMA_VERSION As Long = 1
Private Const BATCH_DELIMITER As String = "-- WERM-BATCH"

Private mDatabase As CDatabase

Public Sub Init(ByVal database As CDatabase)
    If database Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'connectionFactory')"
    Set mDatabase = database
End Sub

Public Property Get MigrationName() As String
    MigrationName = "0001-initial-schema.sql"
End Property

Public Function ExpectedTableNames() As Variant
    ExpectedTableNames = Array("WermSchemaVersion", "MaintenanceCredential", "Product", "Customer", _
        "CustomerProductPrice", "ProductAuditEvent", "ProductAuditChange")
End Function

Public Function ExpectedTriggerNames() As Variant
    ExpectedTriggerNames = Array("TR_ProductAuditEvent_RejectUpdate", "TR_ProductAuditEvent_RejectDelete", _
        "TR_ProductAuditChange_RejectUpdate", "TR_ProductAuditChange_RejectDelete")
End Function

' The batches of a migration: the text between lines that hold only
' "-- WERM-BATCH", trimmed, empty ones dropped.
Public Function ParseMigration(ByVal sql As String) As Collection
    Dim batches As New Collection, lines() As String, i As Long, current As String, batch As String
    If Len(Trim$(sql)) = 0 Then RaiseWerm WERM_ERR_ARGUMENT, "Migration SQL is required. (Parameter 'sql')"
    lines = Split(Replace(sql, vbCrLf, vbLf), vbLf)
    For i = LBound(lines) To UBound(lines)
        If Trim$(Replace(lines(i), vbTab, " ")) = BATCH_DELIMITER Then
            batch = TrimBatch(current)
            If Len(batch) > 0 Then batches.Add batch
            current = ""
        Else
            current = current & lines(i) & vbLf
        End If
    Next
    batch = TrimBatch(current)
    If Len(batch) > 0 Then batches.Add batch
    If batches.Count = 0 Then RaiseWerm WERM_ERR_DATA, "The migration contains no executable batches."
    Set ParseMigration = batches
End Function

Private Function TrimBatch(ByVal text As String) As String
    Do While Len(text) > 0 And InStr(" " & vbTab & vbCr & vbLf, Left$(text, 1)) > 0
        text = Mid$(text, 2)
    Loop
    Do While Len(text) > 0 And InStr(" " & vbTab & vbCr & vbLf, Right$(text, 1)) > 0
        text = Left$(text, Len(text) - 1)
    Loop
    TrimBatch = text
End Function

' Creates the schema in a new or empty database, or validates an existing one.
' True when the database file was created by this call.
Public Function InstallOrValidate(ByVal databasePath As String, ByVal migrationPath As String) As Boolean
    Dim path As String, existed As Boolean, connection As Object, version As Long
    If Len(Trim$(databasePath)) = 0 Then RaiseWerm WERM_ERR_ARGUMENT, "A database path is required. (Parameter 'databasePath')"
    path = FullPath(databasePath)
    If DirectoryExists(path) Then RaiseWerm WERM_ERR_INVALID_OPERATION, "The database path identifies a directory: " & path
    existed = FileExists(path)
    CreateDirectories ParentDirectory(path)
    On Error GoTo failed
    Set connection = mDatabase.OpenConnection()
    version = GetSchemaVersion(connection)
    If version > SCHEMA_VERSION Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The database schema is newer than this version of WERM supports."
    End If
    If version < SCHEMA_VERSION Then
        ApplyMigration connection, ParseMigration(ReadAllText(migrationPath))
    End If
    VerifySchema connection
    mDatabase.CloseConnection connection
    InstallOrValidate = Not existed
    Exit Function
failed:
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    On Error Resume Next
    mDatabase.CloseConnection connection
    Set connection = Nothing
    If Not existed And FileExists(path) Then Kill path
    On Error GoTo 0
    Err.Raise number, source, description
End Function

Public Sub VerifyExisting(ByVal databasePath As String)
    Dim path As String, connection As Object
    path = FullPath(databasePath)
    If Not FileExists(path) Then
        RaiseWerm WERM_ERR_FILE_NOT_FOUND, "The database file does not exist. Use Create or validate database first."
    End If
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    VerifySchema connection
    mDatabase.CloseConnection connection
    Exit Sub
failed:
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    On Error Resume Next
    mDatabase.CloseConnection connection
    On Error GoTo 0
    Err.Raise number, source, description
End Sub

Private Function GetSchemaVersion(ByVal connection As Object) As Long
    If Not ObjectExists(connection, "table", "WermSchemaVersion") Then
        If CDbl(mDatabase.ExecuteScalar(connection, _
            "SELECT COUNT(*) FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'")) <> 0 Then
            RaiseWerm WERM_ERR_INVALID_OPERATION, "The database is non-empty but is not a recognized WERM database."
        End If
        GetSchemaVersion = 0
        Exit Function
    End If
    GetSchemaVersion = CLng(mDatabase.ExecuteScalar(connection, "SELECT COALESCE(MAX(Version), 0) FROM WermSchemaVersion"))
End Function

Private Sub ApplyMigration(ByVal connection As Object, ByVal batches As Collection)
    Dim batch As Variant
    connection.BeginTrans
    On Error GoTo failed
    For Each batch In batches
        connection.Execute CStr(batch)
    Next
    connection.CommitTrans
    Exit Sub
failed:
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    On Error Resume Next
    connection.RollbackTrans
    On Error GoTo 0
    Err.Raise number, source, description
End Sub

Private Sub VerifySchema(ByVal connection As Object)
    Dim name As Variant
    For Each name In ExpectedTableNames()
        If Not ObjectExists(connection, "table", CStr(name)) Then
            RaiseWerm WERM_ERR_INVALID_OPERATION, "Expected table is missing: " & name
        End If
    Next
    For Each name In ExpectedTriggerNames()
        If Not ObjectExists(connection, "trigger", CStr(name)) Then
            RaiseWerm WERM_ERR_INVALID_OPERATION, "Expected trigger is missing: " & name
        End If
    Next
    If CLng(mDatabase.ExecuteScalar(connection, "PRAGMA foreign_keys")) <> 1 Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "SQLite foreign-key enforcement is not enabled."
    End If
    If GetSchemaVersion(connection) <> SCHEMA_VERSION Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The WERM database schema version is not supported."
    End If
End Sub

Private Function ObjectExists(ByVal connection As Object, ByVal kind As String, ByVal name As String) As Boolean
    ObjectExists = (CDbl(mDatabase.ExecuteScalar(connection, _
        "SELECT COUNT(*) FROM sqlite_master WHERE type = ? AND name = ?", kind, name)) = 1)
End Function
