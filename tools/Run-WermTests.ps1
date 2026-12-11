[CmdletBinding()]
param(
    [ValidateSet('x64')]
    [string] $Architecture = 'x64',

    # A wfc.exe to use. Without it the pinned WFC release is downloaded
    # (tools\Get-Wfc.ps1).
    [string] $Wfc,

    # The oldest WFC version WERM builds with.
    [string] $WfcVersion = '0.9.10',

    # The SQLite ODBC driver DLL for this architecture. The default is the one
    # tools\Build-SqliteOdbc.ps1 builds.
    [string] $DriverPath,

    # Where the XML results go: werm-test-results.xml (compiled) and
    # werm-test-results-interpreter.xml (-Interpret).
    [string] $ResultsDirectory,

    # Also run the tests in the WFC interpreter.
    [switch] $Interpret,

    # Also fill a Word template through Microsoft Word (starts Word; prints nothing).
    [switch] $IncludeWord
)

# Runs WERM's controlled automated tests (tests\WermTests.vbp) with WFC against
# SQLite through ODBC and ADO, and writes the source- and architecture-
# identified XML results of docs\tests\automated-test-execution-contract.md.
# The SQLite ODBC driver is used through a temporary per-user data source
# (HKCU), so no administrator rights or machine-wide driver registration are
# needed; the data source is removed afterwards.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repositoryRoot = Split-Path -Parent $PSScriptRoot
if (-not $DriverPath) {
    $DriverPath = Join-Path $repositoryRoot "out\dependencies\sqlite-odbc\$Architecture\sqlite3odbc.dll"
}
if (-not (Test-Path -LiteralPath $DriverPath)) {
    throw "The SQLite ODBC driver was not found at '$DriverPath'. Build it with tools\Build-SqliteOdbc.ps1 or pass -DriverPath."
}
$DriverPath = (Resolve-Path -LiteralPath $DriverPath).Path
$project = Join-Path $repositoryRoot 'tests\WermTests.vbp'
if (-not $ResultsDirectory) {
    $ResultsDirectory = Join-Path $repositoryRoot "out\test-results\$Architecture"
}
New-Item -ItemType Directory -Force -Path $ResultsDirectory | Out-Null
$ResultsDirectory = (Resolve-Path -LiteralPath $ResultsDirectory).Path

if (-not $Wfc) {
    $Wfc = & (Join-Path $PSScriptRoot 'Get-Wfc.ps1') -Architecture $Architecture
}
$versionLine = (& $Wfc --version 2>&1 | Select-Object -First 1) -as [string]
if ($versionLine -notmatch '^wfc (\d+\.\d+\.\d+)' -or [version]$Matches[1] -lt [version]$WfcVersion) {
    throw "WERM needs WFC $WfcVersion or later; '$Wfc' reports '$versionLine'."
}
$wfcVersionNumber = $Matches[1]
Write-Host "Testing with $versionLine ($Wfc)"

$sourceRevision = $env:GITHUB_SHA
if ([string]::IsNullOrWhiteSpace($sourceRevision)) {
    $sourceRevision = (& git -C $repositoryRoot rev-parse HEAD).Trim()
}

$dsn = "WERM-Test-$PID"
$dsnKey = "HKCU:\Software\ODBC\ODBC.INI\$dsn"
$variables = 'WERM_TEST_ODBC_DSN', 'WERM_TEST_ODBC_DRIVER', 'WERM_TEST_WORD', 'WERM_TEST_RESULTS',
    'WERM_TEST_XML', 'WERM_SOURCE_REVISION', 'WERM_TEST_WFC_VERSION', 'WERM_TEST_ARCHITECTURE', 'WERM_TEST_MODE'
$saved = @{}
foreach ($name in $variables) {
    $saved[$name] = [Environment]::GetEnvironmentVariable($name)
}
$failures = 0
try {
    New-Item -Path $dsnKey -Force | Out-Null
    Set-ItemProperty -LiteralPath $dsnKey -Name Driver -Value $DriverPath
    Set-ItemProperty -LiteralPath $dsnKey -Name Description -Value 'WERM tests (temporary)'
    $env:WERM_TEST_ODBC_DSN = $dsn
    $env:WERM_TEST_ODBC_DRIVER = $null
    $env:WERM_TEST_WORD = if ($IncludeWord) { '1' } else { $null }
    $env:WERM_SOURCE_REVISION = $sourceRevision
    $env:WERM_TEST_WFC_VERSION = $wfcVersionNumber
    $env:WERM_TEST_ARCHITECTURE = $Architecture

    $modes = @(@{ Name = 'compiled'; Arguments = @('run', $project); Xml = 'werm-test-results.xml' })
    if ($Interpret) {
        $modes += @{ Name = 'interpreter'; Arguments = @('run', $project, '--interpret');
            Xml = 'werm-test-results-interpreter.xml' }
    }
    foreach ($mode in $modes) {
        Write-Host "== WERM tests ($($mode.Name), $Architecture) =="
        $text = Join-Path ([IO.Path]::GetTempPath()) "werm-results-$PID-$($mode.Name).txt"
        $xml = Join-Path $ResultsDirectory $mode.Xml
        Remove-Item -LiteralPath $text, $xml -ErrorAction SilentlyContinue
        $env:WERM_TEST_RESULTS = $text
        $env:WERM_TEST_XML = $xml
        $env:WERM_TEST_MODE = $mode.Name
        & $Wfc @($mode.Arguments)
        $exitCode = $LASTEXITCODE
        if (Test-Path -LiteralPath $text) {
            Get-Content -LiteralPath $text | Write-Host
            Remove-Item -LiteralPath $text
        }
        if ($exitCode -ne 0) {
            Write-Host "wfc exited with $exitCode ($($mode.Name))."
            $failures++
        }
        if (-not (Test-Path -LiteralPath $xml -PathType Leaf)) {
            Write-Host "No XML results were written ($($mode.Name))."
            $failures++
        }
        else {
            Write-Host "Results: $xml"
        }
    }
}
finally {
    Remove-Item -LiteralPath $dsnKey -Recurse -Force -ErrorAction SilentlyContinue
    foreach ($name in $variables) {
        [Environment]::SetEnvironmentVariable($name, $saved[$name])
    }
}
if ($failures -gt 0) {
    exit 1
}
