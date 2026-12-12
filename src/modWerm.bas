Attribute VB_Name = "modWerm"
' WERM: application identity, error numbers and the text,
' time, encoding and parsing helpers the other modules share.
Option Explicit

Public Const WERM_PRODUCT_NAME As String = "Waughtal Enterprise Resource Management"
Public Const WERM_SHORT_NAME As String = "WERM"
Public Const WERM_VERSION As String = "0.1.2"

' Errors raised by WERM (vbObjectError + n), each a .NET exception type of the
' C# application.
Public Const WERM_ERR_ARGUMENT As Long = vbObjectError + 1001          ' ArgumentException
Public Const WERM_ERR_INVALID_OPERATION As Long = vbObjectError + 1002 ' InvalidOperationException
Public Const WERM_ERR_AUTHORIZATION As Long = vbObjectError + 1003     ' MaintenanceAuthorizationException
Public Const WERM_ERR_TEMPLATE As Long = vbObjectError + 1004          ' LabelTemplateException
Public Const WERM_ERR_DATA As Long = vbObjectError + 1005              ' DataException
Public Const WERM_ERR_CONFIGURATION As Long = vbObjectError + 1006     ' ConfigurationErrorsException
Public Const WERM_ERR_FILE_NOT_FOUND As Long = vbObjectError + 1007    ' FileNotFoundException

Private Type SYSTEMTIME
    wYear As Integer
    wMonth As Integer
    wDayOfWeek As Integer
    wDay As Integer
    wHour As Integer
    wMinute As Integer
    wSecond As Integer
    wMilliseconds As Integer
End Type

Private Declare Sub GetSystemTime Lib "kernel32" (lpSystemTime As SYSTEMTIME)
Private Declare Function GetModuleFileName Lib "kernel32" Alias "GetModuleFileNameA" (ByVal hModule As Long, ByVal lpFileName As String, ByVal nSize As Long) As Long
Private Declare Function BCryptGenRandom Lib "bcrypt.dll" (ByVal hAlgorithm As Long, pbBuffer As Byte, ByVal cbBuffer As Long, ByVal dwFlags As Long) As Long

Private Const BCRYPT_USE_SYSTEM_PREFERRED_RNG As Long = 2
Private Const BASE64_ALPHABET As String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

' Seconds of offset a test may add to the clock (0 in the application).
Public ClockOffsetSeconds As Double

Public Sub RaiseWerm(ByVal number As Long, ByVal message As String)
    Err.Raise number, WERM_SHORT_NAME, message
End Sub

' DomainText.Required: the trimmed text, which must not be empty.
Public Function RequiredText(ByVal value As Variant, ByVal parameterName As String) As String
    Dim text As String
    If IsNull(value) Or IsEmpty(value) Then
        RaiseWerm WERM_ERR_ARGUMENT, "A value is required." & " (Parameter '" & parameterName & "')"
    End If
    text = Trim$(CStr(value))
    If Len(text) = 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "A value is required." & " (Parameter '" & parameterName & "')"
    End If
    RequiredText = text
End Function

' DomainText.Optional: Null for a missing or blank value, else the value as
' given (not trimmed, as in the C# application).
Public Function OptionalText(ByVal value As Variant) As Variant
    If IsNull(value) Or IsEmpty(value) Then
        OptionalText = Null
    ElseIf Len(Trim$(CStr(value))) = 0 Then
        OptionalText = Null
    Else
        OptionalText = CStr(value)
    End If
End Function

' Null as "" (for text boxes and label fields).
Public Function TextOrEmpty(ByVal value As Variant) As String
    If IsNull(value) Or IsEmpty(value) Then
        TextOrEmpty = ""
    Else
        TextOrEmpty = CStr(value)
    End If
End Function

' Ordinal equality of two optional texts (Null equals only Null).
Public Function SameText(ByVal a As Variant, ByVal b As Variant) As Boolean
    If IsNull(a) Or IsNull(b) Then
        SameText = IsNull(a) And IsNull(b)
    Else
        SameText = (StrComp(CStr(a), CStr(b), vbBinaryCompare) = 0)
    End If
