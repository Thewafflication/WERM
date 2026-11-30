VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CSettings"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' The database connection and template settings (Werm.Core.Configuration.WermSettings).
Option Explicit

Public DatabasePath As String
Public OdbcDriverName As String
Public OdbcDsn As String
Public WordTemplatePath As String

Public Function Clone() As CSettings
    Dim copy As New CSettings
    copy.DatabasePath = DatabasePath
    copy.OdbcDriverName = OdbcDriverName
    copy.OdbcDsn = OdbcDsn
    copy.WordTemplatePath = WordTemplatePath
    Set Clone = copy
End Function

Public Property Get Item(ByVal name As String) As String
    Select Case name
        Case "DatabasePath": Item = DatabasePath
        Case "OdbcDriverName": Item = OdbcDriverName
        Case "OdbcDsn": Item = OdbcDsn
        Case "WordTemplatePath": Item = WordTemplatePath
    End Select
End Property

Public Property Let Item(ByVal name As String, ByVal value As String)
    Select Case name
        Case "DatabasePath": DatabasePath = value
        Case "OdbcDriverName": OdbcDriverName = value
        Case "OdbcDsn": OdbcDsn = value
        Case "WordTemplatePath": WordTemplatePath = value
    End Select
End Property
