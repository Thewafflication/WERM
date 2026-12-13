Attribute VB_Name = "modTests"
' WERM's automated controlled tests (TC-0001 to TC-0024, TC-0029, TC-0030),
' run against real SQLite databases through ODBC and ADO.
' tools\Run-WermTests.ps1 registers a per-user DSN for the SQLite ODBC driver
' and runs this program; set WERM_TEST_ODBC_DSN (or WERM_TEST_ODBC_DRIVER) to
' run it by hand. WERM_TEST_XML names the XML result file (the format of
' docs\tests\automated-test-execution-contract.md), and WERM_TEST_WORD=1 adds
' a Word automation check, which starts Microsoft Word.
Option Explicit

Private mCurrent As String
Private mPassed As Long
Private mFailed As Long
Private mSkipped As Long
Private mCaseFailed As Boolean
Private mCaseMessages As String
Private mWorkDirectory As String
Private mDatabaseCount As Long
Private mXmlCases As String
Private mXmlCount As Long
Private mXmlFailures As Long

Sub Main()
    mWorkDirectory = Environ$("TEMP") & "\werm-tests-" & NewIdentifier()
    CreateDirectories mWorkDirectory
    Out "WERM " & WERM_VERSION & " controlled tests"

    RunCase "TC-0001", "REQ-0001", "WFC VB6 build target", 1
    RunCase "TC-0002", "REQ-0001", "Application identity is available to the desktop shell", 2
    RunCase "TC-0003", "ADR-0014", "Explicit process architecture", 3
    RunCase "TC-0004", "REQ-0007,REQ-0008", "Product identity and description validation", 4
    RunCase "TC-0005", "REQ-0009,REQ-0010", "Product label facts are preserved", 5
    RunCase "TC-0006", "REQ-0011", "Customer-specific price identity and amount validation", 6
    RunCase "TC-0007", "REQ-0002,REQ-0007,REQ-0008,REQ-0009,REQ-0010,REQ-0011,REQ-0015", "Initial SQLite migration contract", 7
    RunCase "TC-0008", "REQ-0019,REQ-0020", "Database installer safe connection failure", 8
    RunCase "TC-0009", "REQ-0012", "Maintenance password verifier", 9
    RunCase "TC-0010", "REQ-0012", "Password-gated maintenance session", 10
    RunCase "TC-0011", "REQ-0012", "Failed authentication throttling", 11
    RunCase "TC-0012", "REQ-0002,REQ-0019", "ODBC connection-string contract", 12
    RunCase "TC-0013", "REQ-0013,REQ-0014,REQ-0019", "Atomic product creation and audit", 13
    RunCase "TC-0014", "REQ-0013,REQ-0019", "Audit failure rolls back product change", 14
    RunCase "TC-0015", "REQ-0011,REQ-0013,REQ-0014,REQ-0019", "Customer-price audit lineage", 15
    RunCase "TC-0016", "REQ-0012,REQ-0016,REQ-0017,REQ-0018", "Application write authorization boundary", 16
    RunCase "TC-0017", "REQ-0015", "Append-only audit schema protection", 17
    RunCase "TC-0018", "REQ-0012,REQ-0019", "ODBC credential persistence mapping", 18
    RunCase "TC-0019", "REQ-0017,REQ-0019", "ODBC customer insertion", 19
    RunCase "TC-0020", "REQ-0003,REQ-0004", "Product customer and price label-field mapping", 20
    RunCase "TC-0021", "REQ-0004,REQ-0005", "Tagged Word template population and direct print arguments", 21
    RunCase "TC-0022", "REQ-0004", "Missing required Word content-control tag rejection", 22
    RunCase "TC-0023", "REQ-0003,REQ-0005", "Selected label record retrieval workflow", 23
    RunCase "TC-0024", "REQ-0005", "Word document cleanup after print failure", 24
    RunCase "TC-0029", "REQ-0022,ADR-0013", "Per-user database settings persistence", 29
    RunCase "TC-0030", "ADR-0013,REQ-0020,REQ-0022", "Application database creation service", 30
    ' A supplementary check, not a controlled case: it needs Microsoft Word.
    RunCase "", "", "Word template fill through Word automation", 99

    WriteXmlResults
    Out ""
    Out "passed " & mPassed & ", failed " & mFailed & ", skipped " & mSkipped
    If mFailed > 0 Then Err.Raise vbObjectError + 1, "WermTests", mFailed & " test case(s) failed."
End Sub

' ----- Harness -----------------------------------------------------------------

' The results go to the Immediate window and to WERM_TEST_RESULTS (a file the
' runner prints), as a program without forms has no console of its own.
Private Sub Out(ByVal text As String)
    Dim f As Integer
    Debug.Print text
    If Len(Environ$("WERM_TEST_RESULTS")) > 0 Then
        f = FreeFile
        Open Environ$("WERM_TEST_RESULTS") For Append As #f
        Print #f, text
        Close #f
    End If
End Sub

Private Sub RunCase(ByVal id As String, ByVal references As String, ByVal title As String, ByVal number As Long)
    Dim skipped As Boolean, started As Single
    mCurrent = Trim$(id & " " & title)
    mCaseFailed = False
    mCaseMessages = ""
    started = Timer
    On Error GoTo unexpected
    Select Case number
        Case 1: TestBuildTarget
        Case 2: TestApplicationIdentity
        Case 3: TestProcessArchitecture
        Case 4: TestProductRequiredValues
        Case 5: TestProductLabelFacts
        Case 6: TestCustomerProductPrice
        Case 7: TestInitialMigration
        Case 8: TestInstallerSafeFailure
        Case 9: TestPasswordVerifier
        Case 10: TestMaintenanceSession
        Case 11: TestAuthenticationThrottling
        Case 12: TestOdbcConnectionContract
        Case 13: TestAtomicProductAudit
        Case 14: TestAuditFailureRollback
        Case 15: TestPriceAuditLineage
        Case 16: TestWriteAuthorizationBoundary
        Case 17: TestAppendOnlyAuditSchema
        Case 18: TestCredentialPersistence
        Case 19: TestCustomerInsertion
        Case 20: TestLabelFieldMapping
        Case 21: TestWordTemplatePopulation
        Case 22: TestMissingWordField
        Case 23: TestLabelWorkflow
        Case 24: TestPrintFailureCleanup
        Case 29: TestSettingsPersistence
        Case 30: TestApplicationDatabaseCreation
        Case 99: skipped = Not TestWordAutomation()
    End Select
    On Error GoTo 0
    Finish id, references, title, skipped, Timer - started
    Exit Sub
unexpected:
    Fail "unexpected error " & Err.Number & ": " & Err.Description
    Resume finish_case
finish_case:
    Finish id, references, title, False, Timer - started
End Sub

Private Sub Finish(ByVal id As String, ByVal references As String, ByVal title As String, _
                   ByVal skipped As Boolean, ByVal seconds As Single)
    ClockOffsetSeconds = 0
    If mCaseFailed Then
        mFailed = mFailed + 1
        Out "FAIL " & mCurrent
    ElseIf skipped Then
        mSkipped = mSkipped + 1
        Out "SKIP " & mCurrent
    Else
        mPassed = mPassed + 1
        Out "PASS " & mCurrent
    End If
    If Len(id) = 0 Or skipped Then Exit Sub
    If seconds < 0 Then seconds = seconds + 86400
    mXmlCount = mXmlCount + 1
    mXmlCases = mXmlCases & "  <testcase id=""" & XmlText(id) & """ requirement=""" & XmlText(references) & _
        """ name=""" & XmlText(title) & """ time=""" & Format$(seconds, "0.000000") & """"
    If mCaseFailed Then
        mXmlFailures = mXmlFailures + 1
        mXmlCases = mXmlCases & ">" & vbCrLf & "    <failure type=""WermTestFailure"">" & XmlText(mCaseMessages) & _
            "</failure>" & vbCrLf & "  </testcase>" & vbCrLf
    Else
        mXmlCases = mXmlCases & " />" & vbCrLf
    End If
End Sub

Private Function XmlText(ByVal text As String) As String
    text = Replace(text, "&", "&amp;")
    text = Replace(text, "<", "&lt;")
    text = Replace(text, ">", "&gt;")
    XmlText = Replace(text, """", "&quot;")
