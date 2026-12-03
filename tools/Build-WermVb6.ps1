[CmdletBinding()]
param(
    [ValidateSet('x64')]
    [string] $Architecture = 'x64',

    # A wfc.exe to use. Without it the pinned release is downloaded
    # (tools\Get-Wfc.ps1).
    [string] $Wfc,

    # The WFC version the port requires.
    [string] $WfcVersion = '0.9.0'
)

# Builds the VB6 port (vb6\Werm.vbp) with WFC into out\vb6\<arch>\Werm.exe,
# with the migration and Werm.config beside it, and returns the program path.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repositoryRoot = Split-Path -Parent $PSScriptRoot
if (-not $Wfc) {
    $Wfc = & (Join-Path $PSScriptRoot 'Get-Wfc.ps1') -Architecture $Architecture -Version $WfcVersion
}

$versionLine = (& $Wfc --version 2>&1 | Select-Object -First 1) -as [string]
if ($versionLine -notmatch '^wfc (\d+\.\d+\.\d+)') {
    throw "Could not read the version of '$Wfc' ($versionLine)."
}
if ([version]$Matches[1] -lt [version]$WfcVersion) {
    throw "The VB6 port needs WFC $WfcVersion or later; '$Wfc' is $($Matches[1])."
}
Write-Host "Building with $versionLine ($Wfc)"

$output = Join-Path $repositoryRoot "out\vb6\$Architecture"
$migrations = Join-Path $output 'database\migrations'
New-Item -ItemType Directory -Force -Path $migrations | Out-Null
$program = Join-Path $output 'Werm.exe'
& $Wfc build (Join-Path $repositoryRoot 'vb6\Werm.vbp') -o $program --gui --native
if ($LASTEXITCODE -ne 0) {
    throw "wfc build failed with exit code $LASTEXITCODE."
}
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'database\migrations\0001-initial-schema.sql') `
    -Destination $migrations -Force
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'vb6\Werm.config') -Destination $output -Force
return $program