End Function

Public Function BooleanText(ByVal value As Boolean) As String
    If value Then BooleanText = "1" Else BooleanText = "0"
End Function

' ----- Time ------------------------------------------------------------------

' The current UTC time as a Date (with the test offset).
Public Function UtcNow() As Date
    Dim st As SYSTEMTIME
    GetSystemTime st
    UtcNow = DateSerial(st.wYear, st.wMonth, st.wDay) + TimeSerial(st.wHour, st.wMinute, st.wSecond) _
        + st.wMilliseconds / 86400000# + ClockOffsetSeconds / 86400#
End Function

' SqlCommandBuilder.FormatUtc: yyyy-MM-ddTHH:mm:ss.fffffffZ.
Public Function FormatUtc(ByVal value As Date) As String
    Dim whole As Date, fraction As Double, ticks As Double
    whole = DateSerial(Year(value), Month(value), Day(value)) + TimeSerial(Hour(value), Minute(value), Second(value))
    If whole > value Then whole = whole - TimeSerial(0, 0, 1)
    fraction = (CDbl(value) - CDbl(whole)) * 86400#
    ticks = Int(fraction * 10000000# + 0.5)
    If ticks > 9999999 Then ticks = 9999999
    If ticks < 0 Then ticks = 0
    FormatUtc = Format$(whole, "yyyy-mm-dd") & "T" & Format$(whole, "hh:nn:ss") & "." & _
        Right$("0000000" & CStr(ticks), 7) & "Z"
End Function

' SqlCommandBuilder.ParseUtc for the stored formats (yyyy-MM-ddTHH:mm:ss[.f]Z
' and SQLite's CURRENT_TIMESTAMP yyyy-MM-dd HH:mm:ss).
Public Function ParseUtc(ByVal text As String) As Date
    Dim datePart As String, timePart As String, fraction As Double, dot As Long
    text = Trim$(text)
    If Right$(text, 1) = "Z" Then text = Left$(text, Len(text) - 1)
    datePart = Left$(text, 10)
    timePart = Mid$(text, 12)
    dot = InStr(timePart, ".")
    If dot > 0 Then
        fraction = Val("0" & Mid$(timePart, dot))
        timePart = Left$(timePart, dot - 1)
    End If
    If Len(datePart) <> 10 Or Mid$(datePart, 5, 1) <> "-" Or Len(timePart) < 8 Then
        RaiseWerm WERM_ERR_DATA, "The stored UTC time is not recognized: " & text
    End If
    ParseUtc = DateSerial(CInt(Left$(datePart, 4)), CInt(Mid$(datePart, 6, 2)), CInt(Right$(datePart, 2))) + _
        TimeSerial(CInt(Left$(timePart, 2)), CInt(Mid$(timePart, 4, 2)), CInt(Mid$(timePart, 7, 2))) + _
        fraction / 86400#
End Function

' The {0:u} format of the C# audit list: yyyy-MM-dd HH:mm:ssZ.
Public Function FormatUniversalSortable(ByVal value As Date) As String
    FormatUniversalSortable = Format$(value, "yyyy-mm-dd hh:nn:ss") & "Z"
End Function

' ----- Random bytes and identifiers --------------------------------------------

Public Function RandomBytes(ByVal count As Long) As Byte()
    Dim buffer() As Byte
    ReDim buffer(0 To count - 1)
    If BCryptGenRandom(0, buffer(0), count, BCRYPT_USE_SYSTEM_PREFERRED_RNG) <> 0 Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The system random-number generator failed."
    End If
    RandomBytes = buffer
End Function

Public Function NewIdentifier() As String
    Dim bytes() As Byte, i As Long, text As String
    bytes = RandomBytes(16)
    For i = 0 To 15
        text = text & Right$("0" & Hex$(bytes(i)), 2)
    Next
    NewIdentifier = LCase$(text)
End Function

' ----- Encodings ---------------------------------------------------------------

