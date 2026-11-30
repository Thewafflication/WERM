[CmdletBinding()]
param(
    # The wfc compiler (WFC 0.8.34 or later: Declare buffers for bcrypt).
    [string] $Wfc = 'wfc',

    # The SQLite ODBC driver DLL for this architecture. The default is the one
    # tools\Build-SqliteOdbc.ps1 builds.
    [string] $DriverPath,

    [ValidateSet('x64')]
    [string] $Architecture = 'x64',

    # Also run the program in the wfc interpreter.
    [switch] $Interpret,

    # Also fill a Word template through Microsoft Word (starts Word; prints nothing).
    [switch] $IncludeWord
)

# Runs the VB6 port's tests (vb6\tests\WermTests.vbp) with wfc against SQLite
# through ODBC and ADO. The SQLite ODBC driver is used through a temporary
# per-user data source (HKCU), so no administrator rights or machine-wide
# driver registration are needed; the data source is removed afterwards.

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
$project = Join-Path $repositoryRoot 'vb6\tests\WermTests.vbp'

$dsn = "WERM-VB6-Test-$PID"
$dsnKey = "HKCU:\Software\ODBC\ODBC.INI\$dsn"
$saved = @{
    WERM_TEST_ODBC_DSN    = $env:WERM_TEST_ODBC_DSN
    WERM_TEST_ODBC_DRIVER = $env:WERM_TEST_ODBC_DRIVER
    WERM_TEST_WORD        = $env:WERM_TEST_WORD
    WERM_TEST_RESULTS     = $env:WERM_TEST_RESULTS
}
$failures = 0
try {
    New-Item -Path $dsnKey -Force | Out-Null
    Set-ItemProperty -LiteralPath $dsnKey -Name Driver -Value $DriverPath
    Set-ItemProperty -LiteralPath $dsnKey -Name Description -Value 'WERM VB6 port tests (temporary)'
    $env:WERM_TEST_ODBC_DSN = $dsn
    $env:WERM_TEST_ODBC_DRIVER = $null
    $env:WERM_TEST_WORD = if ($IncludeWord) { '1' } else { $null }

    $modes = @(@{ Name = 'native'; Arguments = @('run', $project) })
    if ($Interpret) {
        $modes += @{ Name = 'interpreter'; Arguments = @('run', $project, '--interpret') }
    }
    foreach ($mode in $modes) {
        Write-Host "== WERM VB6 tests ($($mode.Name), $Architecture) =="
        $results = Join-Path ([IO.Path]::GetTempPath()) "werm-vb6-results-$PID-$($mode.Name).txt"
        Remove-Item -LiteralPath $results -ErrorAction SilentlyContinue
        $env:WERM_TEST_RESULTS = $results
        & $Wfc @($mode.Arguments)
        if (Test-Path -LiteralPath $results) {
            Get-Content -LiteralPath $results | Write-Host
            Remove-Item -LiteralPath $results
        }
        if ($LASTEXITCODE -ne 0) {
            Write-Host "wfc exited with $LASTEXITCODE ($($mode.Name))."
            $failures++
        }
    }
}
finally {
    Remove-Item -LiteralPath $dsnKey -Recurse -Force -ErrorAction SilentlyContinue
    foreach ($name in $saved.Keys) {
        Set-Item -Path "env:$name" -Value $saved[$name] -ErrorAction SilentlyContinue
    }
}
if ($failures -gt 0) {
    exit 1
}
