VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CFakeDocFactory"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' A document-factory double: hands out one prepared CFakeDocument.
Option Explicit

Public Document As CFakeDocument
Public LastTemplatePath As String

Public Function CreateFromTemplate(ByVal templatePath As String) As CFakeDocument
    LastTemplatePath = templatePath
    Set CreateFromTemplate = Document
End Function
