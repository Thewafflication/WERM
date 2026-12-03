VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CAuditChange"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' One changed field of an audit event (Werm.Core.Persistence.ProductAuditChange).
Option Explicit

Public Sequence As Long
Public EntityType As String
Public EntityKey As String
Public FieldName As String
Public OldValue As Variant   ' Null when there was none
Public NewValue As Variant   ' Null when there is none
