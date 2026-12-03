[CmdletBinding()]
param(
    [ValidateSet('x64')]
    [string] $Architecture = 'x64',

    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?$')]
    [string] $Version,

    [string] $WpmPath,

    # A WPM private key to sign the package with (unsigned without it).
    [string] $SigningKey,

    [string] $OutputDirectory = 'out\packages'
)

# Builds the WPM package werm-vb6-<arch>-<version>.zip of the VB6 port from
# out\vb6\<arch> (tools\Build-WermVb6.ps1 builds it). It installs into
# %ProgramFiles%\WERM-VB6\<version>\<arch> and registers its own SQLite ODBC
# driver ("WERM <version>-vb6 SQLite3 ODBC Driver ..."), so it sits beside
# the C# package of the same version.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot

if ([string]::IsNullOrWhiteSpace($WpmPath)) {
    $WpmPath = Get-Command wpm.exe -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty Source
}
if ([string]::IsNullOrWhiteSpace($WpmPath) -or
    -not (Test-Path -LiteralPath $WpmPath -PathType Leaf)) {
    throw 'WPM was not found. Supply -WpmPath or install Waughtal Package Manager.'
}

$programDirectory = Join-Path $repositoryRoot "out\vb6\$Architecture"
if (-not (Test-Path -LiteralPath (Join-Path $programDirectory 'Werm.exe') -PathType Leaf)) {
    throw "Build the VB6 port first (tools\Build-WermVb6.ps1). Missing: $programDirectory\Werm.exe"
}
$driverSourceDirectory = Join-Path $repositoryRoot "out\dependencies\sqlite-odbc\$Architecture"
if (-not (Test-Path -LiteralPath (Join-Path $driverSourceDirectory 'sqlite3odbc.dll') -PathType Leaf)) {
    throw "Build the SQLite ODBC driver first (tools\Build-SqliteOdbc.ps1 -Architecture $Architecture)."
}

$staging = Join-Path $repositoryRoot "out\package-stage\vb6-$Architecture"
$payload = Join-Path $staging 'payload'
$metadataDirectory = Join-Path $staging '.wpm'
$resolvedOutputDirectory = if ([IO.Path]::IsPathRooted($OutputDirectory)) {
    [IO.Path]::GetFullPath($OutputDirectory)
} else {
    [IO.Path]::GetFullPath((Join-Path $repositoryRoot $OutputDirectory))
}
if (Test-Path -LiteralPath $staging) {
    Remove-Item -LiteralPath $staging -Recurse -Force
}
New-Item -ItemType Directory -Force -Path @(
    $payload, $metadataDirectory, $resolvedOutputDirectory,
    (Join-Path $payload 'database\migrations'),
    (Join-Path $payload 'drivers'),
    (Join-Path $payload 'tools'),
    (Join-Path $payload 'docs')
) | Out-Null

Copy-Item -LiteralPath (Join-Path $programDirectory 'Werm.exe') -Destination $payload
Copy-Item -Path (Join-Path $repositoryRoot 'database\migrations\*.sql') `
    -Destination (Join-Path $payload 'database\migrations')
Copy-Item -LiteralPath (Get-ChildItem -LiteralPath $driverSourceDirectory -File).FullName `
    -Destination (Join-Path $payload 'drivers')
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'tools\Install-SqliteOdbcDriver.ps1') `
    -Destination (Join-Path $payload 'tools')
foreach ($document in 'word-template-contract.md', 'workstation-configuration.md', 'third-party-notices.md') {
    Copy-Item -LiteralPath (Join-Path $repositoryRoot "docs\$document") `
        -Destination (Join-Path $payload 'docs')
}
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'vb6\README.md') `
    -Destination (Join-Path $payload 'README.md')

# The program's default ODBC driver is the one this package registers.
$driverVersion = "$Version-vb6"
$driverName = "WERM $driverVersion SQLite3 ODBC Driver 0.99991 ($Architecture)"
[xml] $config = Get-Content -Raw -LiteralPath (Join-Path $repositoryRoot 'vb6\Werm.config')
$driverSetting = $config.configuration.appSettings.add |
    Where-Object { $_.key -eq 'OdbcDriverName' } | Select-Object -First 1
if ($null -eq $driverSetting) {
    throw 'vb6\Werm.config does not contain OdbcDriverName.'
}
$driverSetting.value = $driverName
$config.Save((Join-Path $payload 'Werm.config'))

$sourceRevision = $env:GITHUB_SHA
if ([string]::IsNullOrWhiteSpace($sourceRevision)) {
    $sourceRevision = (& git -C $repositoryRoot rev-parse HEAD).Trim()
}
Set-Content -LiteralPath (Join-Path $metadataDirectory 'package.txt') -Encoding ascii -Value @(
    'name=werm-vb6',
    "version=$Version",
    "arch=$Architecture",
    'debug=false',
    'description=Waughtal Enterprise Resource Management label printing application (VB6 port, built with WFC)',
    'maintainer=Jordan Waughtal',
    'homepage=https://github.com/Thewafflication/WERM',
    'repository=https://github.com/Thewafflication/WERM',
    'license=GPL-3.0-or-later',
    "source-revision=$sourceRevision"
)
Set-Content -LiteralPath (Join-Path $metadataDirectory 'wpmignore.txt') -Value ".wpm/`n" -Encoding ascii

$installDirectory = "%ProgramFiles%\WERM-VB6\$Version\$Architecture"
$driverCommand = 'powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%WERM_DEST%\tools\Install-SqliteOdbcDriver.ps1" -Action {0} -Architecture {1} -DriverPath "%WERM_DEST%\drivers\sqlite3odbc.dll" -WermVersion {2} >nul || exit /b 1'
Set-Content -LiteralPath (Join-Path $metadataDirectory 'install.cmd') -Encoding ascii -Value @(
    '@echo off',
    'setlocal',
    ('set "WERM_DEST={0}"' -f $installDirectory),
    'if not exist "%WERM_DEST%" mkdir "%WERM_DEST%" || exit /b 1',
    'xcopy "%~dp0..\payload\*" "%WERM_DEST%\" /E /I /Q /Y >nul || exit /b 1',
    ($driverCommand -f 'Install', $Architecture, $driverVersion),
    'exit /b 0'
)
Set-Content -LiteralPath (Join-Path $metadataDirectory 'remove.cmd') -Encoding ascii -Value @(
    '@echo off',
    'setlocal',
    ('set "WERM_DEST={0}"' -f $installDirectory),
    ('if exist "%WERM_DEST%\drivers\sqlite3odbc.dll" ' + ($driverCommand -f 'Remove', $Architecture, $driverVersion)),
    'if exist "%WERM_DEST%" rmdir /S /Q "%WERM_DEST%" || exit /b 1',
    'exit /b 0'
)

$arguments = @('build', $staging, $resolvedOutputDirectory)
if ($SigningKey) {
    $arguments += @('--sign', (Resolve-Path -LiteralPath $SigningKey).Path)
}
& $WpmPath @arguments | Out-Host
if ($LASTEXITCODE -ne 0) {
    throw "WPM failed to build the VB6 $Architecture package."
}
$packagePath = Join-Path $resolvedOutputDirectory "werm-vb6-$Architecture-$Version.zip"
if (-not (Test-Path -LiteralPath $packagePath -PathType Leaf)) {
    throw "WPM did not produce the expected package: $packagePath"
}
Get-Item -LiteralPath $packagePath
