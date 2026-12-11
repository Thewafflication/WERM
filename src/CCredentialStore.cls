VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CCredentialStore"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' The single maintenance-password verifier row
' (Werm.Data.OdbcMaintenanceCredentialStore).
Option Explicit

Private mDatabase As CDatabase

Public Sub Init(ByVal database As CDatabase)
    If database Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'connectionFactory')"
    Set mDatabase = database
End Sub

' The stored verifier, or Nothing when none is configured.
Public Function GetCredential() As CCredential
    Dim connection As Object, rows As Object, credential As CCredential
    Dim salt() As Byte, hash() As Byte
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    Set rows = mDatabase.ExecuteReader(connection, _
        "SELECT Algorithm, IterationCount, SaltBase64, HashBase64 FROM MaintenanceCredential WHERE CredentialId = ?", 1)
    If Not rows.EOF Then
        salt = Base64Decode(CStr(rows.Fields(2).Value))
        hash = Base64Decode(CStr(rows.Fields(3).Value))
        Set credential = New CCredential
        credential.Init CStr(rows.Fields(0).Value), CLng(rows.Fields(1).Value), salt, hash
    End If
    rows.Close
    mDatabase.CloseConnection connection
    Set GetCredential = credential
    Exit Function
failed:
    Rethrow connection
End Function

Public Sub CreateCredential(ByVal credential As CCredential)
    Dim connection As Object, now As String
    If credential Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'credential')"
    now = FormatUtc(UtcNow())
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    If mDatabase.ExecuteNonQuery(connection, _
        "INSERT INTO MaintenanceCredential (CredentialId, Algorithm, IterationCount, SaltBase64, HashBase64, CreatedUtc, ModifiedUtc) " & _
        "VALUES (?, ?, ?, ?, ?, ?, ?)", 1, credential.Algorithm, credential.IterationCount, _
        Base64Encode(credential.GetSalt()), Base64Encode(credential.GetHash()), now, now) <> 1 Then
        RaiseWerm WERM_ERR_DATA, "The maintenance credential was not created."
    End If
    mDatabase.CloseConnection connection
    Exit Sub
failed:
    Rethrow connection
End Sub

Public Sub ReplaceCredential(ByVal credential As CCredential)
    Dim connection As Object
    If credential Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'credential')"
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    If mDatabase.ExecuteNonQuery(connection, _
        "UPDATE MaintenanceCredential SET Algorithm = ?, IterationCount = ?, SaltBase64 = ?, HashBase64 = ?, ModifiedUtc = ? " & _
        "WHERE CredentialId = ?", credential.Algorithm, credential.IterationCount, Base64Encode(credential.GetSalt()), _
        Base64Encode(credential.GetHash()), FormatUtc(UtcNow()), 1) <> 1 Then
        RaiseWerm WERM_ERR_DATA, "The maintenance credential does not exist."
    End If
    mDatabase.CloseConnection connection
    Exit Sub
failed:
    Rethrow connection
End Sub

Private Sub Rethrow(ByVal connection As Object)
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    On Error Resume Next
    mDatabase.CloseConnection connection
    On Error GoTo 0
    Err.Raise number, source, description
End Sub