End Function

' The process architecture as the result records name it.
Private Function ProcessArchitecture() As String
    Select Case UCase$(Environ$("PROCESSOR_ARCHITECTURE"))
        Case "AMD64": ProcessArchitecture = "x64"
        Case "X86": ProcessArchitecture = "x86"
        Case "ARM64": ProcessArchitecture = "arm64"
        Case Else: ProcessArchitecture = LCase$(Environ$("PROCESSOR_ARCHITECTURE"))
    End Select
End Function

' The result file of docs\tests\automated-test-execution-contract.md.
Private Sub WriteXmlResults()
    Dim path As String, f As Integer, revision As String
    path = Environ$("WERM_TEST_XML")
    If Len(path) = 0 Then Exit Sub
    revision = Environ$("WERM_SOURCE_REVISION")
    CreateDirectories ParentDirectory(path)
    f = FreeFile
    Open path For Output As #f
    Print #f, "<?xml version=""1.0"" encoding=""utf-8""?>"
    Print #f, "<testsuite name=""WERM controlled tests"" tests=""" & mXmlCount & """ failures=""" & mXmlFailures & _
        """ timestamp=""" & FormatUtc(UtcNow()) & """ source-revision=""" & XmlText(revision) & _
        """ machine=""" & XmlText(Environ$("COMPUTERNAME")) & """ process-architecture=""" & ProcessArchitecture() & _
        """ framework=""WFC " & XmlText(Environ$("WERM_TEST_WFC_VERSION")) & " " & XmlText(Environ$("WERM_TEST_MODE")) & """>"
    Print #f, mXmlCases;
    Print #f, "</testsuite>"
    Close #f
End Sub

Private Sub Fail(ByVal message As String)
    mCaseFailed = True
    mCaseMessages = mCaseMessages & message & vbCrLf
    Out "  " & mCurrent & ": " & message
End Sub

Private Sub Check(ByVal condition As Boolean, ByVal message As String)
    If Not condition Then Fail message
End Sub

Private Sub Equal(ByVal expected As Variant, ByVal actual As Variant, ByVal what As String)
    If IsNull(expected) Or IsNull(actual) Then
        If Not (IsNull(expected) And IsNull(actual)) Then
            Fail what & ": expected [" & Shown(expected) & "] but was [" & Shown(actual) & "]"
        End If
    ElseIf CStr(expected) <> CStr(actual) Then
        Fail what & ": expected [" & Shown(expected) & "] but was [" & Shown(actual) & "]"
    End If
End Sub

Private Function Shown(ByVal value As Variant) As String
    If IsNull(value) Then Shown = "<null>" Else Shown = CStr(value)
End Function

' Call right after a statement run under On Error Resume Next.
Private Sub ExpectError(ByVal number As Long, ByVal what As String)
    If Err.Number = 0 Then
        Fail what & ": no error was raised"
    ElseIf number <> 0 And Err.Number <> number Then
        Fail what & ": error " & Err.Number & " (" & Err.Description & ") instead of " & number
    End If
    Err.Clear
End Sub

' ----- Fixtures ----------------------------------------------------------------

Private Function RepositoryPath(ByVal relative As String) As String
    RepositoryPath = App.Path & "\..\" & relative
End Function

Private Function TestMigrationPath() As String
    TestMigrationPath = RepositoryPath("database\migrations\0001-initial-schema.sql")
End Function

Private Function HasOdbc() As Boolean
    HasOdbc = Len(Environ$("WERM_TEST_ODBC_DSN")) > 0 Or Len(Environ$("WERM_TEST_ODBC_DRIVER")) > 0
End Function

' A database object for a path, through the test DSN or driver.
Private Function DatabaseAt(ByVal path As String) As CDatabase
    Dim database As New CDatabase
    If Not HasOdbc() Then RaiseWerm WERM_ERR_CONFIGURATION, "Set WERM_TEST_ODBC_DSN or WERM_TEST_ODBC_DRIVER (tools\Run-WermVb6Tests.ps1 does)."
    If Len(Environ$("WERM_TEST_ODBC_DSN")) > 0 Then
        database.InitForDsn path, Environ$("WERM_TEST_ODBC_DSN")
    Else
        database.InitForDriver path, Environ$("WERM_TEST_ODBC_DRIVER")
    End If
    Set DatabaseAt = database
End Function

Private Function NewDatabasePath() As String
    mDatabaseCount = mDatabaseCount + 1
    NewDatabasePath = mWorkDirectory & "\werm-" & mDatabaseCount & ".db"
End Function

' A new database with the WERM schema.
Private Function NewDatabase() As CDatabase
    Dim database As CDatabase, installer As New CInstaller, path As String
    path = NewDatabasePath()
    Set database = DatabaseAt(path)
    installer.Init database
    If Not installer.InstallOrValidate(path, TestMigrationPath()) Then Fail "the test database was not created"
    Set NewDatabase = database
End Function

Private Function NewStore(ByVal database As CDatabase) As CDataStore
    Dim store As New CDataStore
    store.Init database
    Set NewStore = store
End Function

Private Function MakeProduct(ByVal plu As String, ByVal description As String, ByVal ingredients As Variant, _
                             ByVal safeHandling As Boolean, ByVal active As Boolean) As CProduct
    Dim product As New CProduct
    product.Init plu, description, ingredients, safeHandling, active
    Set MakeProduct = product
End Function

Private Function MakeCustomer(ByVal id As Double, ByVal code As String, ByVal name As String, ByVal active As Boolean) As CCustomer
    Dim customer As New CCustomer
    customer.Init id, code, name, active
    Set MakeCustomer = customer
End Function

Private Function MakePrice(ByVal customerId As Double, ByVal plu As String, ByVal priceType As String, _
                           ByVal amount As Double, ByVal currencyCode As String, ByVal basis As Variant, _
                           ByVal active As Boolean) As CCustomerPrice
    Dim price As New CCustomerPrice
    price.Init customerId, plu, priceType, amount, currencyCode, basis, active
    Set MakePrice = price
End Function

Private Function Scalar(ByVal database As CDatabase, ByVal sql As String) As Variant
    Dim connection As Object
    Set connection = database.OpenConnection()
    Scalar = database.ExecuteScalar(connection, sql)
    database.CloseConnection connection
End Function

Private Sub Execute(ByVal database As CDatabase, ByVal sql As String)
    Dim connection As Object
    Set connection = database.OpenConnection()
    connection.Execute sql
    database.CloseConnection connection
End Sub

' A product, customer and price that print one label; returns the customer id.
Private Function CreateLabelRecord(ByVal store As CDataStore, ByVal productActive As Boolean, _
                                   ByVal customerActive As Boolean, ByVal priceActive As Boolean) As Double
    Dim customerId As Double
    store.SaveProduct MakeProduct("0042", "Smoked Ham", "Pork, water, salt", True, productActive), "tester", "fixture"
    customerId = store.SaveCustomer(MakeCustomer(0, "C-100", "Corner Market", customerActive))
    store.SaveCustomerProductPrice MakePrice(customerId, "0042", "MARKED", 1299, "usd", "per lb", priceActive), "tester", "fixture"
    CreateLabelRecord = customerId
End Function

