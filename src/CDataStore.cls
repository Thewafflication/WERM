VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CDataStore"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' Products, customers, customer prices and their append-only audit history in
' SQLite through ADO and ODBC (Werm.Data.OdbcWermDataStore). Every write and
' its audit event commit together or not at all.
Option Explicit

Private mDatabase As CDatabase

Public Sub Init(ByVal database As CDatabase)
    If database Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'connectionFactory')"
    Set mDatabase = database
End Sub

' ----- Reads -------------------------------------------------------------------

Public Function GetProduct(ByVal plu As Variant) As CProduct
    Dim connection As Object, normalized As String
    normalized = RequiredText(plu, "plu")
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    Set GetProduct = LoadProduct(connection, normalized)
    mDatabase.CloseConnection connection
    Exit Function
failed:
    Rethrow connection
End Function

Public Function SearchProducts(ByVal searchText As String) As Collection
    Dim connection As Object, rows As Object, products As Collection, product As CProduct
    Dim normalized As String, pattern As String
    normalized = RequiredText(searchText, "searchText")
    pattern = "%" & normalized & "%"
    Set products = New Collection
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    Set rows = mDatabase.ExecuteReader(connection, _
        "SELECT PLU, Description, IngredientsStatement, SafeHandlingRequired, IsActive FROM Product " & _
        "WHERE IsActive = 1 AND (PLU LIKE ? OR Description LIKE ?) ORDER BY PLU LIMIT 101", pattern, pattern)
    Do While Not rows.EOF
        Set product = New CProduct
        product.Init rows.Fields(0).Value, rows.Fields(1).Value, rows.Fields(2).Value, _
            CDbl(rows.Fields(3).Value) <> 0, CDbl(rows.Fields(4).Value) <> 0
        products.Add product
        rows.MoveNext
    Loop
    rows.Close
    mDatabase.CloseConnection connection
    Set SearchProducts = products
    Exit Function
failed:
    Rethrow connection
End Function

Public Function GetCustomer(ByVal customerId As Double) As CCustomer
    Dim connection As Object, rows As Object, customer As CCustomer
    If customerId <= 0 Then
        RaiseWerm WERM_ERR_ARGUMENT, "Specified argument was out of the range of valid values. (Parameter 'customerId')"
    End If
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    Set rows = mDatabase.ExecuteReader(connection, _
        "SELECT CustomerId, CustomerCode, CustomerName, IsActive FROM Customer WHERE CustomerId = ?", customerId)
    If Not rows.EOF Then
        Set customer = New CCustomer
        customer.Init CDbl(rows.Fields(0).Value), rows.Fields(1).Value, rows.Fields(2).Value, CDbl(rows.Fields(3).Value) <> 0
    End If
    rows.Close
    mDatabase.CloseConnection connection
    Set GetCustomer = customer
    Exit Function
failed:
    Rethrow connection
End Function

Public Function GetCustomerProductPrice(ByVal customerId As Double, ByVal productPlu As Variant, ByVal priceType As Variant) As CCustomerPrice
    Dim connection As Object, plu As String, kind As String
    plu = RequiredText(productPlu, "productPlu")
    kind = RequiredText(priceType, "priceType")
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    Set GetCustomerProductPrice = LoadPrice(connection, customerId, plu, kind)
    mDatabase.CloseConnection connection
    Exit Function
failed:
    Rethrow connection
End Function

' The audit events of a product, oldest revision first (a Collection of CAuditEvent).
Public Function GetProductAuditHistory(ByVal plu As Variant) As Collection
    Dim connection As Object, rows As Object, events As Collection, auditEvent As CAuditEvent
    Dim normalized As String
    normalized = RequiredText(plu, "plu")
    Set events = New Collection
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    Set rows = mDatabase.ExecuteReader(connection, _
        "SELECT AuditEventId, ProductPLU, ParentAuditEventId, RevisionNumber, ChangeType, ChangedAtUtc, ChangedBy, ChangeReason " & _
        "FROM ProductAuditEvent WHERE ProductPLU = ? ORDER BY RevisionNumber", normalized)
    Do While Not rows.EOF
        Set auditEvent = New CAuditEvent
        auditEvent.AuditEventId = CDbl(rows.Fields(0).Value)
        auditEvent.ProductPlu = CStr(rows.Fields(1).Value)
        If IsNull(rows.Fields(2).Value) Then
            auditEvent.ParentAuditEventId = Null
        Else
            auditEvent.ParentAuditEventId = CDbl(rows.Fields(2).Value)
        End If
        auditEvent.RevisionNumber = CLng(rows.Fields(3).Value)
        auditEvent.ChangeType = CStr(rows.Fields(4).Value)
        Select Case auditEvent.ChangeType
            Case "Create", "Update", "Deactivate", "Restore"
            Case Else
                RaiseWerm WERM_ERR_DATA, "Unknown audit change type: " & auditEvent.ChangeType
        End Select
        auditEvent.ChangedAtUtc = ParseUtc(CStr(rows.Fields(5).Value))
        auditEvent.ChangedBy = CStr(rows.Fields(6).Value)
        auditEvent.ChangeReason = rows.Fields(7).Value
        events.Add auditEvent
        rows.MoveNext
    Loop
    rows.Close
    For Each auditEvent In events
        LoadAuditChanges connection, auditEvent
    Next
    mDatabase.CloseConnection connection
    Set GetProductAuditHistory = events
    Exit Function
