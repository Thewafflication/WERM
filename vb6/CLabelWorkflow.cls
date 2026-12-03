VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CLabelWorkflow"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' Looks up an active product, customer and price and prints their label
' (Werm.Core.Printing.LabelWorkflowService).
Option Explicit

Private mDataStore As Object        ' CDataStore or a test double
Private mDocumentFactory As Object  ' CWordDocumentFactory or a test double

Public Sub Init(ByVal dataStore As Object, ByVal documentFactory As Object)
    If dataStore Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'dataStore')"
    If documentFactory Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'printService')"
    Set mDataStore = dataStore
    Set mDocumentFactory = documentFactory
End Sub

' The label fields of the selected record (the active-record checks of PrintLabel).
Public Function ResolveLabelFields(ByVal productPlu As String, ByVal customerId As Double, ByVal priceType As String) As Collection
    Dim product As CProduct, customer As CCustomer, price As CCustomerPrice
    Set product = mDataStore.GetProduct(productPlu)
    If product Is Nothing Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The selected active product was not found."
    ElseIf Not product.IsActive Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The selected active product was not found."
    End If
    Set customer = mDataStore.GetCustomer(customerId)
    If customer Is Nothing Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The selected active customer was not found."
    ElseIf Not customer.IsActive Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The selected active customer was not found."
    End If
    Set price = mDataStore.GetCustomerProductPrice(customerId, product.Plu, priceType)
    If price Is Nothing Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The selected active customer price was not found."
    ElseIf Not price.IsActive Then
        RaiseWerm WERM_ERR_INVALID_OPERATION, "The selected active customer price was not found."
    End If
    Set ResolveLabelFields = MapLabelFields(product, customer, price)
End Function

Public Sub PrintLabel(ByVal productPlu As String, ByVal customerId As Double, ByVal priceType As String, _
                      ByVal templatePath As String, ByVal printerName As String, ByVal copies As Long)
    PrintLabelJob mDocumentFactory, templatePath, printerName, copies, _
        ResolveLabelFields(productPlu, customerId, priceType)
End Sub