Private Function FakeDocumentWith(ByVal names As Variant) As CFakeDocument
    Dim document As New CFakeDocument, name As Variant
    For Each name In names
        document.AvailableFieldNames.Add CStr(name)
    Next
    Set FakeDocumentWith = document
End Function

Private Function SampleFields() As Collection
    Set SampleFields = MapLabelFields(MakeProduct("0042", "Smoked Ham", Null, True, True), _
        MakeCustomer(7, "C-7", "Corner Market", True), MakePrice(7, "0042", "MARKED", 1299, "USD", Null, True))
End Function

' ----- TC-0002 to TC-0006: identity and domain -----------------------------------

' TC-0001: WERM is the VB6 project src\Werm.vbp, a Windows program started
' from its main form and built with WFC 0.9.10 or later.
Private Sub TestBuildTarget()
    Dim project As String, wfcVersion As String, parts() As String
    project = ReadAllText(RepositoryPath("src\Werm.vbp"))
    Check InStr(project, "Type=Exe" & vbCrLf) = 1, "the project is a Windows program (Type=Exe)"
    Check InStr(project, "Startup=""frmMain""") > 0, "the program starts with the main form"
    Check InStr(project, "Form=frmMain.frm") > 0, "the main form is part of the project"
    Check InStr(project, "Form=frmSetup.frm") > 0, "the first-run setup dialog is part of the project"
    Check InStr(project, "Form=frmProductSearch.frm") > 0, "the product search dialog is part of the project"
    wfcVersion = Environ$("WERM_TEST_WFC_VERSION")
    If Len(wfcVersion) = 0 Then
        Fail "WERM_TEST_WFC_VERSION is not set (tools\Run-WermTests.ps1 sets it)"
    Else
        parts = Split(wfcVersion, ".")
        Check UBound(parts) >= 2, "WFC version " & wfcVersion
        If UBound(parts) >= 2 Then
            Check CLng(parts(0)) * 1000000 + CLng(parts(1)) * 1000 + CLng(parts(2)) >= 9010, _
                "built with WFC 0.9.10 or later, not " & wfcVersion
        End If
    End If
End Sub

Private Sub TestApplicationIdentity()
    Dim project As String, parts() As String
    Equal "Waughtal Enterprise Resource Management", WERM_PRODUCT_NAME, "product name"
    Equal "WERM", WERM_SHORT_NAME, "short name"
    project = ReadAllText(RepositoryPath("src\Werm.vbp"))
    parts = Split(WERM_VERSION, ".")
    Equal 2, UBound(parts), "a version of three numbers"
    Check InStr(project, "MajorVer=" & parts(0) & vbCrLf & "MinorVer=" & parts(1) & vbCrLf & "RevisionVer=" & parts(2) & vbCrLf) > 0, _
        "the project and the program carry the same version, " & WERM_VERSION
    Check InStr(project, "VersionProductName=""Waughtal Enterprise Resource Management""") > 0, "the project product name"
End Sub

' TC-0003: the program runs as the architecture it was built and is tested
' for (x64), named explicitly by the runner.
Private Sub TestProcessArchitecture()
    Dim expected As String
    expected = Environ$("WERM_TEST_ARCHITECTURE")
    If Len(expected) = 0 Then expected = "x64"
    Equal expected, ProcessArchitecture(), "process architecture"
End Sub

Private Sub TestProductRequiredValues()
    Dim product As New CProduct
    On Error Resume Next
    product.Init "  ", "Ham", Null, False, True
    ExpectError WERM_ERR_ARGUMENT, "blank PLU"
    product.Init Null, "Ham", Null, False, True
    ExpectError WERM_ERR_ARGUMENT, "missing PLU"
    product.Init "0042", "", Null, False, True
    ExpectError WERM_ERR_ARGUMENT, "blank description"
    On Error GoTo 0
    product.Init " 0042 ", " Smoked Ham ", Null, False, True
    Equal "0042", product.Plu, "trimmed PLU keeps leading zeroes"
    Equal "Smoked Ham", product.Description, "trimmed description"
End Sub

Private Sub TestProductLabelFacts()
    Dim product As CProduct
    Set product = MakeProduct("0042", "Smoked Ham", "   ", True, True)
    Check IsNull(product.IngredientsStatement), "a blank ingredients statement is absent"
    Check product.SafeHandlingRequired, "safe handling is kept"
    Set product = MakeProduct("0042", "Smoked Ham", "Pork, water", False, False)
    Equal "Pork, water", product.IngredientsStatement, "ingredients statement"
    Check Not product.IsActive, "inactive state is kept"
End Sub

Private Sub TestCustomerProductPrice()
    Dim price As CCustomerPrice
    Set price = MakePrice(25, " 0042 ", "MARKED", 1299, " usd ", "  ", True)
    Equal "USD", price.CurrencyCode, "currency is upper-cased and trimmed"
    Equal "0042", price.ProductPlu, "PLU is trimmed"
    Check IsNull(price.PriceBasis), "a blank basis is absent"
    Set price = New CCustomerPrice
    On Error Resume Next
    price.Init 0, "0042", "MARKED", 1, "USD", Null, True
    ExpectError WERM_ERR_ARGUMENT, "customer id 0"
    price.Init 1, "0042", "MARKED", -1, "USD", Null, True
    ExpectError WERM_ERR_ARGUMENT, "negative amount"
    price.Init 1, "0042", "MARKED", 1, "US", Null, True
    ExpectError WERM_ERR_ARGUMENT, "two-letter currency"
    price.Init 1, "0042", " ", 1, "USD", Null, True
    ExpectError WERM_ERR_ARGUMENT, "blank price type"
    Dim customer As New CCustomer
    customer.Init -1, "C", "N", True
    ExpectError WERM_ERR_ARGUMENT, "negative customer id"
End Sub

' ----- TC-0007, TC-0008: schema ----------------------------------------------------

Private Sub TestInitialMigration()
    Dim installer As New CInstaller, batches As Collection, sql As String, name As Variant
    sql = ReadAllText(TestMigrationPath())
    Set batches = installer.ParseMigration(sql)
    Equal 15, batches.Count, "migration batches"
    Check InStr(batches.Item(1), "CREATE TABLE WermSchemaVersion") = 1, "first batch creates WermSchemaVersion"
    Equal "PRAGMA user_version = 1;", batches.Item(batches.Count), "last batch sets user_version"
    For Each name In installer.ExpectedTableNames()
        Check InStr(sql, "CREATE TABLE " & name) > 0, "migration creates " & name
    Next
    For Each name In installer.ExpectedTriggerNames()
        Check InStr(sql, "CREATE TRIGGER " & name) > 0, "migration creates " & name
    Next
    Equal "0001-initial-schema.sql", installer.MigrationName, "migration name"
    On Error Resume Next
    installer.ParseMigration "-- WERM-BATCH" & vbCrLf & "  " & vbCrLf & "-- WERM-BATCH"
    ExpectError WERM_ERR_DATA, "a migration without batches"
End Sub

