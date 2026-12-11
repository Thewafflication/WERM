Attribute VB_Name = "modLabel"
' The label field contract (Werm.Core.Printing.LabelFieldNames and
' LabelFieldMapper): the nine content-control tags a Word template must hold
' and the text WERM writes into each.
Option Explicit

Public Const FIELD_PRODUCT_PLU As String = "WERM.Product.PLU"
Public Const FIELD_PRODUCT_DESCRIPTION As String = "WERM.Product.Description"
Public Const FIELD_INGREDIENTS_STATEMENT As String = "WERM.Product.IngredientsStatement"
Public Const FIELD_SAFE_HANDLING_REQUIRED As String = "WERM.Product.SafeHandlingRequired"
Public Const FIELD_CUSTOMER_CODE As String = "WERM.Customer.Code"
Public Const FIELD_CUSTOMER_NAME As String = "WERM.Customer.Name"
Public Const FIELD_PRICE_AMOUNT As String = "WERM.Price.Amount"
Public Const FIELD_PRICE_TYPE As String = "WERM.Price.Type"
Public Const FIELD_PRICE_BASIS As String = "WERM.Price.Basis"

' The required tags, in contract order.
Public Function RequiredFieldNames() As Variant
    RequiredFieldNames = Array(FIELD_PRODUCT_PLU, FIELD_PRODUCT_DESCRIPTION, FIELD_INGREDIENTS_STATEMENT, _
        FIELD_SAFE_HANDLING_REQUIRED, FIELD_CUSTOMER_CODE, FIELD_CUSTOMER_NAME, FIELD_PRICE_AMOUNT, _
        FIELD_PRICE_TYPE, FIELD_PRICE_BASIS)
End Function

' The label values of one product, customer and price: a Collection of the
' field texts keyed by tag, holding every required tag.
Public Function MapLabelFields(ByVal product As CProduct, ByVal customer As CCustomer, ByVal price As CCustomerPrice) As Collection
    Dim fields As New Collection
    If product Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'product')"
    If customer Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'customer')"
    If price Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'price')"
    If customer.CustomerId <> price.CustomerId Or StrComp(product.Plu, price.ProductPlu, vbBinaryCompare) <> 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "The selected product, customer, and price do not describe one label record."
    End If
    fields.Add product.Plu, FIELD_PRODUCT_PLU
    fields.Add product.Description, FIELD_PRODUCT_DESCRIPTION
    fields.Add TextOrEmpty(product.IngredientsStatement), FIELD_INGREDIENTS_STATEMENT
    fields.Add IIf(product.SafeHandlingRequired, "YES", "NO"), FIELD_SAFE_HANDLING_REQUIRED
    fields.Add customer.CustomerCode, FIELD_CUSTOMER_CODE
    fields.Add customer.CustomerName, FIELD_CUSTOMER_NAME
    fields.Add FormatPrice(price), FIELD_PRICE_AMOUNT
    fields.Add price.PriceType, FIELD_PRICE_TYPE
    fields.Add TextOrEmpty(price.PriceBasis), FIELD_PRICE_BASIS
    Set MapLabelFields = fields
End Function

' USD as en-US currency ("$12.99"); other currencies as "12.99 CAD".
Public Function FormatPrice(ByVal price As CCustomerPrice) As String
    If StrComp(price.CurrencyCode, "USD", vbBinaryCompare) = 0 Then
        FormatPrice = FormatUsd(price.AmountMinorUnits)
    Else
        FormatPrice = FormatMinorUnits(price.AmountMinorUnits) & " " & price.CurrencyCode
    End If
End Function

Public Function ContainsText(ByVal names As Collection, ByVal name As String) As Boolean
    Dim candidate As Variant
    For Each candidate In names
        If StrComp(CStr(candidate), name, vbBinaryCompare) = 0 Then
            ContainsText = True
            Exit Function
        End If
    Next
End Function

' Validates a print job and sends it through a document factory
' (Werm.Core.Printing.LabelPrintJob and WordLabelPrintService). The factory is
' a CWordDocumentFactory or a test double: CreateFromTemplate(path) gives a
' document with AvailableFieldNames (a Collection), SetField, PrintOut and
' Dispose. The document is always disposed, and a template missing a required
' tag is rejected before any field is written.
Public Sub PrintLabelJob(ByVal factory As Object, ByVal templatePath As String, ByVal printerName As String, _
                         ByVal copies As Long, ByVal fields As Collection)
    Dim document As Object, name As Variant, available As Collection
    If Len(Trim$(templatePath)) = 0 Then RaiseWerm WERM_ERR_ARGUMENT, "A Word template path is required. (Parameter 'templatePath')"
    If Len(Trim$(printerName)) = 0 Then RaiseWerm WERM_ERR_ARGUMENT, "A printer name is required. (Parameter 'printerName')"
    If copies <= 0 Or copies > 100 Then RaiseWerm WERM_ERR_ARGUMENT, "Specified argument was out of the range of valid values. (Parameter 'copies')"
    If fields Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'fieldValues')"

    Set document = factory.CreateFromTemplate(templatePath)
    On Error GoTo failed
    Set available = document.AvailableFieldNames
    For Each name In RequiredFieldNames()
        If Not ContainsText(available, CStr(name)) Then
            RaiseWerm WERM_ERR_TEMPLATE, "The Word template is missing required content-control tag '" & name & "'."
        End If
    Next
    For Each name In RequiredFieldNames()
        document.SetField CStr(name), CStr(fields.Item(CStr(name)))
    Next
    document.PrintOut printerName, copies
    document.Dispose
    Exit Sub
failed:
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    On Error Resume Next
    document.Dispose
    On Error GoTo 0
    Err.Raise number, source, description
End Sub