' The UTF-8 bytes of a string (Encoding.UTF8.GetBytes). An empty string gives
' an empty array (UBound -1).
Public Function Utf8Bytes(ByVal text As String) As Byte()
    Dim out() As Byte, count As Long, i As Long, code As Long, low As Long
    If Len(text) = 0 Then
        Utf8Bytes = out
        Exit Function
    End If
    ReDim out(0 To Len(text) * 4 - 1)
    i = 1
    Do While i <= Len(text)
        code = AscW(Mid$(text, i, 1)) And &HFFFF&
        If code >= &HD800& And code <= &HDBFF& And i < Len(text) Then
            low = AscW(Mid$(text, i + 1, 1)) And &HFFFF&
            If low >= &HDC00& And low <= &HDFFF& Then
                code = &H10000 + (code - &HD800&) * &H400& + (low - &HDC00&)
                i = i + 1
            End If
        End If
        If code < &H80& Then
            out(count) = code: count = count + 1
        ElseIf code < &H800& Then
            out(count) = &HC0& Or (code \ &H40&)
            out(count + 1) = &H80& Or (code And &H3F&)
            count = count + 2
        ElseIf code < &H10000 Then
            out(count) = &HE0& Or (code \ &H1000&)
            out(count + 1) = &H80& Or ((code \ &H40&) And &H3F&)
            out(count + 2) = &H80& Or (code And &H3F&)
            count = count + 3
        Else
            out(count) = &HF0& Or (code \ &H40000)
            out(count + 1) = &H80& Or ((code \ &H1000&) And &H3F&)
            out(count + 2) = &H80& Or ((code \ &H40&) And &H3F&)
            out(count + 3) = &H80& Or (code And &H3F&)
            count = count + 4
        End If
        i = i + 1
    Loop
    ReDim Preserve out(0 To count - 1)
    Utf8Bytes = out
End Function

Public Function ByteCount(bytes() As Byte) As Long
    On Error GoTo empty_array
    ByteCount = UBound(bytes) - LBound(bytes) + 1
    Exit Function
empty_array:
    ByteCount = 0
End Function

' Convert.ToBase64String.
Public Function Base64Encode(bytes() As Byte) As String
    Dim n As Long, i As Long, b0 As Long, b1 As Long, b2 As Long, text As String
    n = ByteCount(bytes)
    For i = 0 To n - 1 Step 3
        b0 = bytes(i)
        If i + 1 < n Then b1 = bytes(i + 1) Else b1 = 0
        If i + 2 < n Then b2 = bytes(i + 2) Else b2 = 0
        text = text & Mid$(BASE64_ALPHABET, (b0 \ 4) + 1, 1)
        text = text & Mid$(BASE64_ALPHABET, ((b0 And 3) * 16 + (b1 \ 16)) + 1, 1)
        If i + 1 < n Then
            text = text & Mid$(BASE64_ALPHABET, ((b1 And 15) * 4 + (b2 \ 64)) + 1, 1)
        Else
            text = text & "="
        End If
        If i + 2 < n Then
            text = text & Mid$(BASE64_ALPHABET, (b2 And 63) + 1, 1)
        Else
            text = text & "="
        End If
    Next
    Base64Encode = text
End Function

' Convert.FromBase64String (whitespace ignored; invalid text is an error).
Public Function Base64Decode(ByVal text As String) As Byte()
    Dim out() As Byte, count As Long, i As Long, c As String, v As Long
    Dim buffer As Long, bits As Long, clean As String
    For i = 1 To Len(text)
        c = Mid$(text, i, 1)
        If c <> " " And c <> vbCr And c <> vbLf And c <> vbTab Then clean = clean & c
    Next
    If Len(clean) = 0 Or Len(clean) Mod 4 <> 0 Then
        RaiseWerm WERM_ERR_DATA, "The stored Base64 value is not valid."
    End If
    ReDim out(0 To (Len(clean) \ 4) * 3 - 1)
    For i = 1 To Len(clean)
        c = Mid$(clean, i, 1)
        If c = "=" Then Exit For
        v = InStr(1, BASE64_ALPHABET, c) - 1
        If v < 0 Then RaiseWerm WERM_ERR_DATA, "The stored Base64 value is not valid."
        buffer = (buffer * 64 + v) And &HFFFFFF
        bits = bits + 6
        If bits >= 8 Then
            bits = bits - 8
            out(count) = (buffer \ (2 ^ bits)) And 255
            count = count + 1
        End If
    Next
    ReDim Preserve out(0 To count - 1)
    Base64Decode = out
