VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CCredential"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' A stored maintenance-password verifier (Werm.Core.Security.PasswordCredential).
Option Explicit

Private mAlgorithm As String
Private mIterationCount As Long
Private mSalt() As Byte
Private mHash() As Byte

Public Sub Init(ByVal algorithm As String, ByVal iterationCount As Long, salt() As Byte, hash() As Byte)
    If Len(Trim$(algorithm)) = 0 Then RaiseWerm WERM_ERR_ARGUMENT, "An algorithm name is required. (Parameter 'algorithm')"
    If iterationCount <= 0 Then RaiseWerm WERM_ERR_ARGUMENT, "Specified argument was out of the range of valid values. (Parameter 'iterationCount')"
    If ByteCount(salt) = 0 Then RaiseWerm WERM_ERR_ARGUMENT, "A salt is required. (Parameter 'salt')"
    If ByteCount(hash) = 0 Then RaiseWerm WERM_ERR_ARGUMENT, "A password hash is required. (Parameter 'hash')"
    mAlgorithm = Trim$(algorithm)
    mIterationCount = iterationCount
    mSalt = salt
    mHash = hash
End Sub

Public Property Get Algorithm() As String
    Algorithm = mAlgorithm
End Property

Public Property Get IterationCount() As Long
    IterationCount = mIterationCount
End Property

Public Function GetSalt() As Byte()
    GetSalt = mSalt
End Function

Public Function GetHash() As Byte()
    GetHash = mHash
End Function
