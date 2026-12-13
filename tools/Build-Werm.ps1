[CmdletBinding()]
param(
    [ValidateSet('x64')]
    [string] $Architecture = 'x64',

    # A wfc.exe to use. Without it the pinned release is downloaded
    # (tools\Get-Wfc.ps1).
    [string] $Wfc,

    # The oldest WFC version WERM builds with.
    [string] $WfcVersion = '0.9.10'
)

# Builds WERM (src\Werm.vbp) with WFC into out\bin\<arch>\Werm.exe, with the
# migration and Werm.config beside it, and returns the program path.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repositoryRoot = Split-Path -Parent $PSScriptRoot
if (-not $Wfc) {
    $Wfc = & (Join-Path $PSScriptRoot 'Get-Wfc.ps1') -Architecture $Architecture
}

$versionLine = (& $Wfc --version 2>&1 | Select-Object -First 1) -as [string]
if ($versionLine -notmatch '^wfc (\d+\.\d+\.\d+)') {
    throw "Could not read the version of '$Wfc' ($versionLine)."
}
if ([version]$Matches[1] -lt [version]$WfcVersion) {
    throw "WERM needs WFC $WfcVersion or later; '$Wfc' is $($Matches[1])."
}
Write-Host "Building with $versionLine ($Wfc)"

$output = Join-Path $repositoryRoot "out\bin\$Architecture"
$migrations = Join-Path $output 'database\migrations'
New-Item -ItemType Directory -Force -Path $migrations | Out-Null
$resourceCompiler = Get-Command rc.exe -ErrorAction SilentlyContinue |
    Select-Object -First 1 -ExpandProperty Source
if (-not $resourceCompiler) {
    $windowsKits = Join-Path `
        ([Environment]::GetFolderPath([Environment+SpecialFolder]::ProgramFilesX86)) `
        'Windows Kits\10\bin'
    if (Test-Path -LiteralPath $windowsKits -PathType Container) {
        foreach ($kit in (Get-ChildItem -LiteralPath $windowsKits -Directory |
                Where-Object Name -Match '^\d+(?:\.\d+){2,3}$' |
                Sort-Object { [version]$_.Name } -Descending)) {
            $candidate = Join-Path $kit.FullName "$Architecture\rc.exe"
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                $resourceCompiler = $candidate
                break
            }
        }
    }
}
if (-not $resourceCompiler) {
    throw 'The Windows SDK resource compiler rc.exe is required to build WERM.'
}
$resource = Join-Path $repositoryRoot 'src\Werm.res'
Push-Location (Join-Path $repositoryRoot 'src')
try {
    & $resourceCompiler /nologo /fo $resource 'Werm.rc'
    if ($LASTEXITCODE -ne 0) {
        throw "rc.exe failed with exit code $LASTEXITCODE."
    }
}
finally {
    Pop-Location
}
if (-not (Test-Path -LiteralPath $resource -PathType Leaf)) {
    throw "rc.exe did not produce the application icon resource: $resource"
}
$program = Join-Path $output 'Werm.exe'
& $Wfc build (Join-Path $repositoryRoot 'src\Werm.vbp') -o $program --gui --native
if ($LASTEXITCODE -ne 0) {
    throw "wfc build failed with exit code $LASTEXITCODE."
}
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'database\migrations\0001-initial-schema.sql') `
    -Destination $migrations -Force
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'src\Werm.config') -Destination $output -Force
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'src\Werm.ico') -Destination $output -Force
return $program