failed:
    Rethrow connection
End Function

' ----- Writes ------------------------------------------------------------------

' Inserts or updates a product with its audit event; False when nothing changed.
Public Function SaveProduct(ByVal product As CProduct, ByVal changedBy As Variant, ByVal changeReason As Variant) As Boolean
    Dim operatorName As String, now As String, connection As Object, existing As CProduct, changes As Collection
    If product Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'product')"
    operatorName = RequiredText(changedBy, "changedBy")
    now = FormatUtc(UtcNow())
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    connection.BeginTrans
    On Error GoTo rollback
    Set existing = LoadProduct(connection, product.Plu)
    Set changes = BuildProductChanges(existing, product)
    If changes.Count = 0 Then
        connection.CommitTrans
        mDatabase.CloseConnection connection
        Exit Function
    End If
    If existing Is Nothing Then
        RequireSingleRow mDatabase.ExecuteNonQuery(connection, _
            "INSERT INTO Product (PLU, Description, IngredientsStatement, SafeHandlingRequired, IsActive, CreatedUtc, ModifiedUtc) " & _
            "VALUES (?, ?, ?, ?, ?, ?, ?)", product.Plu, product.Description, product.IngredientsStatement, _
            product.SafeHandlingRequired, product.IsActive, now, now), "Product insert"
        AppendAuditEvent connection, product.Plu, "Create", now, operatorName, changeReason, changes
    Else
        RequireSingleRow mDatabase.ExecuteNonQuery(connection, _
            "UPDATE Product SET Description = ?, IngredientsStatement = ?, SafeHandlingRequired = ?, IsActive = ?, ModifiedUtc = ? WHERE PLU = ?", _
            product.Description, product.IngredientsStatement, product.SafeHandlingRequired, product.IsActive, now, product.Plu), "Product update"
        AppendAuditEvent connection, product.Plu, SelectChangeType(existing.IsActive, product.IsActive), now, operatorName, changeReason, changes
    End If
    connection.CommitTrans
    mDatabase.CloseConnection connection
    SaveProduct = True
    Exit Function
rollback:
    RollbackAndRethrow connection
failed:
    Rethrow connection
End Function

' Inserts (CustomerId 0) or updates a customer; returns its CustomerId.
Public Function SaveCustomer(ByVal customer As CCustomer) As Double
    Dim now As String, connection As Object, customerId As Double
    If customer Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'customer')"
    now = FormatUtc(UtcNow())
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    connection.BeginTrans
    On Error GoTo rollback
    customerId = customer.CustomerId
    If customerId = 0 Then
        RequireSingleRow mDatabase.ExecuteNonQuery(connection, _
            "INSERT INTO Customer (CustomerCode, CustomerName, IsActive, CreatedUtc, ModifiedUtc) VALUES (?, ?, ?, ?, ?)", _
            customer.CustomerCode, customer.CustomerName, customer.IsActive, now, now), "Customer insert"
        customerId = LastInsertRowId(connection)
    Else
        RequireSingleRow mDatabase.ExecuteNonQuery(connection, _
            "UPDATE Customer SET CustomerCode = ?, CustomerName = ?, IsActive = ?, ModifiedUtc = ? WHERE CustomerId = ?", _
            customer.CustomerCode, customer.CustomerName, customer.IsActive, now, customerId), "Customer update"
    End If
    connection.CommitTrans
    mDatabase.CloseConnection connection
    SaveCustomer = customerId
    Exit Function
rollback:
    RollbackAndRethrow connection
failed:
    Rethrow connection
End Function

