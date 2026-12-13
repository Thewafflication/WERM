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

# Builds and structurally checks the WPM package werm-<arch>-<version>.zip from
# out\bin\<arch> (tools\Build-Werm.ps1) and the SQLite ODBC driver
# (tools\Build-SqliteOdbc.ps1). It installs into
# %ProgramFiles%\WERM\<version>\<arch>, registers its versioned ODBC driver,
# which Werm.config names, and sets WERM_HOME.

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

$programDirectory = Join-Path $repositoryRoot "out\bin\$Architecture"
if (-not (Test-Path -LiteralPath (Join-Path $programDirectory 'Werm.exe') -PathType Leaf)) {
    throw "Build WERM before packaging it (tools\Build-Werm.ps1). Missing: $programDirectory\Werm.exe"
}
# The program must carry WERM's identity and be a native x64 image.
$programPath = Join-Path $programDirectory 'Werm.exe'
$identity = (Get-Item -LiteralPath $programPath).VersionInfo
# VB6 writes a file version as Major.Minor.0.Revision: 0.1.1 is 0.1.0.1.
$major, $minor, $revision = $Version.Split('-')[0].Split('.')
if ($identity.ProductName -ne 'Waughtal Enterprise Resource Management' -or
    $identity.FileVersion -ne "$major.$minor.0.$revision") {
    throw "Werm.exe identifies itself as '$($identity.ProductName)' $($identity.FileVersion), not WERM $Version."
}
$image = [IO.File]::ReadAllBytes($programPath)
$machine = [BitConverter]::ToUInt16($image, [BitConverter]::ToInt32($image, 0x3C) + 4)
if ($machine -ne 0x8664) {
    throw ('Werm.exe is not an x64 image (machine 0x{0:X4}).' -f $machine)
}
$driverSourceDirectory = Join-Path $repositoryRoot "out\dependencies\sqlite-odbc\$Architecture"
if (-not (Test-Path -LiteralPath (Join-Path $driverSourceDirectory 'sqlite3odbc.dll') -PathType Leaf)) {
    throw "Build the SQLite ODBC driver first (tools\Build-SqliteOdbc.ps1 -Architecture $Architecture)."
}

$staging = Join-Path $repositoryRoot "out\package-stage\$Architecture"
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
    (Join-Path $payload 'docs'),
    (Join-Path $payload 'docs\examples')
) | Out-Null

Copy-Item -LiteralPath (Join-Path $programDirectory 'Werm.exe') -Destination $payload
Copy-Item -LiteralPath (Join-Path $programDirectory 'Werm.ico') -Destination $payload
Copy-Item -Path (Join-Path $repositoryRoot 'database\migrations\*.sql') `
    -Destination (Join-Path $payload 'database\migrations')
Copy-Item -LiteralPath (Get-ChildItem -LiteralPath $driverSourceDirectory -File).FullName `
    -Destination (Join-Path $payload 'drivers')
foreach ($tool in 'install-werm-database.wsh', 'Install-WermDatabase.ps1',
        'Install-SqliteOdbcDriver.ps1', 'Set-WermStartMenuShortcut.ps1') {
    Copy-Item -LiteralPath (Join-Path $repositoryRoot "tools\$tool") -Destination (Join-Path $payload 'tools')
}
foreach ($document in 'database-installation.md', 'word-template-contract.md',
        'workstation-configuration.md', 'third-party-notices.md') {
    Copy-Item -LiteralPath (Join-Path $repositoryRoot "docs\$document") `
        -Destination (Join-Path $payload 'docs')
}
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'docs\examples\werm-59x190-test-label.docx') `
    -Destination (Join-Path $payload 'docs\examples')
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'docs\package-readme.md') `
    -Destination (Join-Path $payload 'README.md')

# The program's default ODBC driver is the one this package registers.
$driverName = "WERM $Version SQLite3 ODBC Driver 0.99991 ($Architecture)"
[xml] $config = Get-Content -Raw -LiteralPath (Join-Path $repositoryRoot 'src\Werm.config')
$driverSetting = $config.configuration.appSettings.add |
    Where-Object { $_.key -eq 'OdbcDriverName' } | Select-Object -First 1
if ($null -eq $driverSetting) {
    throw 'src\Werm.config does not contain OdbcDriverName.'
}
$driverSetting.value = $driverName
$config.Save((Join-Path $payload 'Werm.config'))

$sourceRevision = $env:GITHUB_SHA
if ([string]::IsNullOrWhiteSpace($sourceRevision)) {
    $sourceRevision = (& git -C $repositoryRoot rev-parse HEAD).Trim()
}
Set-Content -LiteralPath (Join-Path $metadataDirectory 'package.txt') -Encoding ascii -Value @(
    'name=werm',
    "version=$Version",
    "arch=$Architecture",
    'debug=false',
    'description=Waughtal Enterprise Resource Management label printing application',
    'maintainer=Jordan Waughtal',
    'homepage=https://github.com/Thewafflication/WERM',
    'repository=https://github.com/Thewafflication/WERM',
    'license=GPL-3.0-or-later',
    "source-revision=$sourceRevision"
)
Set-Content -LiteralPath (Join-Path $metadataDirectory 'wpmignore.txt') -Value ".wpm/`n" -Encoding ascii

