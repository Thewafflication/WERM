VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CAuditEvent"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' One append-only audit event with its changes
' (Werm.Core.Persistence.ProductAuditEvent).
Option Explicit

Public AuditEventId As Double
Public ProductPlu As String
Public ParentAuditEventId As Variant  ' Null for the first revision
Public RevisionNumber As Long
Public ChangeType As String           ' Create, Update, Deactivate or Restore
Public ChangedAtUtc As Date
Public ChangedBy As String
Public ChangeReason As Variant        ' Null when none was given
Public Changes As Collection          ' of CAuditChange, in sequence order

Private Sub Class_Initialize()
    Set Changes = New Collection
End Sub