Private Sub TestInstallerSafeFailure()
    Dim path As String, database As CDatabase, installer As New CInstaller, bad As String, f As Integer
    Dim shell As Object, command As String, logPath As String, exitCode As Long, log As String

    ' The database worker of the Waughtal Shell installer reports a missing
    ' ODBC driver with exit code 4 and leaves no database behind.
    path = NewDatabasePath()
    logPath = mWorkDirectory & "\installer-missing-driver.log"
    command = "cmd.exe /c """"" & Environ$("SystemRoot") & "\System32\WindowsPowerShell\v1.0\powershell.exe"" " & _
        "-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File """ & _
        RepositoryPath("tools\Install-WermDatabase.ps1") & """ -DatabasePath """ & path & _
        """ -DriverName WERM-CONTROLLED-MISSING-DRIVER > """ & logPath & """ 2>&1"""
    Set shell = CreateObject("WScript.Shell")
    exitCode = shell.Run(command, 0, True)
    Equal 4, exitCode, "worker exit code for a missing driver"
    Check Not FileExists(path), "the worker leaves no database file after the failure"
    If FileExists(logPath) Then log = ReadAllText(logPath)
    Check InStr(1, log, "Process architecture: " & ProcessArchitecture(), vbTextCompare) > 0, _
        "the worker reports the process architecture"
    ' A non-empty database that is not WERM's is rejected and kept.
    path = NewDatabasePath()
    Set database = DatabaseAt(path)
    Execute database, "CREATE TABLE Foreign1 (Id INTEGER)"
    installer.Init database
    On Error Resume Next
    installer.InstallOrValidate path, TestMigrationPath()
    ExpectError WERM_ERR_INVALID_OPERATION, "foreign database"
    On Error GoTo 0
    Check FileExists(path), "the foreign database is not deleted"
    Equal 1, Scalar(database, "SELECT COUNT(*) FROM sqlite_master WHERE name = 'Foreign1'"), "foreign table kept"

    ' A failing migration leaves no new database behind.
    bad = mWorkDirectory & "\bad-migration.sql"
    f = FreeFile
    Open bad For Output As #f
    Print #f, "CREATE TABLE WermSchemaVersion (Version INTEGER);"
    Print #f, "-- WERM-BATCH"
    Print #f, "THIS IS NOT SQL;"
    Close #f
    path = NewDatabasePath()
    Set installer = New CInstaller
    installer.Init DatabaseAt(path)
    On Error Resume Next
    installer.InstallOrValidate path, bad
    ExpectError 0, "failing migration"
    On Error GoTo 0
    Check Not FileExists(path), "the partly created database is removed"

    ' A directory is not a database.
    Set installer = New CInstaller
    installer.Init DatabaseAt(mWorkDirectory)
    On Error Resume Next
    installer.InstallOrValidate mWorkDirectory, TestMigrationPath()
    ExpectError WERM_ERR_INVALID_OPERATION, "directory path"
    On Error GoTo 0

    ' A newer schema is refused; an existing WERM database validates.
    Set database = NewDatabase()
    Set installer = New CInstaller
    installer.Init database
    Check Not installer.InstallOrValidate(database.DatabasePath, TestMigrationPath()), "existing database validates"
    installer.VerifyExisting database.DatabasePath
    Execute database, "INSERT INTO WermSchemaVersion (Version, Migration, AppliedAtUtc) VALUES (2, 'future.sql', 'now')"
    On Error Resume Next
    installer.InstallOrValidate database.DatabasePath, TestMigrationPath()
    ExpectError WERM_ERR_INVALID_OPERATION, "newer schema"
    installer.VerifyExisting mWorkDirectory & "\missing.db"
    ExpectError WERM_ERR_FILE_NOT_FOUND, "missing database"
End Sub

' ----- TC-0009 to TC-0012: security and connection ---------------------------------

Private Sub TestPasswordVerifier()
    Dim credential As CCredential, salt() As Byte, hash() As Byte, password As String, derived() As Byte
    Set credential = modPassword.CreateCredential("correct horse battery staple")
    Equal "PBKDF2-HMAC-SHA512", credential.Algorithm, "algorithm"
    Equal 220000, credential.IterationCount, "iterations"
    Equal 32, ByteCount(credential.GetSalt()), "salt length"
    Equal 64, ByteCount(credential.GetHash()), "hash length"
    Check VerifyPassword("correct horse battery staple", credential), "the right password verifies"
    Check Not VerifyPassword("correct horse battery stapler", credential), "a wrong password does not verify"
    Check Not VerifyPassword(String$(257, "a"), credential), "an over-long password does not verify"
    On Error Resume Next
    modPassword.CreateCredential "too short"
    ExpectError WERM_ERR_ARGUMENT, "short password"
    modPassword.CreateCredential String$(257, "a")
    ExpectError WERM_ERR_ARGUMENT, "long password"
    On Error GoTo 0

    ' A verifier written by the C# application (Rfc2898DeriveBytes, SHA512,
    ' 220000 iterations, a non-ASCII password) verifies here.
    salt = Base64Decode("AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=")
    hash = Base64Decode("eCSivW6i9D51p43/JWAYBl6yXtv7P8MZ9RLYPOYK0rV+1l++tWdpjTegUSm0sXL/Du+YDevABzUVoUZqvhUvlw==")
    Set credential = New CCredential
    credential.Init "PBKDF2-HMAC-SHA512", 220000, salt, hash
    password = "Correct horse battery staple " & ChrW$(233)
    Check VerifyPassword(password, credential), "a .NET verifier verifies"
    Check Not VerifyPassword("Correct horse battery staple e", credential), "a .NET verifier rejects another password"
    Set credential = New CCredential
    credential.Init "PBKDF2-HMAC-SHA1", 220000, salt, hash
    Check Not VerifyPassword(password, credential), "another algorithm is refused"

    ' RFC 6070-style vector: PBKDF2-HMAC-SHA512("password", "salt", 1).
    salt = Utf8Bytes("salt")
    derived = DerivePbkdf2("password", salt, 1)
    Equal "867F70CF1ADE02CF", HexOf(derived, 8), "PBKDF2-HMAC-SHA512 vector"
    Equal "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=", Base64Encode(Base64Decode("AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=")), "Base64 round trip"
End Sub

Private Function HexOf(bytes() As Byte, ByVal count As Long) As String
    Dim i As Long
    For i = 0 To count - 1
        HexOf = HexOf & Right$("0" & Hex$(bytes(i)), 2)
    Next
End Function

Private Function NewAuthorizer(ByVal store As Object, ByVal password As String) As CAuthorizer
    Dim authorizer As New CAuthorizer
    authorizer.Init store
    If Len(password) > 0 Then authorizer.InitializePassword password
    Set NewAuthorizer = authorizer
End Function

Private Sub TestMaintenanceSession()
    Dim authorizer As CAuthorizer, session As CSession, other As CSession
    Set authorizer = NewAuthorizer(New CMemoryCredentialStore, "maintenance password 1")
    Check authorizer.IsCredentialConfigured, "the credential is configured"
    On Error Resume Next
    authorizer.InitializePassword "maintenance password 2"
    ExpectError WERM_ERR_INVALID_OPERATION, "second initialization"
    On Error GoTo 0
    Set session = authorizer.TryAuthenticate("maintenance password 1", "  Pat  ")
    Check Not session Is Nothing, "the right password opens a session"
    Equal "Pat", authorizer.DemandAuthorized(session), "the session names its operator"
    Check session.ExpiresAtUtc > UtcNow() + 9.9 / 1440, "the session lasts ten minutes"
    ClockOffsetSeconds = 601
    On Error Resume Next
    authorizer.DemandAuthorized session
    ExpectError WERM_ERR_AUTHORIZATION, "expired session"
    On Error GoTo 0
    ClockOffsetSeconds = 0
    Set session = authorizer.TryAuthenticate("maintenance password 1", "Pat")
    authorizer.EndSession session
    On Error Resume Next
    authorizer.DemandAuthorized session
    ExpectError WERM_ERR_AUTHORIZATION, "ended session"
    authorizer.DemandAuthorized Nothing
    ExpectError WERM_ERR_AUTHORIZATION, "no session"
    authorizer.TryAuthenticate "maintenance password 1", "   "
    ExpectError WERM_ERR_ARGUMENT, "blank operator"
    On Error GoTo 0
    Set session = authorizer.TryAuthenticate("maintenance password 1", "Pat")
    Set other = authorizer.TryAuthenticate("maintenance password 1", "Sam")
    authorizer.ChangePassword session, "maintenance password 3"
    On Error Resume Next
    authorizer.DemandAuthorized other
    ExpectError WERM_ERR_AUTHORIZATION, "a password change revokes every session"
    On Error GoTo 0
    Check authorizer.TryAuthenticate("maintenance password 1", "Pat") Is Nothing, "the old password no longer verifies"
    Check Not authorizer.TryAuthenticate("maintenance password 3", "Pat") Is Nothing, "the new password verifies"
