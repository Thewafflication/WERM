[CmdletBinding()]
param(
    # A wfc.exe to use. Without it the pinned WFC release is downloaded.
    [string] $Wfc,

    [string] $DriverPath,

    # Where the screenshots and the script output go.
    [string] $OutputDirectory
)

# Drives WERM's real window with tests\gui-smoke.ui as a first start: completes
# the combined database/password setup dialog, then uses that password,
# saves a product, customer and price, loads the audit history and locks again.
# Then starts WERM a second time, which must use the saved settings without
# asking again. Checks what the window reported and keeps
# screenshots. Uses a temporary data source, database and settings folder;
# nothing is printed. This supports TC-0026 but does not replace it: TC-0026 is
# an operator's own run.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
if (-not $Wfc) { $Wfc = & (Join-Path $PSScriptRoot 'Get-Wfc.ps1') }
if (-not $DriverPath) {
    $DriverPath = Join-Path $repositoryRoot 'out\dependencies\sqlite-odbc\x64\sqlite3odbc.dll'
}
if (-not (Test-Path -LiteralPath $DriverPath -PathType Leaf)) {
    throw "The SQLite ODBC driver was not found at '$DriverPath'."
}
$DriverPath = (Resolve-Path -LiteralPath $DriverPath).Path
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $repositoryRoot 'out\gui-smoke' }
$work = Join-Path ([IO.Path]::GetTempPath()) "werm-gui-$PID"
New-Item -ItemType Directory -Force -Path $OutputDirectory, $work | Out-Null

$dsn = "WERM-Gui-$PID"
$dsnKey = "HKCU:\Software\ODBC\ODBC.INI\$dsn"
$values = @{
    LOCALAPPDATA = $work; WERM_ODBC_DSN = $dsn; WERM_ODBC_DRIVER = $null
    WERM_DATABASE_PATH = (Join-Path $work 'gui.db'); WERM_WORD_TEMPLATE = $null
}
$saved = @{}
$log = Join-Path $OutputDirectory 'output.txt'
try {
    New-Item -Path $dsnKey -Force | Out-Null
    Set-ItemProperty -LiteralPath $dsnKey -Name Driver -Value $DriverPath
    foreach ($name in $values.Keys) {
        $saved[$name] = [Environment]::GetEnvironmentVariable($name)
        [Environment]::SetEnvironmentVariable($name, $values[$name])
    }
    & $Wfc run (Join-Path $repositoryRoot 'src\Werm.vbp') --gui `
        --ui-script (Join-Path $repositoryRoot 'tests\gui-smoke.ui') `
        --screenshots $OutputDirectory *>&1 | Out-File -LiteralPath $log -Encoding utf8
    $exitCode = $LASTEXITCODE
    $settingsSaved = Test-Path -LiteralPath (Join-Path $work 'WERM\settings.xml') -PathType Leaf
    # The second start: no question, the saved database.
    $again = Join-Path $work 'again.ui'
    Set-Content -LiteralPath $again -Encoding ascii -Value @(
        'wait 1500', 'get frmMain.lblStatus caption',
        'get frmMain.fraPrint visible', 'close frmMain')
    $secondOutput = (& $Wfc run (Join-Path $repositoryRoot 'src\Werm.vbp') --gui --ui-script $again *>&1) -join "`n"
    if ($LASTEXITCODE -ne 0) { $exitCode = $LASTEXITCODE }
}
finally {
    foreach ($name in $saved.Keys) { [Environment]::SetEnvironmentVariable($name, $saved[$name]) }
    Remove-Item -LiteralPath $dsnKey -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
$output = Get-Content -Raw -LiteralPath $log
Write-Host $output
Write-Host "-- second start`n$secondOutput"
if (-not $settingsSaved) {
    throw 'The GUI smoke test failed: the first start did not save the settings.'
}
if (-not $secondOutput.Contains('frmMain.lblStatus.caption = Ready. Database:') -or
    -not $secondOutput.Contains('frmMain.fraPrint.visible = True')) {
    throw 'The GUI smoke test failed: the second start did not open on the saved database.'
}
$missing = @(@(
    'frmSetup.visible = True',
    'frmSetup.txtSetupPassword.passwordchar = *',
    'frmSetup.txtSetupPassword.passwordchar = ',
    'frmMain.txtMaintenancePassword.passwordchar = *',
    'frmMain.txtMaintenancePassword.passwordchar = ',
    'The password confirmation does not match.',
    'Maintenance password initialized. Ready. Database:',
    'frmMain.fraDatabase.visible = True',
    'frmMain.fraMaintenance.visible = True',
    'frmMain.cboOdbcDriver.enabled = False',
    'Connection succeeded and the WERM schema is valid.',
    'Maintenance unlocked for Pat.',
    'Product save completed;',
    'Customer saved.',
    'frmMain.txtCustomerId.text = 1',
    'Price save completed;',
    'frmMain.lstAuditHistory.listcount = 14',
    'frmMain.fraMaintenance.visible = True',
    'frmMain.cmdSavePrice.enabled = False',
    'Maintenance locked.',
    'frmProductSearch.lstProducts.listcount = 1',
    'frmMain.fraPrint.visible = True',
    'frmMain.txtPrintPlu.text = 0042',
    'Choose a Word label template before printing.') | Where-Object { -not $output.Contains($_) })
if ($exitCode -ne 0 -or $missing.Count -gt 0) {
    throw "The GUI smoke test failed (exit $exitCode). Not reported: $($missing -join ' | ')"
}
# The first page is painted in the form's color, not white (WFC before 0.9.10).
Add-Type -AssemblyName System.Drawing
$picture = [Drawing.Bitmap]::new((Join-Path $OutputDirectory 'frmMain-shown.png'))
try {
    $color = $picture.GetPixel([int]($picture.Width * 0.7), [int]($picture.Height * 0.6))
}
finally {
    $picture.Dispose()
}
if ($color.R -eq 255 -and $color.G -eq 255 -and $color.B -eq 255) {
    throw 'The GUI smoke test failed: the first page is painted white.'
}
Write-Host "GUI smoke test passed. Screenshots: $OutputDirectory"
