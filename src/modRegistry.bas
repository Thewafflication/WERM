Attribute VB_Name = "modRegistry"
' Read-only registry queries: the ODBC drivers and data sources the operator
' can choose (Werm.App.OdbcRegistryCatalog), the Windows printers and the
' default printer, and whether Word is registered.
Option Explicit

Public Const HKEY_CLASSES_ROOT As Long = &H80000000
Public Const HKEY_CURRENT_USER As Long = &H80000001
Public Const HKEY_LOCAL_MACHINE As Long = &H80000002

Private Const KEY_READ As Long = &H20019
Private Const ERROR_SUCCESS As Long = 0
Private Const ERROR_MORE_DATA As Long = 234
Private Const ERROR_NO_MORE_ITEMS As Long = 259

' phkResult is pointer-sized: it is written into an array of two Longs, and
' its low half is the handle (registry handles are small numbers).
Private Declare Function RegOpenKeyEx Lib "advapi32.dll" Alias "RegOpenKeyExA" (ByVal hKey As Long, ByVal lpSubKey As String, ByVal ulOptions As Long, ByVal samDesired As Long, phkResult As Long) As Long
Private Declare Function RegCloseKey Lib "advapi32.dll" (ByVal hKey As Long) As Long
Private Declare Function RegEnumValue Lib "advapi32.dll" Alias "RegEnumValueA" (ByVal hKey As Long, ByVal dwIndex As Long, ByVal lpValueName As String, lpcchValueName As Long, ByVal lpReserved As Long, ByVal lpType As Long, ByVal lpData As Long, ByVal lpcbData As Long) As Long
Private Declare Function RegQueryValueEx Lib "advapi32.dll" Alias "RegQueryValueExA" (ByVal hKey As Long, ByVal lpValueName As String, ByVal lpReserved As Long, ByVal lpType As Long, ByVal lpData As String, lpcbData As Long) As Long

Private Function OpenKey(ByVal hive As Long, ByVal path As String, ByRef handle As Long) As Boolean
    Dim result(0 To 1) As Long
    If RegOpenKeyEx(hive, path, 0, KEY_READ, result(0)) = ERROR_SUCCESS Then
        handle = result(0)
        OpenKey = True
    End If
End Function

' The names of the values of a key, sorted without regard to case and without
' duplicates or blanks, added to `names`.
Public Sub AddValueNames(ByVal hive As Long, ByVal path As String, ByVal names As Collection)
    Dim handle As Long, index As Long, buffer As String, length As Long, status As Long, name As String
    If Not OpenKey(hive, path, handle) Then Exit Sub
    Do
        buffer = String$(1024, vbNullChar)
        length = 1024
        status = RegEnumValue(handle, index, buffer, length, 0, 0, 0, 0)
        If status = ERROR_NO_MORE_ITEMS Then Exit Do
        If status = ERROR_SUCCESS Or status = ERROR_MORE_DATA Then
            name = Trim$(Left$(buffer, length))
            If Len(name) > 0 Then InsertSorted names, name
        Else
            Exit Do
        End If
        index = index + 1
    Loop
    RegCloseKey handle
End Sub

Private Sub InsertSorted(ByVal names As Collection, ByVal name As String)
    Dim i As Long, comparison As Long
    For i = 1 To names.Count
        comparison = StrComp(name, CStr(names.Item(i)), vbTextCompare)
        If comparison = 0 Then Exit Sub
        If comparison < 0 Then
            names.Add name, , i
            Exit Sub
        End If
    Next
    names.Add name
End Sub

' A string value ("" when the key or value is missing). An empty value name
' reads the key's default value.
Public Function RegistryString(ByVal hive As Long, ByVal path As String, ByVal valueName As String) As String
    Dim handle As Long, buffer As String, length As Long, status As Long
    If Not OpenKey(hive, path, handle) Then Exit Function
    buffer = String$(2048, vbNullChar)
    length = 2048
    status = RegQueryValueEx(handle, valueName, 0, 0, buffer, length)
    RegCloseKey handle
    If status <> ERROR_SUCCESS Then Exit Function
    If length > 0 Then buffer = Left$(buffer, length)
    If InStr(buffer, vbNullChar) > 0 Then buffer = Left$(buffer, InStr(buffer, vbNullChar) - 1)
    RegistryString = buffer
End Function

Public Function RegistryDefaultValue(ByVal classesRootPath As String) As String
    RegistryDefaultValue = RegistryString(HKEY_CLASSES_ROOT, classesRootPath, "")
End Function

Public Function InstalledOdbcDrivers() As Collection
    Dim names As New Collection
    AddValueNames HKEY_LOCAL_MACHINE, "SOFTWARE\ODBC\ODBCINST.INI\ODBC Drivers", names
    Set InstalledOdbcDrivers = names
End Function

Public Function OdbcDataSourceNames() As Collection
    Dim names As New Collection
    AddValueNames HKEY_CURRENT_USER, "SOFTWARE\ODBC\ODBC.INI\ODBC Data Sources", names
    AddValueNames HKEY_LOCAL_MACHINE, "SOFTWARE\ODBC\ODBC.INI\ODBC Data Sources", names
    Set OdbcDataSourceNames = names
End Function

' The printers of the user's session (the "Devices" list Windows keeps).
Public Function InstalledPrinters() As Collection
    Dim names As New Collection
    AddValueNames HKEY_CURRENT_USER, "Software\Microsoft\Windows NT\CurrentVersion\Devices", names
    Set InstalledPrinters = names
End Function

' The default printer ("" when there is none).
Public Function DefaultPrinterName() As String
    Dim device As String
    device = RegistryString(HKEY_CURRENT_USER, "Software\Microsoft\Windows NT\CurrentVersion\Windows", "Device")
    If InStr(device, ",") > 0 Then device = Left$(device, InStr(device, ",") - 1)
    DefaultPrinterName = device
End Function