End Sub

Private Sub TestAuthenticationThrottling()
    Dim authorizer As CAuthorizer, store As New CMemoryCredentialStore, i As Long, readsBefore As Long
    Set authorizer = NewAuthorizer(store, "maintenance password 1")
    For i = 1 To 4
        Check authorizer.TryAuthenticate("wrong password", "Pat") Is Nothing, "wrong password " & i
    Next
    Check authorizer.TryAuthenticate("wrong password", "Pat") Is Nothing, "fifth wrong password locks"
    readsBefore = store.GetCount
    Check authorizer.TryAuthenticate("maintenance password 1", "Pat") Is Nothing, "the right password is refused while locked"
    Equal readsBefore, store.GetCount, "a locked attempt does not read the credential"
    ClockOffsetSeconds = 31
    Check Not authorizer.TryAuthenticate("maintenance password 1", "Pat") Is Nothing, "the lock ends after thirty seconds"
End Sub

Private Sub TestOdbcConnectionContract()
    Dim database As New CDatabase
    database.InitForDriver "C:\Data\werm.db", "SQLite3 ODBC Driver"
    Equal "Driver={SQLite3 ODBC Driver};Database=C:\Data\werm.db", database.BuildConnectionString(), "driver connection string"
    database.InitForDsn "C:\Data\a;b.db", "WERM"
    Equal "Dsn=WERM;Database={C:\Data\a;b.db}", database.BuildConnectionString(), "DSN connection string with a braced path"
    On Error Resume Next
    database.InitForDriver "C:\Data\werm.db", " "
    ExpectError WERM_ERR_ARGUMENT, "blank driver"
    database.InitForDsn "", "WERM"
    ExpectError WERM_ERR_ARGUMENT, "blank database path"
    On Error GoTo 0
    If HasOdbc() Then
        Set database = NewDatabase()
        Equal 1, Scalar(database, "PRAGMA foreign_keys"), "connections enforce foreign keys"
        Equal 5000, Scalar(database, "PRAGMA busy_timeout"), "connections wait for locks"
    End If
End Sub

' ----- TC-0013 to TC-0019: persistence ----------------------------------------------

Private Sub TestAtomicProductAudit()
    Dim store As CDataStore, history As Collection, first As CAuditEvent, second As CAuditEvent, change As CAuditChange
    Dim database As CDatabase
    Set database = NewDatabase()
    Set store = NewStore(database)
    Check store.SaveProduct(MakeProduct("0042", "Smoked Ham", Null, True, True), "Pat", "new product"), "create saves"
    Check Not store.SaveProduct(MakeProduct("0042", "Smoked Ham", Null, True, True), "Pat", "no change"), "an unchanged save writes nothing"
    Check store.SaveProduct(MakeProduct("0042", "Smoked Ham Steak", "Pork", True, True), "Sam", "rename"), "update saves"
    Check store.SaveProduct(MakeProduct("0042", "Smoked Ham Steak", "Pork", True, False), "Sam", Null), "deactivate saves"
    Check store.SaveProduct(MakeProduct("0042", "Smoked Ham Steak", "Pork", True, True), "Sam", "back"), "restore saves"
    Set history = store.GetProductAuditHistory("0042")
    Equal 4, history.Count, "audit events"
    Set first = history.Item(1)
    Set second = history.Item(2)
    Equal "Create", first.ChangeType, "first change type"
    Equal 1, first.RevisionNumber, "first revision"
    Check IsNull(first.ParentAuditEventId), "the first event has no parent"
    Equal "Pat", first.ChangedBy, "first operator"
    Equal "new product", first.ChangeReason, "first reason"
    Equal 4, first.Changes.Count, "create records PLU, description, safe handling and state"
    Set change = first.Changes.Item(1)
    Equal "Product", change.EntityType, "entity type"
    Equal "0042", change.EntityKey, "entity key"
    Equal "PLU", change.FieldName, "first field"
    Check IsNull(change.OldValue), "created fields have no old value"
    Equal "0042", change.NewValue, "PLU value"
    Equal "Update", second.ChangeType, "second change type"
    Equal first.AuditEventId, second.ParentAuditEventId, "second event points at the first"
    Equal 2, second.Changes.Count, "update records description and ingredients"
    Equal "Smoked Ham", second.Changes.Item(1).OldValue, "old description"
    Equal "Smoked Ham Steak", second.Changes.Item(1).NewValue, "new description"
    Equal "Deactivate", history.Item(3).ChangeType, "third change type"
    Check IsNull(history.Item(3).ChangeReason), "an absent reason stays absent"
    Equal "Restore", history.Item(4).ChangeType, "fourth change type"
    Check Abs(first.ChangedAtUtc - UtcNow()) < 1 / 24, "the change time is UTC now"
    Equal 0, Scalar(database, "SELECT COUNT(*) FROM Product WHERE ModifiedUtc NOT LIKE '____-__-__T__:__:__._______Z'"), "stored UTC format"
End Sub

Private Sub TestAuditFailureRollback()
    Dim database As CDatabase, store As CDataStore
    Set database = NewDatabase()
    Set store = NewStore(database)
    Execute database, "CREATE TRIGGER TR_Test_FailAudit BEFORE INSERT ON ProductAuditChange BEGIN SELECT RAISE(ABORT, 'audit unavailable'); END"
    On Error Resume Next
    store.SaveProduct MakeProduct("0042", "Smoked Ham", Null, True, True), "Pat", "new"
    ExpectError 0, "a failing audit write"
    On Error GoTo 0
    Equal 0, Scalar(database, "SELECT COUNT(*) FROM Product"), "the product write is rolled back"
    Equal 0, Scalar(database, "SELECT COUNT(*) FROM ProductAuditEvent"), "the audit event is rolled back"
End Sub

Private Sub TestPriceAuditLineage()
    Dim store As CDataStore, customerId As Double, history As Collection, priceEvent As CAuditEvent, price As CCustomerPrice
    Set store = NewStore(NewDatabase())
    store.SaveProduct MakeProduct("0042", "Smoked Ham", Null, True, True), "Pat", "new"
    customerId = store.SaveCustomer(MakeCustomer(0, "C-100", "Corner Market", True))
    Check store.SaveCustomerProductPrice(MakePrice(customerId, "0042", "MARKED", 1299, "USD", "per lb", True), "Pat", "price"), "price saves"
    Check store.SaveCustomerProductPrice(MakePrice(customerId, "0042", "MARKED", 1349, "USD", "per lb", False), "Sam", "raise"), "price update saves"
    Set history = store.GetProductAuditHistory("0042")
    Equal 3, history.Count, "product and price events share the product history"
    Set priceEvent = history.Item(2)
    Equal "Update", priceEvent.ChangeType, "a new price is an update"
    Equal history.Item(1).AuditEventId, priceEvent.ParentAuditEventId, "price event lineage"
    Equal "CustomerProductPrice", priceEvent.Changes.Item(1).EntityType, "price entity type"
    Equal CStr(customerId) & ":MDA0Mg==:TUFSS0VE", priceEvent.Changes.Item(1).EntityKey, "price entity key"
    Equal "Deactivate", history.Item(3).ChangeType, "deactivated price"
    Equal 2, history.Item(3).Changes.Count, "amount and state changed"
    Set price = store.GetCustomerProductPrice(customerId, "0042", "MARKED")
    Equal 1349, price.AmountMinorUnits, "stored amount"
    Equal "per lb", price.PriceBasis, "stored basis"
    Check Not price.IsActive, "stored state"
