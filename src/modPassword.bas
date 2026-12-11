Attribute VB_Name = "modPassword"
' The maintenance-password policy and its PBKDF2-HMAC-SHA512 verifier
' (Werm.Core.Security.PasswordPolicy and Pbkdf2PasswordHasher). Windows CNG
' derives the key, so verifiers are interchangeable with the C# application.
Option Explicit

Public Const PASSWORD_MINIMUM_LENGTH As Long = 15
Public Const PASSWORD_MAXIMUM_LENGTH As Long = 256
Public Const PBKDF2_ALGORITHM_NAME As String = "PBKDF2-HMAC-SHA512"
Public Const PBKDF2_DEFAULT_ITERATIONS As Long = 220000
Public Const PBKDF2_SALT_LENGTH As Long = 32
Public Const PBKDF2_HASH_LENGTH As Long = 64

' BCRYPT_HMAC_SHA512_ALG_HANDLE: the CNG pseudo-handle of HMAC-SHA512, so no
' provider handle has to be opened and kept.
Private Const BCRYPT_HMAC_SHA512_ALG_HANDLE As Long = &HD1&

' cIterations is a ULONGLONG; on x64 one integer register carries it.
Private Declare Function BCryptDeriveKeyPBKDF2 Lib "bcrypt.dll" (ByVal hPrf As Long, pbPassword As Byte, ByVal cbPassword As Long, pbSalt As Byte, ByVal cbSalt As Long, ByVal cIterations As Long, pbDerivedKey As Byte, ByVal cbDerivedKey As Long, ByVal dwFlags As Long) As Long

Public Sub ValidatePassword(ByVal password As String)
    If Len(password) < PASSWORD_MINIMUM_LENGTH Then
        RaiseWerm WERM_ERR_ARGUMENT, "The maintenance password must contain at least 15 characters. (Parameter 'password')"
    End If
    If Len(password) > PASSWORD_MAXIMUM_LENGTH Then
        RaiseWerm WERM_ERR_ARGUMENT, "The maintenance password cannot exceed 256 characters. (Parameter 'password')"
    End If
End Sub

' A new verifier for a password that meets the policy.
Public Function CreateCredential(ByVal password As String) As CCredential
    Dim salt() As Byte, hash() As Byte, credential As CCredential
    ValidatePassword password
    salt = RandomBytes(PBKDF2_SALT_LENGTH)
    hash = DerivePbkdf2(password, salt, PBKDF2_DEFAULT_ITERATIONS)
    Set credential = New CCredential
    credential.Init PBKDF2_ALGORITHM_NAME, PBKDF2_DEFAULT_ITERATIONS, salt, hash
    Set CreateCredential = credential
End Function

Public Function VerifyPassword(ByVal password As String, ByVal credential As CCredential) As Boolean
    Dim expected() As Byte, actual() As Byte
    If credential Is Nothing Then Exit Function
    If StrComp(credential.Algorithm, PBKDF2_ALGORITHM_NAME, vbBinaryCompare) <> 0 Then Exit Function
    If credential.IterationCount <= 0 Or Len(password) > PASSWORD_MAXIMUM_LENGTH Then Exit Function
    expected = credential.GetHash()
    actual = DerivePbkdf2(password, credential.GetSalt(), credential.IterationCount)
    VerifyPassword = FixedTimeEquals(expected, actual)
End Function

' Rfc2898DeriveBytes(password, salt, iterations, SHA512).GetBytes(64): the
' password as UTF-8.
Public Function DerivePbkdf2(ByVal password As String, salt() As Byte, ByVal iterationCount As Long) As Byte()
    Dim secret() As Byte, derived() As Byte, status As Long, secretLength As Long
    secret = Utf8Bytes(password)
    secretLength = ByteCount(secret)
    If secretLength = 0 Then
        ReDim secret(0 To 0)
    End If
    ReDim derived(0 To PBKDF2_HASH_LENGTH - 1)
    status = BCryptDeriveKeyPBKDF2(BCRYPT_HMAC_SHA512_ALG_HANDLE, secret(0), secretLength, salt(LBound(salt)), _
        ByteCount(salt), iterationCount, derived(0), PBKDF2_HASH_LENGTH, 0)
    If status <> 0 Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "Windows CNG could not derive the password key (status &H" & Hex$(status) & ")."
    End If
    DerivePbkdf2 = derived
End Function

Private Function FixedTimeEquals(left() As Byte, right() As Byte) As Boolean
    Dim difference As Long, length As Long, i As Long, leftCount As Long, rightCount As Long
    leftCount = ByteCount(left)
    rightCount = ByteCount(right)
    difference = leftCount Xor rightCount
    length = leftCount
    If rightCount < length Then length = rightCount
    For i = 0 To length - 1
        difference = difference Or (left(LBound(left) + i) Xor right(LBound(right) + i))
    Next
    FixedTimeEquals = (difference = 0)
End Function
