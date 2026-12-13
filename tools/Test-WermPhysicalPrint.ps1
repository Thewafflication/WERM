[CmdletBinding()]
param(
    # A wfc.exe to use. Without it the pinned WFC release is downloaded.
    [string] $Wfc,

    # The SQLite ODBC driver DLL for this architecture.
    [string] $DriverPath,

    [string] $TemplatePath,

    [string] $OutputDirectory,

    [switch] $ConfirmPhysicalPrint
)

# Creates an isolated synthetic database and prints exactly one physical test
# label. The confirmation switch prevents accidental execution in automation.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not $ConfirmPhysicalPrint) {
    throw 'This test prints one physical label. Confirm the DYMO and test stock are ready, then pass -ConfirmPhysicalPrint.'
}

$repositoryRoot = Split-Path -Parent $PSScriptRoot
if (-not $TemplatePath) {
    $TemplatePath = Join-Path $repositoryRoot 'docs\examples\werm-59x190-test-label.docx'
}
if (-not (Test-Path -LiteralPath $TemplatePath -PathType Leaf)) {
    throw "The Word template was not found at '$TemplatePath'."
}
$TemplatePath = (Resolve-Path -LiteralPath $TemplatePath).Path

$printerName = 'DYMO LabelWriter 450'
$printer = Get-Printer -Name $printerName -ErrorAction Stop
if ($printer.PrinterStatus -ne 'Normal') {
    throw "The DYMO printer status is '$($printer.PrinterStatus)', not Normal."
}
if (Get-Process -Name WINWORD -ErrorAction SilentlyContinue) {
    throw 'Close Word before this controlled print so WERM cannot interfere with an existing Word session.'
}
if (-not $Wfc) { $Wfc = & (Join-Path $PSScriptRoot 'Get-Wfc.ps1') }
if (-not $DriverPath) {
    $DriverPath = Join-Path $repositoryRoot 'out\dependencies\sqlite-odbc\x64\sqlite3odbc.dll'
}
if (-not (Test-Path -LiteralPath $DriverPath -PathType Leaf)) {
    throw "The SQLite ODBC driver was not found at '$DriverPath'."
}
$DriverPath = (Resolve-Path -LiteralPath $DriverPath).Path

if (-not $OutputDirectory) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $OutputDirectory = Join-Path $repositoryRoot "out\physical-print\$stamp-$PID"
}
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path
$work = Join-Path ([IO.Path]::GetTempPath()) "werm-physical-$PID"
New-Item -ItemType Directory -Force -Path $work | Out-Null

$dsn = "WERM-Physical-$PID"
$dsnKey = "HKCU:\Software\ODBC\ODBC.INI\$dsn"
$settings = @{
    LOCALAPPDATA = $work
    WERM_ODBC_DSN = $dsn
    WERM_ODBC_DRIVER = $null
    WERM_DATABASE_PATH = Join-Path $OutputDirectory 'physical-test.db'
    WERM_WORD_TEMPLATE = $TemplatePath
}
$saved = @{}
$log = Join-Path $OutputDirectory 'output.txt'
$metadata = [ordered]@{
    StartedAtUtc = [DateTimeOffset]::UtcNow.ToString('O')
    Printer = $printerName
    PrinterDriver = $printer.DriverName
    PrinterPort = $printer.PortName
    Template = $TemplatePath
    TemplateSha256 = (Get-FileHash -LiteralPath $TemplatePath -Algorithm SHA256).Hash.ToLowerInvariant()
    Copies = 1
    Database = $settings.WERM_DATABASE_PATH
}
$metadata | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $OutputDirectory 'test-metadata.json') -Encoding utf8

try {
    New-Item -Path $dsnKey -Force | Out-Null
    Set-ItemProperty -LiteralPath $dsnKey -Name Driver -Value $DriverPath
    foreach ($name in $settings.Keys) {
        $saved[$name] = [Environment]::GetEnvironmentVariable($name)
        [Environment]::SetEnvironmentVariable($name, $settings[$name])
    }

    $project = Join-Path $repositoryRoot 'src\Werm.vbp'
    $uiScript = Join-Path $repositoryRoot 'tests\gui-physical-print.ui'
    & $Wfc run $project --gui --ui-script $uiScript --screenshots $OutputDirectory *>&1 |
        Out-File -LiteralPath $log -Encoding utf8
    $exitCode = $LASTEXITCODE
    $output = Get-Content -Raw -LiteralPath $log
    Write-Host $output
    if ($exitCode -ne 0) {
        throw "The physical-print GUI run failed with exit code $exitCode."
    }
    if (-not $output.Contains('frmProductSearch.lstProducts.listcount = 1') -or
        -not $output.Contains('frmMain.txtPrintPlu.text = 005901') -or
        -not $output.Contains('frmMain.cboPrinter.text = DYMO LabelWriter 450') -or
        -not $output.Contains('Label submitted to Word and the selected printer.')) {
        throw 'The test run did not confirm the expected synthetic product, printer, and print submission.'
    }

    $wordProcess = $null
    for ($attempt = 0; $attempt -lt 10; $attempt++) {
        $wordProcess = Get-Process -Name WINWORD -ErrorAction SilentlyContinue
        if (-not $wordProcess) { break }
        Start-Sleep -Seconds 1
    }
    if ($wordProcess) {
        throw 'Word is still running after the print; retain the evidence and investigate cleanup before release.'
    }
}
finally {
    foreach ($name in $saved.Keys) {
        [Environment]::SetEnvironmentVariable($name, $saved[$name])
    }
    Remove-Item -LiteralPath $dsnKey -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "One test label was submitted to $printerName."
Write-Host "Evidence and the synthetic database: $OutputDirectory"