End Sub

Private Sub TestWriteAuthorizationBoundary()
    Dim database As CDatabase, store As CDataStore, authorizer As CAuthorizer, service As New CMaintenanceService
    Dim credentials As New CCredentialStore, session As CSession
    Set database = NewDatabase()
    Set store = NewStore(database)
    credentials.Init database
    Set authorizer = NewAuthorizer(credentials, "maintenance password 1")
    service.Init store, authorizer
    On Error Resume Next
    service.SaveProduct Nothing, MakeProduct("0042", "Smoked Ham", Null, True, True), "no session"
    ExpectError WERM_ERR_AUTHORIZATION, "product without a session"
    service.SaveCustomer Nothing, MakeCustomer(0, "C", "N", True)
    ExpectError WERM_ERR_AUTHORIZATION, "customer without a session"
    service.SaveCustomerProductPrice Nothing, MakePrice(1, "0042", "MARKED", 1, "USD", Null, True), "no session"
    ExpectError WERM_ERR_AUTHORIZATION, "price without a session"
    On Error GoTo 0
    Equal 0, Scalar(database, "SELECT COUNT(*) FROM Product") + Scalar(database, "SELECT COUNT(*) FROM Customer"), "nothing was written"
    Set session = authorizer.TryAuthenticate("maintenance password 1", "Pat")
    Check service.SaveProduct(session, MakeProduct("0042", "Smoked Ham", Null, True, True), "authorized"), "an authorized write succeeds"
    Equal "Pat", service.GetProductAuditHistory("0042").Item(1).ChangedBy, "the session operator is the auditor"
    Equal "Smoked Ham", service.GetProduct("0042").Description, "reads need no session"
End Sub

Private Sub TestAppendOnlyAuditSchema()
    Dim database As CDatabase, store As CDataStore
    Set database = NewDatabase()
    Set store = NewStore(database)
    store.SaveProduct MakeProduct("0042", "Smoked Ham", Null, True, True), "Pat", "new"
    On Error Resume Next
    Execute database, "UPDATE ProductAuditEvent SET ChangedBy = 'Mallory'"
    ExpectError 0, "updating an audit event"
    Execute database, "DELETE FROM ProductAuditEvent"
    ExpectError 0, "deleting an audit event"
    Execute database, "UPDATE ProductAuditChange SET NewValue = 'x'"
    ExpectError 0, "updating an audit change"
    Execute database, "DELETE FROM ProductAuditChange"
    ExpectError 0, "deleting an audit change"
    On Error GoTo 0
    Equal "Pat", Scalar(database, "SELECT ChangedBy FROM ProductAuditEvent"), "the audit event is unchanged"
    Equal 4, Scalar(database, "SELECT COUNT(*) FROM ProductAuditChange"), "the audit changes remain"
End Sub

Private Sub TestCredentialPersistence()
    Dim database As CDatabase, store As New CCredentialStore, credential As CCredential, loaded As CCredential
    Set database = NewDatabase()
    store.Init database
    Check store.GetCredential() Is Nothing, "no credential at first"
    Set credential = modPassword.CreateCredential("maintenance password 1")
    store.CreateCredential credential
    Set loaded = store.GetCredential()
    Equal credential.Algorithm, loaded.Algorithm, "stored algorithm"
    Equal credential.IterationCount, loaded.IterationCount, "stored iterations"
    Equal Base64Encode(credential.GetSalt()), Base64Encode(loaded.GetSalt()), "stored salt"
    Equal Base64Encode(credential.GetHash()), Base64Encode(loaded.GetHash()), "stored hash"
    Check VerifyPassword("maintenance password 1", loaded), "the stored verifier verifies"
    On Error Resume Next
    store.CreateCredential credential
    ExpectError 0, "a second credential row"
    On Error GoTo 0
    store.ReplaceCredential modPassword.CreateCredential("maintenance password 2")
    Check VerifyPassword("maintenance password 2", store.GetCredential()), "the replaced verifier verifies"
    Equal 1, Scalar(database, "SELECT COUNT(*) FROM MaintenanceCredential"), "one credential row"
End Sub

Private Sub TestCustomerInsertion()
    Dim store As CDataStore, first As Double, second As Double, customer As CCustomer
    Set store = NewStore(NewDatabase())
    first = store.SaveCustomer(MakeCustomer(0, "C-100", "Corner Market", True))
    second = store.SaveCustomer(MakeCustomer(0, "C-200", "Main Street Deli", True))
    Check first > 0 And second > first, "new customers get increasing ids"
    Equal first, store.SaveCustomer(MakeCustomer(first, "C-100", "Corner Market Co", False)), "an update keeps the id"
    Set customer = store.GetCustomer(first)
    Equal "Corner Market Co", customer.CustomerName, "updated name"
    Check Not customer.IsActive, "updated state"
    Check store.GetCustomer(999) Is Nothing, "a missing customer is Nothing"
    On Error Resume Next
    store.SaveCustomer MakeCustomer(0, "C-100", "Duplicate", True)
    ExpectError 0, "a duplicate customer code"
    store.SaveCustomer MakeCustomer(998, "C-998", "Missing", True)
    ExpectError WERM_ERR_DATA, "updating a missing customer"
End Sub

' ----- TC-0020 to TC-0024: labels ---------------------------------------------------

Private Sub TestLabelFieldMapping()
    Dim fields As Collection, name As Variant
    Set fields = MapLabelFields(MakeProduct("0042", "Smoked Ham", Null, True, True), _
        MakeCustomer(7, "C-7", "Corner Market", True), MakePrice(7, "0042", "MARKED", 123456, "USD", Null, True))
    Equal 9, fields.Count, "nine fields"
    For Each name In RequiredFieldNames()
        fields.Item CStr(name)
    Next
    Equal "0042", fields.Item(FIELD_PRODUCT_PLU), "PLU keeps leading zeroes"
    Equal "", fields.Item(FIELD_INGREDIENTS_STATEMENT), "absent ingredients are blank"
    Equal "YES", fields.Item(FIELD_SAFE_HANDLING_REQUIRED), "safe handling"
    Equal "$1,234.56", fields.Item(FIELD_PRICE_AMOUNT), "USD amount"
    Equal "", fields.Item(FIELD_PRICE_BASIS), "absent basis is blank"
    Set fields = MapLabelFields(MakeProduct("0042", "Smoked Ham", "Pork", False, True), _
        MakeCustomer(7, "C-7", "Corner Market", True), MakePrice(7, "0042", "MARKED", 1299, "cad", "each", True))
    Equal "12.99 CAD", fields.Item(FIELD_PRICE_AMOUNT), "other currency"
    Equal "NO", fields.Item(FIELD_SAFE_HANDLING_REQUIRED), "no safe handling"
    Equal "each", fields.Item(FIELD_PRICE_BASIS), "basis"
    Equal "$0.05", FormatUsd(5), "cents"
    Equal 1299, ParseAmountMinorUnits("12.99"), "amount parse"
    Equal 123457, ParseAmountMinorUnits("$1,234.565"), "amount rounds half away from zero"
    On Error Resume Next
    MapLabelFields MakeProduct("0043", "Other", Null, True, True), MakeCustomer(7, "C-7", "Corner Market", True), _
        MakePrice(7, "0042", "MARKED", 1299, "USD", Null, True)
    ExpectError WERM_ERR_ARGUMENT, "mismatched record"
    ParseAmountMinorUnits "-1.00"
    ExpectError WERM_ERR_ARGUMENT, "negative amount"
