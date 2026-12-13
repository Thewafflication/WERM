VERSION 5.00
Begin VB.Form frmProductSearch
   BorderStyle     =   3  'Fixed Dialog
   Caption         =   "Find product by PLU"
   ClientHeight    =   7290
   ClientLeft      =   120
   ClientTop       =   465
   ClientWidth     =   9600
   LinkTopic       =   "Form1"
   MaxButton       =   0
   MinButton       =   0
   ShowInTaskbar   =   0  'False
   StartUpPosition =   2  'CenterScreen
   Begin VB.Label lblSearchMessage
      Caption         =   "Search by part of a PLU or product description."
      Height          =   375
      Left            =   240
      TabIndex        =   5
      Top             =   6255
      Width           =   9000
   End
   Begin VB.CommandButton cmdCancel
      Cancel          =   -1  'True
      Caption         =   "Cancel"
      Height          =   495
      Left            =   7920
      TabIndex        =   4
      Top             =   6660
      Width           =   1455
   End
   Begin VB.CommandButton cmdSelect
      Caption         =   "Select product"
      Height          =   495
      Left            =   6240
      TabIndex        =   3
      Top             =   6660
      Width           =   1575
   End
   Begin VB.ListBox lstProducts
      Height          =   4530
      Left            =   240
      TabIndex        =   2
      Top             =   1560
      Width           =   9000
   End
   Begin VB.CommandButton cmdSearch
      Default         =   -1  'True
      Caption         =   "Search"
      Height          =   375
      Left            =   7800
      TabIndex        =   1
      Top             =   855
      Width           =   1455
   End
   Begin VB.TextBox txtProductSearch
      Height          =   375
      Left            =   1920
      TabIndex        =   0
      Top             =   855
      Width           =   5655
   End
   Begin VB.Label lblProductSearch
      Caption         =   "PLU or description:"
      Height          =   375
      Left            =   240
      TabIndex        =   6
      Top             =   855
      Width           =   1575
   End
End
Attribute VB_Name = "frmProductSearch"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False
Option Explicit

Private Const cMaxListResults As Long = 100

Private mActivated As Boolean
Private mProducts As Collection
Private mServices As CServices

Public SelectedPlu As String

Private Sub Form_Load()
    Set mProducts = New Collection
    SelectedPlu = ""
End Sub

Public Sub Prepare(ByVal services As CServices, ByVal initialTerm As String)
    Set mServices = services
    txtProductSearch.Text = initialTerm
    SelectedPlu = ""
    Set mProducts = New Collection
    lstProducts.Clear
    lblSearchMessage.Caption = "Search by part of a PLU or product description."
    If Len(Trim$(initialTerm)) > 0 Then RunSearch
End Sub

Private Sub Form_Activate()
    If Not mActivated Then
        mActivated = True
        txtProductSearch.SetFocus
    End If
End Sub

Private Sub cmdSearch_Click()
    RunSearch
End Sub

Private Sub cmdSelect_Click()
    SelectProduct
End Sub

Private Sub lstProducts_DblClick()
    SelectProduct
End Sub

Private Sub cmdCancel_Click()
    SelectedPlu = ""
    Me.Hide
End Sub

Private Sub Form_QueryUnload(Cancel As Integer, UnloadMode As Integer)
    If UnloadMode = vbFormControlMenu Then
        Cancel = True
        SelectedPlu = ""
        Me.Hide
    End If
End Sub

Private Sub RunSearch()
    Dim product As CProduct, index As Long
    lstProducts.Clear
    Set mProducts = New Collection
    If Len(Trim$(txtProductSearch.Text)) = 0 Then
        lblSearchMessage.Caption = "Enter part of a PLU or product description."
        txtProductSearch.SetFocus
        Exit Sub
    End If
    On Error GoTo failed
    Set mProducts = mServices.MaintenanceService.SearchProducts(txtProductSearch.Text)
    For Each product In mProducts
        index = index + 1
        If index > cMaxListResults Then Exit For
        lstProducts.AddItem product.Plu & " - " & product.Description
    Next
    If mProducts.Count = 0 Then
        lblSearchMessage.Caption = "No active products match your search."
    ElseIf mProducts.Count > cMaxListResults Then
        lblSearchMessage.Caption = "Showing the first 100 matches. Refine the search to see more."
    ElseIf mProducts.Count = 1 Then
        lstProducts.ListIndex = 0
        lblSearchMessage.Caption = "One match found. Select it or refine the search."
    Else
        lblSearchMessage.Caption = "Select a product from the list."
    End If
    Exit Sub
failed:
    Set mProducts = New Collection
    lstProducts.Clear
    lblSearchMessage.Caption = "Product search failed: " & Err.Description
End Sub

Private Sub SelectProduct()
    Dim product As CProduct, selectedIndex As Long
    selectedIndex = lstProducts.ListIndex
    If selectedIndex < 0 Then
        lblSearchMessage.Caption = "Select a product from the list first."
        Exit Sub
    End If
    If selectedIndex >= cMaxListResults Or selectedIndex >= mProducts.Count Then
        lblSearchMessage.Caption = "The selected search result is no longer available. Search again."
        Exit Sub
    End If
    Set product = mProducts.Item(selectedIndex + 1)
    SelectedPlu = product.Plu
    Me.Hide
End Sub