' Inserts or updates a customer price with an audit event on its product;
' False when nothing changed.
Public Function SaveCustomerProductPrice(ByVal price As CCustomerPrice, ByVal changedBy As Variant, ByVal changeReason As Variant) As Boolean
    Dim operatorName As String, now As String, connection As Object, existing As CCustomerPrice, changes As Collection
    If price Is Nothing Then RaiseWerm WERM_ERR_ARGUMENT, "Value cannot be null. (Parameter 'price')"
    operatorName = RequiredText(changedBy, "changedBy")
    now = FormatUtc(UtcNow())
    Set connection = mDatabase.OpenConnection()
    On Error GoTo failed
    connection.BeginTrans
    On Error GoTo rollback
    Set existing = LoadPrice(connection, price.CustomerId, price.ProductPlu, price.PriceType)
    Set changes = BuildPriceChanges(existing, price)
    If changes.Count = 0 Then
        connection.CommitTrans
        mDatabase.CloseConnection connection
        Exit Function
    End If
    If existing Is Nothing Then
        RequireSingleRow mDatabase.ExecuteNonQuery(connection, _
            "INSERT INTO CustomerProductPrice (CustomerId, ProductPLU, PriceType, AmountMinorUnits, CurrencyCode, " & _
            "PriceBasis, IsActive, CreatedUtc, ModifiedUtc) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)", _
            price.CustomerId, price.ProductPlu, price.PriceType, price.AmountMinorUnits, price.CurrencyCode, _
            price.PriceBasis, price.IsActive, now, now), "Customer-product price insert"
        ' A new price is an update of its product's label data.
        AppendAuditEvent connection, price.ProductPlu, "Update", now, operatorName, changeReason, changes
    Else
        RequireSingleRow mDatabase.ExecuteNonQuery(connection, _
            "UPDATE CustomerProductPrice SET AmountMinorUnits = ?, CurrencyCode = ?, PriceBasis = ?, IsActive = ?, ModifiedUtc = ? " & _
            "WHERE CustomerId = ? AND ProductPLU = ? AND PriceType = ?", _
            price.AmountMinorUnits, price.CurrencyCode, price.PriceBasis, price.IsActive, now, _
            price.CustomerId, price.ProductPlu, price.PriceType), "Customer-product price update"
        AppendAuditEvent connection, price.ProductPlu, SelectChangeType(existing.IsActive, price.IsActive), now, operatorName, changeReason, changes
    End If
    connection.CommitTrans
    mDatabase.CloseConnection connection
    SaveCustomerProductPrice = True
    Exit Function
rollback:
    RollbackAndRethrow connection
failed:
    Rethrow connection
End Function

' ----- Helpers -----------------------------------------------------------------

Private Function LoadProduct(ByVal connection As Object, ByVal plu As String) As CProduct
    Dim rows As Object, product As CProduct
    Set rows = mDatabase.ExecuteReader(connection, _
        "SELECT PLU, Description, IngredientsStatement, SafeHandlingRequired, IsActive FROM Product WHERE PLU = ?", plu)
    If Not rows.EOF Then
        Set product = New CProduct
        product.Init rows.Fields(0).Value, rows.Fields(1).Value, rows.Fields(2).Value, _
            CDbl(rows.Fields(3).Value) <> 0, CDbl(rows.Fields(4).Value) <> 0
    End If
    rows.Close
    Set LoadProduct = product
End Function

Private Function LoadPrice(ByVal connection As Object, ByVal customerId As Double, ByVal plu As String, ByVal priceType As String) As CCustomerPrice
    Dim rows As Object, price As CCustomerPrice
    Set rows = mDatabase.ExecuteReader(connection, _
        "SELECT CustomerId, ProductPLU, PriceType, AmountMinorUnits, CurrencyCode, PriceBasis, IsActive FROM CustomerProductPrice " & _
        "WHERE CustomerId = ? AND ProductPLU = ? AND PriceType = ?", customerId, plu, priceType)
    If Not rows.EOF Then
        Set price = New CCustomerPrice
        price.Init CDbl(rows.Fields(0).Value), rows.Fields(1).Value, rows.Fields(2).Value, CDbl(rows.Fields(3).Value), _
            rows.Fields(4).Value, rows.Fields(5).Value, CDbl(rows.Fields(6).Value) <> 0
    End If
    rows.Close
    Set LoadPrice = price
End Function