End Sub

Private Sub TestWordTemplatePopulation()
    Dim factory As New CFakeDocFactory, name As Variant
    Set factory.Document = FakeDocumentWith(RequiredFieldNames())
    PrintLabelJob factory, "label.dotx", "Test Label Printer", 3, SampleFields()
    Equal "label.dotx", factory.LastTemplatePath, "template path"
    Equal 9, factory.Document.FieldValues.Count, "every field written"
    For Each name In RequiredFieldNames()
        Equal SampleFields().Item(CStr(name)), factory.Document.ValueOf(CStr(name)), CStr(name)
    Next
    Check factory.Document.Printed, "printed"
    Equal "Test Label Printer", factory.Document.PrinterName, "printer"
    Equal 3, factory.Document.Copies, "copies"
    Check factory.Document.Disposed, "disposed"
    On Error Resume Next
    PrintLabelJob factory, "label.dotx", "Printer", 0, SampleFields()
    ExpectError WERM_ERR_ARGUMENT, "zero copies"
    PrintLabelJob factory, "label.dotx", "Printer", 101, SampleFields()
    ExpectError WERM_ERR_ARGUMENT, "too many copies"
    PrintLabelJob factory, " ", "Printer", 1, SampleFields()
    ExpectError WERM_ERR_ARGUMENT, "blank template"
    PrintLabelJob factory, "label.dotx", "", 1, SampleFields()
    ExpectError WERM_ERR_ARGUMENT, "blank printer"
End Sub

Private Sub TestMissingWordField()
    Dim factory As New CFakeDocFactory, names As Variant
    names = RequiredFieldNames()
    names(6) = "WERM.Price.Amount.Wrong"
    Set factory.Document = FakeDocumentWith(names)
    On Error Resume Next
    PrintLabelJob factory, "label.dotx", "Printer", 1, SampleFields()
    Check InStr(Err.Description, "'WERM.Price.Amount'") > 0, "the missing tag is named"
    ExpectError WERM_ERR_TEMPLATE, "missing tag"
    On Error GoTo 0
    Equal 0, factory.Document.FieldValues.Count, "no field is written"
    Check Not factory.Document.Printed, "nothing is printed"
    Check factory.Document.Disposed, "the document is disposed"
    ' Tags are case-sensitive.
    names = RequiredFieldNames()
    names(0) = "werm.product.plu"
    Set factory.Document = FakeDocumentWith(names)
    On Error Resume Next
    PrintLabelJob factory, "label.dotx", "Printer", 1, SampleFields()
    ExpectError WERM_ERR_TEMPLATE, "a tag in another case"
End Sub

Private Sub TestLabelWorkflow()
    Dim store As CDataStore, factory As New CFakeDocFactory, workflow As New CLabelWorkflow, customerId As Double
    Dim database As CDatabase
    Dim products As Collection, product As CProduct
    Set database = NewDatabase()
    Set store = NewStore(database)
    customerId = CreateLabelRecord(store, True, True, True)
    Set products = store.SearchProducts("42")
    Equal 1, products.Count, "partial PLU search result count"
    Set product = products.Item(1)
    Equal "0042", product.Plu, "partial PLU search preserves leading zeroes"
    Set products = store.SearchProducts("ham")
    Equal 1, products.Count, "description search result count"
    Set product = products.Item(1)
    Equal "Smoked Ham", product.Description, "description search result"
    Set factory.Document = FakeDocumentWith(RequiredFieldNames())
    workflow.Init store, factory
    workflow.PrintLabel "0042", customerId, "MARKED", "label.dotx", "Test Label Printer", 2
    Equal "$12.99", factory.Document.ValueOf(FIELD_PRICE_AMOUNT), "printed price"
    Equal "Corner Market", factory.Document.ValueOf(FIELD_CUSTOMER_NAME), "printed customer"
    Equal "Pork, water, salt", factory.Document.ValueOf(FIELD_INGREDIENTS_STATEMENT), "printed ingredients"
    Equal "per lb", factory.Document.ValueOf(FIELD_PRICE_BASIS), "printed basis"
    Equal 2, factory.Document.Copies, "copies"
    On Error Resume Next
    workflow.PrintLabel "0099", customerId, "MARKED", "label.dotx", "Printer", 1
    ExpectError WERM_ERR_INVALID_OPERATION, "missing product"
    workflow.PrintLabel "0042", customerId + 50, "MARKED", "label.dotx", "Printer", 1
    ExpectError WERM_ERR_INVALID_OPERATION, "missing customer"
    workflow.PrintLabel "0042", customerId, "SALE", "label.dotx", "Printer", 1
    ExpectError WERM_ERR_INVALID_OPERATION, "missing price"
    On Error GoTo 0
    store.SaveProduct MakeProduct("0042", "Smoked Ham", "Pork, water, salt", True, False), "tester", "retire"
    Set products = store.SearchProducts("ham")
    Equal 0, products.Count, "inactive products are excluded from search"
    On Error Resume Next
    workflow.PrintLabel "0042", customerId, "MARKED", "label.dotx", "Printer", 1
    ExpectError WERM_ERR_INVALID_OPERATION, "inactive product"
End Sub

Private Sub TestPrintFailureCleanup()
    Dim factory As New CFakeDocFactory
    Set factory.Document = FakeDocumentWith(RequiredFieldNames())
    factory.Document.FailOnPrint = True
    On Error Resume Next
    PrintLabelJob factory, "label.dotx", "Printer", 1, SampleFields()
    ExpectError WERM_ERR_INVALID_OPERATION, "printer failure"
    On Error GoTo 0
    Check factory.Document.Disposed, "the document is disposed after a print failure"
End Sub

' ----- TC-0029, TC-0030: settings and database creation ---------------------------

