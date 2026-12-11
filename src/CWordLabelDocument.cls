VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CWordLabelDocument"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' A new, hidden Word document made from a label template, filled through its
' tagged content controls and printed (Werm.Printing.WordComLabelDocument).
' Word is reached by late-bound Automation; the populated document is never
' saved, and Word quits when the document is disposed.
Option Explicit

Private Const wdDoNotSaveChanges As Long = 0

Private mApplication As Object
Private mDocument As Object
Private mAvailable As Collection
Private mDisposed As Boolean

' Starts Word and adds a document based on the template (a full path).
Public Sub OpenTemplate(ByVal templatePath As String)
    On Error GoTo failed
    Set mApplication = CreateObject("Word.Application")
    mApplication.Visible = False
    mApplication.DisplayAlerts = 0
    Set mDocument = mApplication.Documents.Add(Template:=templatePath, NewTemplate:=False, Visible:=False)
    Set mAvailable = ReadAvailableFieldNames()
    Exit Sub
failed:
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    CloseDocument
    QuitApplication
    Err.Raise number, source, description
End Sub

' The distinct, non-blank content-control tags of the document.
Public Property Get AvailableFieldNames() As Collection
    ThrowIfDisposed
    Set AvailableFieldNames = mAvailable
End Property

' Writes the value into every content control tagged with the field name. An
' empty value removes the control: Word shows and prints the placeholder text
' of an empty one, and the label must be blank there.
Public Sub SetField(ByVal fieldName As String, ByVal value As String)
    Dim controls As Object, control As Object, index As Long, count As Long, populated As Boolean
    ThrowIfDisposed
    Set controls = mDocument.ContentControls
    count = controls.Count
    For index = count To 1 Step -1
        Set control = controls.Item(index)
        If StrComp(CStr(control.Tag), fieldName, vbBinaryCompare) = 0 Then
            control.LockContents = False
            If Len(value) = 0 Then
                control.LockContentControl = False
                control.Delete True
            Else
                control.Range.Text = value
            End If
            populated = True
        End If
    Next
    If Not populated Then
        RaiseWerm WERM_ERR_TEMPLATE, "The Word template field was not found: " & fieldName
    End If
End Sub

' The text of every content control tagged with the field name, joined by
' "|" ("" for a control showing its placeholder): how a test reads back what
' SetField wrote.
Public Function GetFieldText(ByVal fieldName As String) As String
    Dim controls As Object, control As Object, index As Long, text As String, found As Boolean
    ThrowIfDisposed
    Set controls = mDocument.ContentControls
    For index = 1 To controls.Count
        Set control = controls.Item(index)
        If StrComp(CStr(control.Tag), fieldName, vbBinaryCompare) = 0 Then
            If found Then GetFieldText = GetFieldText & "|"
            If control.ShowingPlaceholderText Then text = "" Else text = CStr(control.Range.Text)
            GetFieldText = GetFieldText & text
            found = True
        End If
    Next
End Function

' The whole text of the populated document, as it would print.
Public Function DocumentText() As String
    ThrowIfDisposed
    DocumentText = CStr(mDocument.Content.Text)
End Function

' Prints synchronously on the printer, then restores Word's previous printer.
Public Sub PrintOut(ByVal printerName As String, ByVal copies As Long)
    Dim previousPrinter As String
    ThrowIfDisposed
    previousPrinter = CStr(mApplication.ActivePrinter)
    On Error GoTo failed
    mApplication.ActivePrinter = printerName
    mDocument.PrintOut Background:=False, copies:=copies
    RestorePrinter previousPrinter
    Exit Sub
failed:
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    RestorePrinter previousPrinter
    Err.Raise number, source, description
End Sub

Public Sub Dispose()
    If mDisposed Then Exit Sub
    mDisposed = True
    CloseDocument
    QuitApplication
End Sub

Private Sub RestorePrinter(ByVal previousPrinter As String)
    On Error Resume Next
    If Len(previousPrinter) > 0 Then mApplication.ActivePrinter = previousPrinter
End Sub

Private Function ReadAvailableFieldNames() As Collection
    Dim names As New Collection, controls As Object, control As Object, index As Long, tag As String
    Set controls = mDocument.ContentControls
    For index = 1 To controls.Count
        Set control = controls.Item(index)
        tag = CStr(control.Tag)
        If Len(Trim$(tag)) > 0 Then
            If Not ContainsText(names, tag) Then names.Add tag
        End If
    Next
    Set ReadAvailableFieldNames = names
End Function

Private Sub ThrowIfDisposed()
    If mDisposed Then RaiseWerm WERM_ERR_INVALID_OPERATION, "Cannot access a disposed object. Object name: 'WordComLabelDocument'."
End Sub

' Cleanup is best effort; the original operation remains authoritative.
Private Sub CloseDocument()
    On Error Resume Next
    If Not mDocument Is Nothing Then mDocument.Close SaveChanges:=wdDoNotSaveChanges
    Set mDocument = Nothing
End Sub

Private Sub QuitApplication()
    On Error Resume Next
    If Not mApplication Is Nothing Then mApplication.Quit SaveChanges:=wdDoNotSaveChanges
    Set mApplication = Nothing
End Sub

Private Sub Class_Terminate()
    Dispose
End Sub
