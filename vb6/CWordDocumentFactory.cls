VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CWordDocumentFactory"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' Opens label templates in Word (Werm.Printing.WordComLabelDocumentFactory).
Option Explicit

Public Function CreateFromTemplate(ByVal templatePath As String) As CWordLabelDocument
    Dim path As String, document As CWordLabelDocument
    If Len(Trim$(templatePath)) = 0 Then RaiseWerm WERM_ERR_ARGUMENT, "A Word template path is required. (Parameter 'templatePath')"
    path = FullPath(templatePath)
    If Not FileExists(path) Then RaiseWerm WERM_ERR_FILE_NOT_FOUND, "The Word label template was not found."
    If Not WordIsRegistered() Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "Microsoft Word desktop automation is not registered on this workstation."
    End If
    Set document = New CWordLabelDocument
    document.OpenTemplate path
    Set CreateFromTemplate = document
End Function

' Whether the Word.Application ProgID is registered (Type.GetTypeFromProgID).
Private Function WordIsRegistered() As Boolean
    WordIsRegistered = Len(RegistryDefaultValue("Word.Application\CLSID")) > 0
End Function
