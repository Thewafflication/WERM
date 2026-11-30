VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CCustomer"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' A customer (Werm.Core.Domain.Customer). CustomerId 0 means not yet saved.
Option Explicit

Private mCustomerId As Double
Private mCustomerCode As String
Private mCustomerName As String
Private mIsActive As Boolean

Public Sub Init(ByVal customerId As Double, ByVal customerCode As Variant, ByVal customerName As Variant, _
                ByVal isActive As Boolean)
    If customerId < 0 Or customerId <> Int(customerId) Then
        RaiseWerm WERM_ERR_ARGUMENT, "Specified argument was out of the range of valid values. (Parameter 'customerId')"
    End If
    mCustomerId = customerId
    mCustomerCode = RequiredText(customerCode, "customerCode")
    mCustomerName = RequiredText(customerName, "customerName")
    mIsActive = isActive
End Sub

Public Property Get CustomerId() As Double
    CustomerId = mCustomerId
End Property

Public Property Get CustomerCode() As String
    CustomerCode = mCustomerCode
End Property

Public Property Get CustomerName() As String
    CustomerName = mCustomerName
End Property

Public Property Get IsActive() As Boolean
    IsActive = mIsActive
End Property