End Function

' ----- Parsing and formatting --------------------------------------------------

Private Function IsDigits(ByVal text As String) As Boolean
    Dim i As Long
    If Len(text) = 0 Then Exit Function
    For i = 1 To Len(text)
        If Mid$(text, i, 1) < "0" Or Mid$(text, i, 1) > "9" Then Exit Function
    Next
    IsDigits = True
End Function

' A whole number written with invariant digits and an optional sign, within
' the range of a Double's exact integers; Empty when the text is not one.
Private Function ParseWhole(ByVal text As String) As Variant
    Dim body As String, negative As Boolean
    body = Trim$(text)
    If Left$(body, 1) = "+" Or Left$(body, 1) = "-" Then
        negative = (Left$(body, 1) = "-")
        body = Mid$(body, 2)
    End If
    If Not IsDigits(body) Or Len(body) > 15 Then Exit Function
    If negative Then ParseWhole = -CDbl(body) Else ParseWhole = CDbl(body)
End Function

Public Function ParsePositiveWhole(ByVal text As String, ByVal name As String) As Double
    Dim parsed As Variant
    parsed = ParseWhole(text)
    If IsEmpty(parsed) Then RaiseWerm WERM_ERR_ARGUMENT, name & " must be a positive whole number."
    If parsed <= 0 Then RaiseWerm WERM_ERR_ARGUMENT, name & " must be a positive whole number."
    ParsePositiveWhole = parsed
End Function

Public Function ParseNonNegativeWhole(ByVal text As String, ByVal name As String) As Double
    Dim parsed As Variant
    parsed = ParseWhole(text)
    If IsEmpty(parsed) Then RaiseWerm WERM_ERR_ARGUMENT, name & " must be zero or a positive whole number."
    If parsed < 0 Then RaiseWerm WERM_ERR_ARGUMENT, name & " must be zero or a positive whole number."
    ParseNonNegativeWhole = parsed
End Function

Public Function ParsePositiveInt(ByVal text As String, ByVal name As String) As Long
    Dim parsed As Double
    parsed = ParsePositiveWhole(text, name)
    If parsed > 2147483647# Then RaiseWerm WERM_ERR_ARGUMENT, name & " must be a positive whole number."
    ParsePositiveInt = CLng(parsed)
End Function

' A non-negative monetary amount ("12.99", "$1,234.50") as minor units
' (cents), rounded half away from zero.
Public Function ParseAmountMinorUnits(ByVal text As String) As Double
    Dim body As String, i As Long, c As String, digits As String, dot As Long, fraction As String
    body = Trim$(text)
    If Left$(body, 1) = "$" Then body = Mid$(body, 2)
    For i = 1 To Len(body)
        c = Mid$(body, i, 1)
        If c <> "," Then digits = digits & c
    Next
    dot = InStr(digits, ".")
    If dot > 0 Then
        fraction = Mid$(digits, dot + 1)
        digits = Left$(digits, dot - 1)
    End If
    If Len(digits) = 0 Then digits = "0"
    If Not IsDigits(digits) Or (Len(fraction) > 0 And Not IsDigits(fraction)) Or Len(digits) > 13 Then
        RaiseWerm WERM_ERR_ARGUMENT, "Amount must be a non-negative monetary value."
    End If
    fraction = Left$(fraction & "000", 3)
    ParseAmountMinorUnits = CDbl(digits) * 100# + CDbl(Left$(fraction, 2))
    If CLng(Right$(fraction, 1)) >= 5 Then
        ParseAmountMinorUnits = ParseAmountMinorUnits + 1
    End If
End Function

