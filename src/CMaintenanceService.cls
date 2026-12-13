VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CMaintenanceService"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' Reads for anyone, writes only through an authorized maintenance session
' (Werm.Core.Persistence.MaintenanceService).
Option Explicit

Private mDataStore As Object   ' CDataStore, or a test double with its members
Private mAuthorizer As CAuthorizer

Public Sub Init(ByVal dataStore As Object, ByVal authorizer As CAuthorizer)
    If dataStore Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'dataStore')"
    If authorizer Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'authorizer')"
    Set mDataStore = dataStore
    Set mAuthorizer = authorizer
End Sub

Public Function GetProduct(ByVal plu As Variant) As CProduct
    Set GetProduct = mDataStore.GetProduct(plu)
End Function

Public Function SearchProducts(ByVal searchText As String) As Collection
    Set SearchProducts = mDataStore.SearchProducts(searchText)
End Function

Public Function GetCustomer(ByVal customerId As Double) As CCustomer
    Set GetCustomer = mDataStore.GetCustomer(customerId)
End Function

Public Function GetCustomerProductPrice(ByVal customerId As Double, ByVal productPlu As Variant, ByVal priceType As Variant) As CCustomerPrice
    Set GetCustomerProductPrice = mDataStore.GetCustomerProductPrice(customerId, productPlu, priceType)
End Function

Public Function GetProductAuditHistory(ByVal plu As Variant) As Collection
    Set GetProductAuditHistory = mDataStore.GetProductAuditHistory(plu)
End Function

Public Function SaveProduct(ByVal session As CSession, ByVal product As CProduct, ByVal changeReason As Variant) As Boolean
    Dim changedBy As String
    changedBy = mAuthorizer.DemandAuthorized(session)
    SaveProduct = mDataStore.SaveProduct(product, changedBy, changeReason)
End Function

Public Function SaveCustomer(ByVal session As CSession, ByVal customer As CCustomer) As Double
    mAuthorizer.DemandAuthorized session
    SaveCustomer = mDataStore.SaveCustomer(customer)
End Function

Public Function SaveCustomerProductPrice(ByVal session As CSession, ByVal price As CCustomerPrice, ByVal changeReason As Variant) As Boolean
    Dim changedBy As String
    changedBy = mAuthorizer.DemandAuthorized(session)
    SaveCustomerProductPrice = mDataStore.SaveCustomerProductPrice(price, changedBy, changeReason)
End Function
