VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CFakeDocument"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' A label document double (the RecordingLabelDocument of the C# tests).
Option Explicit

Public AvailableFieldNames As Collection
Public FieldValues As Collection     ' "name=value" in write order
Public PrinterName As String
Public Copies As Long
Public Printed As Boolean
Public Disposed As Boolean
Public FailOnPrint As Boolean

Private Sub Class_Initialize()
    Set AvailableFieldNames = New Collection
    Set FieldValues = New Collection
End Sub

Public Sub SetField(ByVal fieldName As String, ByVal value As String)
    If Not ContainsText(AvailableFieldNames, fieldName) Then
        RaiseWerm WERM_ERR_TEMPLATE, "The Word template field was not found: " & fieldName
    End If
    FieldValues.Add fieldName & "=" & value
End Sub

Public Function ValueOf(ByVal fieldName As String) As String
    Dim entry As Variant
    For Each entry In FieldValues
        If Left$(entry, Len(fieldName) + 1) = fieldName & "=" Then ValueOf = Mid$(entry, Len(fieldName) + 2)
    Next
End Function

Public Sub PrintOut(ByVal printer As String, ByVal count As Long)
    If FailOnPrint Then RaiseWerm WERM_ERR_INVALID_OPERATION, "Simulated printer failure."
    PrinterName = printer
    Copies = count
    Printed = True
End Sub

Public Sub Dispose()
    Disposed = True
End Sub
