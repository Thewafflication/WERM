VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
  Persistable = 0  'NotPersistable
  DataBindingBehavior = 0  'vbNone
  DataSourceBehavior  = 0  'vbNone
  MTSTransactionMode  = 0  'NotAnMTSObject
END
Attribute VB_Name = "CProduct"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
' A product: PLU, description, ingredients, safe-handling flag and state
' (Werm.Core.Domain.Product).
Option Explicit

Private mPlu As String
Private mDescription As String
Private mIngredientsStatement As Variant
Private mSafeHandlingRequired As Boolean
Private mIsActive As Boolean

Public Sub Init(ByVal plu As Variant, ByVal description As Variant, ByVal ingredientsStatement As Variant, _
                ByVal safeHandlingRequired As Boolean, ByVal isActive As Boolean)
    mPlu = RequiredText(plu, "plu")
    mDescription = RequiredText(description, "description")
    mIngredientsStatement = OptionalText(ingredientsStatement)
    mSafeHandlingRequired = safeHandlingRequired
    mIsActive = isActive
End Sub

Public Property Get Plu() As String
    Plu = mPlu
End Property

Public Property Get Description() As String
    Description = mDescription
End Property

' Null when absent.
Public Property Get IngredientsStatement() As Variant
    IngredientsStatement = mIngredientsStatement
End Property

Public Property Get SafeHandlingRequired() As Boolean
    SafeHandlingRequired = mSafeHandlingRequired
End Property

Public Property Get IsActive() As Boolean
    IsActive = mIsActive
End Property