$installDirectory = "%ProgramFiles%\WERM\$Version\$Architecture"
$driverCommand = 'powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%WERM_DEST%\tools\Install-SqliteOdbcDriver.ps1" -Action {0} -Architecture {1} -DriverPath "%WERM_DEST%\drivers\sqlite3odbc.dll" -WermVersion {2} >nul || exit /b 1'
$shortcutCommand = 'powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%WERM_DEST%\tools\Set-WermStartMenuShortcut.ps1" -Action {0} -TargetPath "%WERM_DEST%\Werm.exe" >nul || exit /b 1'
$environmentKey = 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment'
Set-Content -LiteralPath (Join-Path $metadataDirectory 'install.cmd') -Encoding ascii -Value @(
    '@echo off',
    'setlocal',
    ('set "WERM_DEST={0}"' -f $installDirectory),
    'if not exist "%WERM_DEST%" mkdir "%WERM_DEST%" || exit /b 1',
    'xcopy "%~dp0..\payload\*" "%WERM_DEST%\" /E /I /Q /Y >nul || exit /b 1',
    ($driverCommand -f 'Install', $Architecture, $Version),
    ('reg add "{0}" /v WERM_HOME /t REG_EXPAND_SZ /d "%WERM_DEST%" /f >nul || exit /b 1' -f $environmentKey),
    ($shortcutCommand -f 'Create'),
    'exit /b 0'
)
Set-Content -LiteralPath (Join-Path $metadataDirectory 'remove.cmd') -Encoding ascii -Value @(
    '@echo off',
    'setlocal',
    ('set "WERM_DEST={0}"' -f $installDirectory),
    ($shortcutCommand -f 'Remove'),
    ('if exist "%WERM_DEST%\drivers\sqlite3odbc.dll" ' + ($driverCommand -f 'Remove', $Architecture, $Version)),
    'if exist "%WERM_DEST%" rmdir /S /Q "%WERM_DEST%" || exit /b 1',
    'set "WERM_CURRENT="',
    ('for /f "tokens=2,*" %%A in (''reg query "{0}" /v WERM_HOME 2^>nul'') do set "WERM_CURRENT=%%B"' -f $environmentKey),
    ('if /I "%WERM_CURRENT%"=="%WERM_DEST%" reg delete "{0}" /v WERM_HOME /f >nul 2>&1' -f $environmentKey),
    'exit /b 0'
)

$arguments = @('build', $staging, $resolvedOutputDirectory)
if (-not [string]::IsNullOrWhiteSpace($SigningKey)) {
    $arguments += @('--sign', (Resolve-Path -LiteralPath $SigningKey).Path)
}
& $WpmPath @arguments | Out-Host
if ($LASTEXITCODE -ne 0) {
    throw "WPM failed to build the $Architecture package."
}
$packagePath = Join-Path $resolvedOutputDirectory "werm-$Architecture-$Version.zip"
if (-not (Test-Path -LiteralPath $packagePath -PathType Leaf)) {
    throw "WPM did not produce the expected package: $packagePath"
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::OpenRead($packagePath)
try {
    $entries = @{}
    foreach ($entry in $archive.Entries) {
        $entries[$entry.FullName.Replace('\', '/')] = $entry.Length
    }
    foreach ($requiredEntry in @(
        'payload/Werm.exe',
        'payload/Werm.ico',
        'payload/Werm.config',
        'payload/drivers/sqlite3odbc.dll',
        'payload/drivers/sqliteodbc-license.terms',
        'payload/drivers/dependency-manifest.json',
        'payload/database/migrations/0001-initial-schema.sql',
        'payload/tools/install-werm-database.wsh',
        'payload/tools/Install-WermDatabase.ps1',
        'payload/tools/Install-SqliteOdbcDriver.ps1',
        'payload/tools/Set-WermStartMenuShortcut.ps1',
        'payload/docs/third-party-notices.md',
        'payload/docs/word-template-contract.md',
        'payload/docs/workstation-configuration.md',
        'payload/README.md',
        '.wpm/package.txt',
        '.wpm/install.cmd',
        '.wpm/remove.cmd',
        '.wpm/index.csv')) {
        if (-not $entries.ContainsKey($requiredEntry) -or $entries[$requiredEntry] -eq 0) {
            throw "WPM package is missing a required entry: $requiredEntry"
        }
    }
} finally {
    $archive.Dispose()
}
Get-Item -LiteralPath $packagePath