Private Sub LoadAuditChanges(ByVal connection As Object, ByVal auditEvent As CAuditEvent)
    Dim rows As Object, change As CAuditChange
    Set rows = mDatabase.ExecuteReader(connection, _
        "SELECT ChangeSequence, EntityType, EntityKey, FieldName, OldValue, NewValue FROM ProductAuditChange " & _
        "WHERE AuditEventId = ? ORDER BY ChangeSequence", auditEvent.AuditEventId)
    Do While Not rows.EOF
        Set change = New CAuditChange
        change.Sequence = CLng(rows.Fields(0).Value)
        change.EntityType = CStr(rows.Fields(1).Value)
        change.EntityKey = CStr(rows.Fields(2).Value)
        change.FieldName = CStr(rows.Fields(3).Value)
        change.OldValue = rows.Fields(4).Value
        change.NewValue = rows.Fields(5).Value
        auditEvent.Changes.Add change
        rows.MoveNext
    Loop
    rows.Close
End Sub

Private Function BuildProductChanges(ByVal existing As CProduct, ByVal desired As CProduct) As Collection
    Dim changes As New Collection, key As String
    key = desired.Plu
    If existing Is Nothing Then
        AddChange changes, "Product", key, "PLU", Null, desired.Plu
        AddChange changes, "Product", key, "Description", Null, desired.Description
        AddChange changes, "Product", key, "IngredientsStatement", Null, desired.IngredientsStatement
        AddChange changes, "Product", key, "SafeHandlingRequired", Null, BooleanText(desired.SafeHandlingRequired)
        AddChange changes, "Product", key, "IsActive", Null, BooleanText(desired.IsActive)
    Else
        AddChange changes, "Product", key, "PLU", existing.Plu, desired.Plu
        AddChange changes, "Product", key, "Description", existing.Description, desired.Description
        AddChange changes, "Product", key, "IngredientsStatement", existing.IngredientsStatement, desired.IngredientsStatement
        AddChange changes, "Product", key, "SafeHandlingRequired", BooleanText(existing.SafeHandlingRequired), BooleanText(desired.SafeHandlingRequired)
        AddChange changes, "Product", key, "IsActive", BooleanText(existing.IsActive), BooleanText(desired.IsActive)
    End If
    Set BuildProductChanges = changes
End Function

Private Function BuildPriceChanges(ByVal existing As CCustomerPrice, ByVal desired As CCustomerPrice) As Collection
    Dim changes As New Collection, key As String
    key = PriceEntityKey(desired)
    If existing Is Nothing Then
        AddChange changes, "CustomerProductPrice", key, "CustomerId", Null, CStr(desired.CustomerId)
        AddChange changes, "CustomerProductPrice", key, "ProductPLU", Null, desired.ProductPlu
        AddChange changes, "CustomerProductPrice", key, "PriceType", Null, desired.PriceType
        AddChange changes, "CustomerProductPrice", key, "AmountMinorUnits", Null, CStr(desired.AmountMinorUnits)
        AddChange changes, "CustomerProductPrice", key, "CurrencyCode", Null, desired.CurrencyCode
        AddChange changes, "CustomerProductPrice", key, "PriceBasis", Null, desired.PriceBasis
        AddChange changes, "CustomerProductPrice", key, "IsActive", Null, BooleanText(desired.IsActive)
    Else
        AddChange changes, "CustomerProductPrice", key, "CustomerId", CStr(existing.CustomerId), CStr(desired.CustomerId)
        AddChange changes, "CustomerProductPrice", key, "ProductPLU", existing.ProductPlu, desired.ProductPlu
        AddChange changes, "CustomerProductPrice", key, "PriceType", existing.PriceType, desired.PriceType
        AddChange changes, "CustomerProductPrice", key, "AmountMinorUnits", CStr(existing.AmountMinorUnits), CStr(desired.AmountMinorUnits)
        AddChange changes, "CustomerProductPrice", key, "CurrencyCode", existing.CurrencyCode, desired.CurrencyCode
        AddChange changes, "CustomerProductPrice", key, "PriceBasis", existing.PriceBasis, desired.PriceBasis
        AddChange changes, "CustomerProductPrice", key, "IsActive", BooleanText(existing.IsActive), BooleanText(desired.IsActive)
    End If
    Set BuildPriceChanges = changes
End Function

' customerId:base64(utf8 PLU):base64(utf8 price type), as the C# application keys it.
Private Function PriceEntityKey(ByVal price As CCustomerPrice) As String
    PriceEntityKey = CStr(price.CustomerId) & ":" & Base64Encode(Utf8Bytes(price.ProductPlu)) & ":" & _
        Base64Encode(Utf8Bytes(price.PriceType))
