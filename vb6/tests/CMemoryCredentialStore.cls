VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CMemoryCredentialStore"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' A credential-store double kept in memory (the C# tests' InMemoryCredentialStore).
Option Explicit

Private mCredential As CCredential
Public GetCount As Long

Public Function GetCredential() As CCredential
    GetCount = GetCount + 1
    Set GetCredential = mCredential
End Function

Public Sub CreateCredential(ByVal credential As CCredential)
    Set mCredential = credential
End Sub

Public Sub ReplaceCredential(ByVal credential As CCredential)
    Set mCredential = credential
End Sub
