VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CDatabase"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' The SQLite database through ODBC and ADO: the connection options
' (OdbcConnectionOptions), opening a configured connection
' (OdbcConnectionFactory) and parameterized commands (SqlCommandBuilder).
Option Explicit

Private Const adParamInput As Long = 1
Private Const adBigInt As Long = 20
Private Const adVarWChar As Long = 202
Private Const adCmdText As Long = 1

Private mDatabasePath As String
Private mDriverName As String
Private mDsn As String

' A registered ODBC driver (by name) or a data-source name; one of the two.
Public Sub InitForDriver(ByVal databasePath As String, ByVal driverName As String)
    If Len(Trim$(driverName)) = 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "A registered ODBC driver name is required. (Parameter 'driverName')"
    End If
    SetPath databasePath
    mDriverName = Trim$(driverName)
    mDsn = ""
End Sub

Public Sub InitForDsn(ByVal databasePath As String, ByVal dsn As String)
    If Len(Trim$(dsn)) = 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "An ODBC data-source name is required. (Parameter 'dsn')"
    End If
    SetPath databasePath
    mDriverName = ""
    mDsn = Trim$(dsn)
End Sub

Private Sub SetPath(ByVal databasePath As String)
    If Len(Trim$(databasePath)) = 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "A database path is required. (Parameter 'databasePath')"
    End If
    mDatabasePath = FullPath(databasePath)
End Sub

Public Property Get DatabasePath() As String
    DatabasePath = mDatabasePath
End Property

Public Property Get DriverName() As String
    DriverName = mDriverName
End Property

Public Property Get Dsn() As String
    Dsn = mDsn
End Property

' OdbcConnectionStringBuilder: a value with ; = { } or spaces at its ends is
' braced, and a closing brace inside it doubled.
Private Function OdbcValue(ByVal value As String) As String
    If InStr(value, ";") > 0 Or InStr(value, "{") > 0 Or InStr(value, "}") > 0 Or InStr(value, "=") > 0 _
        Or Left$(value, 1) = " " Or Right$(value, 1) = " " Then
        OdbcValue = "{" & Replace(value, "}", "}}") & "}"
    Else
        OdbcValue = value
    End If
End Function

Public Function BuildConnectionString() As String
    If Len(mDriverName) > 0 Then
        BuildConnectionString = "Driver={" & Replace(mDriverName, "}", "}}") & "};Database=" & OdbcValue(mDatabasePath)
    Else
        BuildConnectionString = "Dsn=" & OdbcValue(mDsn) & ";Database=" & OdbcValue(mDatabasePath)
    End If
End Function

' An open ADO connection with foreign keys enforced and a busy timeout.
Public Function OpenConnection() As Object
    Dim connection As Object
    Set connection = CreateObject("ADODB.Connection")
    connection.Open BuildConnectionString()
    On Error GoTo failed
    connection.Execute "PRAGMA foreign_keys = ON"
    connection.Execute "PRAGMA busy_timeout = 5000"
    Set OpenConnection = connection
    Exit Function
failed:
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    On Error Resume Next
    connection.Close
    On Error GoTo 0
    Err.Raise number, source, description
End Function

' A command with `?` parameters bound in order: Strings (and Null) as text,
' numbers and Booleans as 64-bit integers (a Boolean as 1 or 0).
Public Function CreateCommand(ByVal connection As Object, ByVal commandText As String, ByVal values As Variant) As Object
    Dim command As Object, i As Long, value As Variant
    Set command = CreateObject("ADODB.Command")
    Set command.ActiveConnection = connection
    command.CommandText = commandText
    command.CommandType = adCmdText
    ' CommandTimeout stays at ADO's default of 30 seconds, the value the C#
    ' application sets.
    If IsArray(values) Then
        For i = LBound(values) To UBound(values)
            value = values(i)
            If IsNull(value) Or IsEmpty(value) Then
                command.Parameters.Append command.CreateParameter("p" & (i - LBound(values)), adVarWChar, adParamInput, 4000, Null)
            ElseIf VarType(value) = vbString Then
                command.Parameters.Append command.CreateParameter("p" & (i - LBound(values)), adVarWChar, adParamInput, 4000, value)
            ElseIf VarType(value) = vbBoolean Then
                command.Parameters.Append command.CreateParameter("p" & (i - LBound(values)), adBigInt, adParamInput, , IIf(value, 1, 0))
            Else
                command.Parameters.Append command.CreateParameter("p" & (i - LBound(values)), adBigInt, adParamInput, , value)
            End If
        Next
    End If
    Set CreateCommand = command
End Function

' Runs a statement and returns the rows it changed.
Public Function ExecuteNonQuery(ByVal connection As Object, ByVal commandText As String, ParamArray values() As Variant) As Long
    Dim affected As Variant, command As Object
    Set command = CreateCommand(connection, commandText, values)
    command.Execute affected
    If IsEmpty(affected) Or IsNull(affected) Then affected = 0
    ExecuteNonQuery = CLng(affected)
End Function

' Runs a query and returns its recordset (positioned on the first row).
Public Function ExecuteReader(ByVal connection As Object, ByVal commandText As String, ParamArray values() As Variant) As Object
    Dim command As Object
    Set command = CreateCommand(connection, commandText, values)
    Set ExecuteReader = command.Execute
End Function

' The first column of the first row (Null when there is none).
Public Function ExecuteScalar(ByVal connection As Object, ByVal commandText As String, ParamArray values() As Variant) As Variant
    Dim command As Object, rows As Object
    Set command = CreateCommand(connection, commandText, values)
    Set rows = command.Execute
    If rows.EOF Then
        ExecuteScalar = Null
    Else
        ExecuteScalar = rows.Fields(0).Value
    End If
    rows.Close
End Function

Public Sub CloseConnection(ByVal connection As Object)
    On Error Resume Next
    If Not connection Is Nothing Then
        If connection.State <> 0 Then connection.Close
    End If
End Sub