Private Sub TestSettingsPersistence()
    Dim path As String, settings As New CSettings, loaded As CSettings, fallback As New CSettings, f As Integer
    path = mWorkDirectory & "\settings\settings.xml"
    settings.DatabasePath = "C:\Data\werm.db"
    settings.OdbcDriverName = "SQLite3 ODBC Driver"
    settings.OdbcDsn = ""
    settings.WordTemplatePath = "  C:\Templates\label & tag <1>.dotx  "
    SaveSettingsFile path, settings
    Check FileExists(path), "the settings file is written"
    Check Not FileExists(path & ".tmp"), "no temporary file remains"
    fallback.DatabasePath = "fallback.db"
    fallback.OdbcDsn = "Fallback DSN"
    Set loaded = LoadSettingsFile(path, fallback)
    Equal "C:\Data\werm.db", loaded.DatabasePath, "database path"
    Equal "SQLite3 ODBC Driver", loaded.OdbcDriverName, "driver"
    Equal "", loaded.OdbcDsn, "an empty element overrides the fallback"
    Equal "C:\Templates\label & tag <1>.dotx", loaded.WordTemplatePath, "template path with markup characters"
    Check InStr(ReadAllText(path), "<WermSettings version=""1"">") > 0, "the C# settings format"
    Equal "WERM 0.1.1 SQLite3 ODBC Driver 0.99991 (x64)", CurrentPackageDriver("WERM 0.1.0 SQLite3 ODBC Driver 0.99991 (x64)", _
        "WERM 0.1.1 SQLite3 ODBC Driver 0.99991 (x64)"), "settings saved by an older package use this package's driver"
    Equal "SQLite3 ODBC Driver", CurrentPackageDriver("SQLite3 ODBC Driver", "WERM 0.1.1 SQLite3 ODBC Driver 0.99991 (x64)"), _
        "another driver stays as chosen"
    Equal "WERM 0.1.0 SQLite3 ODBC Driver 0.99991 (x64)", CurrentPackageDriver("WERM 0.1.0 SQLite3 ODBC Driver 0.99991 (x64)", ""), "without a packaged driver the saved one stays"
    Equal "", CurrentPackageDriver("", "WERM 0.1.1 SQLite3 ODBC Driver 0.99991 (x64)"), "a DSN setting gains no driver"
    Dim drivers As New Collection
    Equal "", PickSqliteDriver(drivers), "no driver installed"
    drivers.Add "SQL Server"
    drivers.Add "SQLite3 ODBC Driver"
    Equal "SQLite3 ODBC Driver", PickSqliteDriver(drivers), "another SQLite3 ODBC driver"
    drivers.Add "WERM 0.1.1 SQLite3 ODBC Driver 0.99991 (x64)"
    drivers.Add "WERM 0.1.10 SQLite3 ODBC Driver 0.99991 (x64)"
    drivers.Add "WERM 0.1.2 SQLite3 ODBC Driver 0.99991 (x64)"
    Equal "WERM 0.1.10 SQLite3 ODBC Driver 0.99991 (x64)", PickSqliteDriver(drivers), "the newest WERM package driver"
    Check NeedsFirstRunSetup(mWorkDirectory & "\no-settings.xml", mWorkDirectory & "\no.db"), "first start: no settings, no database"
    Check Not NeedsFirstRunSetup(path, mWorkDirectory & "\no.db"), "settings were saved before"
    Check Not NeedsFirstRunSetup(mWorkDirectory & "\no-settings.xml", path), "the database exists"
    Set loaded = LoadSettingsFile(mWorkDirectory & "\none.xml", fallback)
    Equal "Fallback DSN", loaded.OdbcDsn, "a missing file gives the fallback"
    f = FreeFile
    Open path For Output As #f
    Print #f, "<OtherSettings version=""1"" />"
    Close #f
    On Error Resume Next
    LoadSettingsFile path, fallback
    ExpectError WERM_ERR_DATA, "a foreign settings file"
    On Error GoTo 0
    Set settings = New CSettings
    settings.DatabasePath = "C:\Data\werm.db"
    On Error Resume Next
    ValidateSettings settings
    ExpectError WERM_ERR_CONFIGURATION, "no driver or DSN"
    settings.DatabasePath = " "
    settings.OdbcDsn = "WERM"
    ValidateSettings settings
    ExpectError WERM_ERR_CONFIGURATION, "no database"
End Sub

Private Sub TestApplicationDatabaseCreation()
    Dim settings As New CSettings, services As New CServices, path As String
    path = NewDatabasePath()
    settings.DatabasePath = path
    settings.OdbcDsn = Environ$("WERM_TEST_ODBC_DSN")
    settings.OdbcDriverName = Environ$("WERM_TEST_ODBC_DRIVER")
    settings.WordTemplatePath = "label.dotx"
    services.CreateFrom settings
    Check services.IsConfigured, "configured: " & services.ConfigurationError
    On Error Resume Next
    services.VerifyDatabase
    ExpectError WERM_ERR_FILE_NOT_FOUND, "verifying a database that does not exist"
    On Error GoTo 0
    Check services.InstallOrValidateDatabase(), "the database is created"
    Check Not services.InstallOrValidateDatabase(), "the database is validated the second time"
    services.VerifyDatabase
    services.Authorizer.InitializePassword "maintenance password 1"
    Check services.Authorizer.IsCredentialConfigured, "the password is stored in the new database"
    Equal "label.dotx", services.DefaultTemplatePath, "template setting"
    Set services = New CServices
    Set settings = New CSettings
    settings.DatabasePath = path
    services.CreateFrom settings
    Check Not services.IsConfigured, "settings without a connection are not configured"
    Equal "Select a registered ODBC driver or data-source name (DSN).", services.ConfigurationError, "configuration error"
End Sub

' ----- Word automation ---------------------------------------------------------------

' Builds a template with the nine tags (one twice) in Word, fills it through
' CWordDocumentFactory and reads the values back. Nothing is printed.
Private Function TestWordAutomation() As Boolean
    Dim template As String, factory As New CWordDocumentFactory, document As CWordLabelDocument
    Dim fields As Collection, name As Variant
    If Environ$("WERM_TEST_WORD") <> "1" Then Exit Function
    template = mWorkDirectory & "\label-template.dotx"
    CreateWordTemplate template, True
    Set fields = SampleFields()
    Set document = factory.CreateFromTemplate(template)
    Equal 9, document.AvailableFieldNames.Count, "distinct tags"
    For Each name In RequiredFieldNames()
        document.SetField CStr(name), CStr(fields.Item(CStr(name)))
    Next
    For Each name In RequiredFieldNames()
        If name = FIELD_PRODUCT_PLU Then
            Equal fields.Item(CStr(name)) & "|" & fields.Item(CStr(name)), document.GetFieldText(CStr(name)), "Word " & name & " (twice)"
        Else
            Equal fields.Item(CStr(name)), document.GetFieldText(CStr(name)), "Word " & name
        End If
    Next
    Equal "WERM.Product.IngredientsStatement: ", LineWith(document.DocumentText(), FIELD_INGREDIENTS_STATEMENT), _
        "an absent value prints blank, without Word's placeholder text"
    Equal "WERM.Price.Basis: ", LineWith(document.DocumentText(), FIELD_PRICE_BASIS), "an absent basis prints blank"
    document.Dispose
    Check FileExists(template), "the template is kept"

    template = mWorkDirectory & "\missing-tag.dotx"
    CreateWordTemplate template, False
    Set factory = New CWordDocumentFactory
    On Error Resume Next
    PrintLabelJob factory, template, "No Such Printer", 1, fields
    ExpectError WERM_ERR_TEMPLATE, "a Word template without the price amount tag"
    TestWordAutomation = True
End Function

' The line of a Word document's text that starts with the field name.
Private Function LineWith(ByVal text As String, ByVal fieldName As String) As String
    Dim line As Variant
    For Each line In Split(text, vbCr)
        If Left$(line, Len(fieldName)) = fieldName Then
            LineWith = CStr(line)
            Exit Function
        End If
    Next
End Function

Private Sub CreateWordTemplate(ByVal path As String, ByVal complete As Boolean)
    Dim word As Object, document As Object, control As Object, range As Object, name As Variant
    Dim labels As New Collection, i As Long
    For Each name In RequiredFieldNames()
        If complete Or name <> FIELD_PRICE_AMOUNT Then labels.Add CStr(name)
    Next
    If complete Then labels.Add FIELD_PRODUCT_PLU   ' a tag may occur twice
    Set word = CreateObject("Word.Application")
    word.Visible = False
    word.DisplayAlerts = 0
    On Error GoTo failed
    Set document = word.Documents.Add
    ' One paragraph per field, "<tag>: [value]", then a plain-text content
    ' control over each "[value]".
    For i = 1 To labels.Count
        document.Content.InsertAfter labels.Item(i) & ": [value]"
        If i < labels.Count Then document.Content.InsertParagraphAfter
    Next
    For i = 1 To labels.Count
        Set range = document.Paragraphs(i).Range
        range.Start = range.Start + Len(labels.Item(i)) + 2
        If i < labels.Count Or Right$(range.Text, 1) = vbCr Then range.End = range.End - 1
        Set control = document.ContentControls.Add(1, range)
        control.Tag = labels.Item(i)
        control.Title = labels.Item(i)
    Next
    document.SaveAs2 path, 14
    document.Close 0
    word.Quit 0
    Exit Sub
failed:
    Dim number As Long, description As String
    number = Err.Number: description = Err.Description
    On Error Resume Next
    document.Close 0
    word.Quit 0
    On Error GoTo 0
    Err.Raise number, "CreateWordTemplate", description
End Sub