' Minor units as "0.00" (invariant digits).
Public Function FormatMinorUnits(ByVal amountMinorUnits As Double) As String
    Dim whole As Double, cents As Long
    whole = Int(amountMinorUnits / 100#)
    cents = CLng(amountMinorUnits - whole * 100#)
    FormatMinorUnits = CStr(whole) & "." & Right$("0" & CStr(cents), 2)
End Function

' Minor units as en-US currency with thousands separators ("$1,234.56").
Public Function FormatUsd(ByVal amountMinorUnits As Double) As String
    Dim plain As String, wholeText As String, grouped As String, i As Long
    plain = FormatMinorUnits(amountMinorUnits)
    wholeText = Left$(plain, Len(plain) - 3)
    For i = Len(wholeText) To 1 Step -1
        grouped = Mid$(wholeText, i, 1) & grouped
        If (Len(wholeText) - i + 1) Mod 3 = 0 And i > 1 Then grouped = "," & grouped
    Next
    FormatUsd = "$" & grouped & Right$(plain, 3)
End Function

' ----- Files -------------------------------------------------------------------

Public Function FileExists(ByVal path As String) As Boolean
    On Error GoTo missing
    FileExists = ((GetAttr(path) And vbDirectory) = 0)
    Exit Function
missing:
    FileExists = False
End Function

Public Function DirectoryExists(ByVal path As String) As Boolean
    On Error GoTo missing
    DirectoryExists = ((GetAttr(path) And vbDirectory) <> 0)
    Exit Function
missing:
    DirectoryExists = False
End Function

Public Function ParentDirectory(ByVal path As String) As String
    Dim slash As Long
    slash = InStrRev(path, "\")
    If slash > 1 Then ParentDirectory = Left$(path, slash - 1)
End Function

Public Function FileNameOf(ByVal path As String) As String
    FileNameOf = Mid$(path, InStrRev(path, "\") + 1)
End Function

' Path.GetFullPath for the absolute and relative paths an operator types.
' The folder of the WERM program, where Werm.config and database\migrations
' are. A program built with WFC 0.9.14 runs from a temporary folder, which is
' what App.Path then reports, so the folder of the running executable is used;
' under `wfc run` the executable is wfc itself, and App.Path is right.
Public Function ProgramFolder() As String
    Dim buffer As String, length As Long, executable As String
    buffer = String$(1024, vbNullChar)
    length = GetModuleFileName(0, buffer, 1024)
    If length > 0 Then executable = Left$(buffer, length)
    If Len(executable) > 0 And Not LCase$(FileNameOf(executable)) Like "wfc*.exe" Then
        ProgramFolder = ParentDirectory(executable)
    Else
        ProgramFolder = App.Path
    End If
    If Right$(ProgramFolder, 1) = "\" Then ProgramFolder = Left$(ProgramFolder, Len(ProgramFolder) - 1)
End Function

Public Function FullPath(ByVal path As String) As String
    path = Trim$(Replace(path, "/", "\"))
    If Len(path) = 0 Then Exit Function
    If Mid$(path, 2, 1) = ":" Or Left$(path, 2) = "\\" Then
        FullPath = path
    ElseIf Left$(path, 1) = "\" Then
        FullPath = Left$(CurDir$, 2) & path
    Else
        FullPath = CurDir$
        If Right$(FullPath, 1) <> "\" Then FullPath = FullPath & "\"
        FullPath = FullPath & path
    End If
End Function

' Directory.CreateDirectory: every missing folder of the path.
Public Sub CreateDirectories(ByVal path As String)
    Dim parent As String
    If Len(path) = 0 Or DirectoryExists(path) Then Exit Sub
    parent = ParentDirectory(path)
    If Len(parent) > 2 Then CreateDirectories parent
    MkDir path
End Sub

Public Function ReadAllText(ByVal path As String) As String
    Dim f As Integer, text As String
    f = FreeFile
    Open path For Input As #f
    If LOF(f) > 0 Then text = Input$(LOF(f), #f)
    Close #f
    ReadAllText = text
End Function
