VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CCustomerPrice"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' A customer-specific product price (Werm.Core.Domain.CustomerProductPrice).
Option Explicit

Private mCustomerId As Double
Private mProductPlu As String
Private mPriceType As String
Private mAmountMinorUnits As Double
Private mCurrencyCode As String
Private mPriceBasis As Variant
Private mIsActive As Boolean

Public Sub Init(ByVal customerId As Double, ByVal productPlu As Variant, ByVal priceType As Variant, _
                ByVal amountMinorUnits As Double, ByVal currencyCode As Variant, ByVal priceBasis As Variant, _
                ByVal isActive As Boolean)
    Dim code As String
    If customerId <= 0 Or customerId <> Int(customerId) Then
        RaiseWerm WERM_ERR_ARGUMENT, "Specified argument was out of the range of valid values. (Parameter 'customerId')"
    End If
    If amountMinorUnits < 0 Or amountMinorUnits <> Int(amountMinorUnits) Then
        RaiseWerm WERM_ERR_ARGUMENT, "Specified argument was out of the range of valid values. (Parameter 'amountMinorUnits')"
    End If
    code = UCase$(RequiredText(currencyCode, "currencyCode"))
    If Len(code) <> 3 Then
        RaiseWerm WERM_ERR_ARGUMENT, "Currency codes must contain exactly three characters. (Parameter 'currencyCode')"
    End If
    mCustomerId = customerId
    mProductPlu = RequiredText(productPlu, "productPlu")
    mPriceType = RequiredText(priceType, "priceType")
    mAmountMinorUnits = amountMinorUnits
    mCurrencyCode = code
    mPriceBasis = OptionalText(priceBasis)
    mIsActive = isActive
End Sub

Public Property Get CustomerId() As Double
    CustomerId = mCustomerId
End Property

Public Property Get ProductPlu() As String
    ProductPlu = mProductPlu
End Property

Public Property Get PriceType() As String
    PriceType = mPriceType
End Property

Public Property Get AmountMinorUnits() As Double
    AmountMinorUnits = mAmountMinorUnits
End Property

Public Property Get CurrencyCode() As String
    CurrencyCode = mCurrencyCode
End Property

' Null when absent.
Public Property Get PriceBasis() As Variant
    PriceBasis = mPriceBasis
End Property

Public Property Get IsActive() As Boolean
    IsActive = mIsActive
End Property