End Function

Private Sub AddChange(ByVal changes As Collection, ByVal entityType As String, ByVal entityKey As String, _
                      ByVal fieldName As String, ByVal oldValue As Variant, ByVal newValue As Variant)
    Dim change As CAuditChange
    If SameText(oldValue, newValue) Then Exit Sub
    Set change = New CAuditChange
    change.Sequence = changes.Count + 1
    change.EntityType = entityType
    change.EntityKey = entityKey
    change.FieldName = fieldName
    change.OldValue = oldValue
    change.NewValue = newValue
    changes.Add change
End Sub

Private Function SelectChangeType(ByVal existingIsActive As Boolean, ByVal desiredIsActive As Boolean) As String
    If existingIsActive And Not desiredIsActive Then
        SelectChangeType = "Deactivate"
    ElseIf Not existingIsActive And desiredIsActive Then
        SelectChangeType = "Restore"
    Else
        SelectChangeType = "Update"
    End If
End Function

Private Sub AppendAuditEvent(ByVal connection As Object, ByVal productPlu As String, ByVal changeType As String, _
                             ByVal changedAtUtc As String, ByVal changedBy As String, ByVal changeReason As Variant, _
                             ByVal changes As Collection)
    Dim rows As Object, parentEventId As Variant, revisionNumber As Long, auditEventId As Double
    Dim change As CAuditChange
    parentEventId = Null
    revisionNumber = 1
    Set rows = mDatabase.ExecuteReader(connection, _
        "SELECT AuditEventId, RevisionNumber FROM ProductAuditEvent WHERE ProductPLU = ? ORDER BY RevisionNumber DESC LIMIT 1", productPlu)
    If Not rows.EOF Then
        parentEventId = CDbl(rows.Fields(0).Value)
        revisionNumber = CLng(rows.Fields(1).Value) + 1
    End If
    rows.Close
    RequireSingleRow mDatabase.ExecuteNonQuery(connection, _
        "INSERT INTO ProductAuditEvent (ProductPLU, ParentAuditEventId, RevisionNumber, ChangeType, ChangedAtUtc, ChangedBy, ChangeReason) " & _
        "VALUES (?, ?, ?, ?, ?, ?, ?)", productPlu, parentEventId, revisionNumber, changeType, changedAtUtc, changedBy, _
        OptionalReason(changeReason)), "Audit-event insert"
    auditEventId = LastInsertRowId(connection)
    For Each change In changes
        RequireSingleRow mDatabase.ExecuteNonQuery(connection, _
            "INSERT INTO ProductAuditChange (AuditEventId, ChangeSequence, EntityType, EntityKey, FieldName, OldValue, NewValue) " & _
            "VALUES (?, ?, ?, ?, ?, ?, ?)", auditEventId, change.Sequence, change.EntityType, change.EntityKey, change.FieldName, _
            change.OldValue, change.NewValue), "Audit-change insert"
    Next
End Sub

' The reason as given (Null for none), like the C# SqlCommandBuilder.Text.
Private Function OptionalReason(ByVal reason As Variant) As Variant
    If IsEmpty(reason) Then
        OptionalReason = Null
    ElseIf IsNull(reason) Then
        OptionalReason = Null
    Else
        OptionalReason = CStr(reason)
    End If
End Function

Private Function LastInsertRowId(ByVal connection As Object) As Double
    LastInsertRowId = CDbl(mDatabase.ExecuteScalar(connection, "SELECT last_insert_rowid()"))
End Function

Private Sub RequireSingleRow(ByVal affectedRows As Long, ByVal operation As String)
    If affectedRows <> 1 Then
        RaiseWerm WERM_ERR_DATA, operation & " affected " & CStr(affectedRows) & " rows instead of one."
    End If
End Sub

' Rolls back the open transaction, closes the connection and raises the
' original error again (the write or audit failure stays authoritative).
Private Sub RollbackAndRethrow(ByVal connection As Object)
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    On Error Resume Next
    connection.RollbackTrans
    mDatabase.CloseConnection connection
    On Error GoTo 0
    Err.Raise number, source, description
End Sub

Private Sub Rethrow(ByVal connection As Object)
    Dim number As Long, source As String, description As String
    number = Err.Number: source = Err.Source: description = Err.Description
    On Error Resume Next
    mDatabase.CloseConnection connection
    On Error GoTo 0
    Err.Raise number, source, description
End Sub
