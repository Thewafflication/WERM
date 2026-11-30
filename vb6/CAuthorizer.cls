VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CAuthorizer"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' Password-gated maintenance sessions with throttling
' (Werm.Core.Security.MaintenanceAuthorizer): sessions last ten minutes, and
' five failed attempts lock authentication for thirty seconds.
Option Explicit

Private Const DEFAULT_SESSION_MINUTES As Double = 10
Private Const DEFAULT_LOCKOUT_SECONDS As Double = 30
Private Const DEFAULT_MAXIMUM_FAILED_ATTEMPTS As Long = 5

' The verifier store: CCredentialStore, or any object with GetCredential,
' CreateCredential and ReplaceCredential (a test double).
Private mStore As Object
Private mSessionSeconds As Double
Private mLockoutSeconds As Double
Private mMaximumFailedAttempts As Long
Private mActiveSessions As Collection   ' expiry (Date) keyed by session identifier
Private mFailedAttempts As Long
Private mLockedUntilUtc As Variant       ' Empty when not locked

Public Sub Init(ByVal store As Object)
    InitWith store, DEFAULT_SESSION_MINUTES * 60#, DEFAULT_LOCKOUT_SECONDS, DEFAULT_MAXIMUM_FAILED_ATTEMPTS
End Sub

Public Sub InitWith(ByVal store As Object, ByVal sessionSeconds As Double, ByVal lockoutSeconds As Double, _
                    ByVal maximumFailedAttempts As Long)
    If store Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'credentialStore')"
    If sessionSeconds <= 0 Then RaiseWerm WERM_ERR_ARGUMENT, "Specified argument was out of the range of valid values. (Parameter 'sessionDuration')"
    If lockoutSeconds <= 0 Then RaiseWerm WERM_ERR_ARGUMENT, "Specified argument was out of the range of valid values. (Parameter 'lockoutDuration')"
    If maximumFailedAttempts <= 0 Then RaiseWerm WERM_ERR_ARGUMENT, "Specified argument was out of the range of valid values. (Parameter 'maximumFailedAttempts')"
    Set mStore = store
    mSessionSeconds = sessionSeconds
    mLockoutSeconds = lockoutSeconds
    mMaximumFailedAttempts = maximumFailedAttempts
    Set mActiveSessions = New Collection
    mLockedUntilUtc = Empty
End Sub

Public Property Get IsCredentialConfigured() As Boolean
    IsCredentialConfigured = Not (mStore.GetCredential() Is Nothing)
End Property

Public Sub InitializePassword(ByVal password As String)
    If Not (mStore.GetCredential() Is Nothing) Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The maintenance password is already configured."
    End If
    mStore.CreateCredential modPassword.CreateCredential(password)
End Sub

' A new session when the password verifies; Nothing when it does not or while
' authentication is locked.
Public Function TryAuthenticate(ByVal password As String, ByVal operatorName As Variant) As CSession
    Dim normalizedOperator As String, now As Date, verified As Boolean, credential As CCredential
    Dim session As CSession
    normalizedOperator = RequireOperatorName(operatorName)
    now = UtcNow()
    If Not IsEmpty(mLockedUntilUtc) Then
        If now < mLockedUntilUtc Then Exit Function
        mLockedUntilUtc = Empty
        mFailedAttempts = 0
    End If

    Set credential = mStore.GetCredential()
    If Not credential Is Nothing Then verified = VerifyPassword(password, credential)

    If Not verified Then
        mFailedAttempts = mFailedAttempts + 1
        If mFailedAttempts >= mMaximumFailedAttempts Then
            mLockedUntilUtc = now + mLockoutSeconds / 86400#
            mFailedAttempts = 0
        End If
        Exit Function
    End If

    mFailedAttempts = 0
    mLockedUntilUtc = Empty
    Set session = New CSession
    session.Identifier = NewIdentifier()
    session.OperatorName = normalizedOperator
    session.ExpiresAtUtc = now + mSessionSeconds / 86400#
    mActiveSessions.Add session.ExpiresAtUtc, session.Identifier
    Set TryAuthenticate = session
End Function

' The operator of a live session; a missing, expired or revoked session is a
' WERM_ERR_AUTHORIZATION error.
Public Function DemandAuthorized(ByVal session As CSession) As String
    Dim expiresAtUtc As Date
    If session Is Nothing Then
        RaiseWerm WERM_ERR_AUTHORIZATION, "A valid maintenance session is required."
    End If
    If Not TryGetExpiry(session.Identifier, expiresAtUtc) Then
        RaiseWerm WERM_ERR_AUTHORIZATION, "The maintenance session is absent, expired, or revoked."
    End If
    If UtcNow() >= expiresAtUtc Then
        mActiveSessions.Remove session.Identifier
        RaiseWerm WERM_ERR_AUTHORIZATION, "The maintenance session is absent, expired, or revoked."
    End If
    DemandAuthorized = session.OperatorName
End Function

Public Sub EndSession(ByVal session As CSession)
    Dim ignored As Date
    If session Is Nothing Then Exit Sub
    If TryGetExpiry(session.Identifier, ignored) Then mActiveSessions.Remove session.Identifier
End Sub

Public Sub ChangePassword(ByVal session As CSession, ByVal newPassword As String)
    DemandAuthorized session
    mStore.ReplaceCredential modPassword.CreateCredential(newPassword)
    Set mActiveSessions = New Collection
End Sub

Private Function TryGetExpiry(ByVal identifier As String, ByRef expiresAtUtc As Date) As Boolean
    On Error GoTo missing
    expiresAtUtc = mActiveSessions.Item(identifier)
    TryGetExpiry = True
    Exit Function
missing:
    TryGetExpiry = False
End Function

Private Function RequireOperatorName(ByVal operatorName As Variant) As String
    If IsNull(operatorName) Or IsEmpty(operatorName) Then
        RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'operatorName')"
    End If
    RequireOperatorName = Trim$(CStr(operatorName))
    If Len(RequireOperatorName) = 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "An operator name is required. (Parameter 'operatorName')"
    End If
End Function
