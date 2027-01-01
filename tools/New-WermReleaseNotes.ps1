[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Version,
    [Parameter(Mandatory)] [string] $BaseVersion,
    [Parameter(Mandatory)] [string] $Tag,
    [Parameter(Mandatory)] [string] $Repository,
    [Parameter(Mandatory)] [string] $SourceRevision,

    [string] $ManualResultsPath,

    # The package is signed by the key in release_keys\werm-release.public.
    [switch] $Signed,

    [Parameter(Mandatory)] [string] $OutputPath
)

# Writes the notes of a GitHub release: what it is, how to install it, and the
# manual tests that were waived or are still open, taken from the generated
# inventory so the notes cannot omit them.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot

$allow = if ($Signed) { '' } else { ' --allow-unsigned' }
$kind = if ($Version.Contains('-')) { 'Pre-release, not an approved product release.' } else { '' }
$lines = @(
    "WERM $Version prints product labels through Microsoft Word from product, customer and price data in SQLite. It is a native Windows x64 program, built from VB6 sources with WFC. $kind".TrimEnd(),
    '',
    '**Install**',
    '',
    'Needs 64-bit Windows, 64-bit Microsoft Word, and the [Microsoft Visual C++ runtime (x64)](https://aka.ms/vs/17/release/vc_redist.x64.exe). Many PCs have the runtime already; without it WERM does not start. The package brings its own SQLite ODBC driver and registers it. From an administrator prompt:',
    '',
    '```powershell'
)
if ($Signed) {
    $lines += @(
        "Invoke-WebRequest https://github.com/$Repository/releases/latest/download/werm-release.public -OutFile werm-release.public",
        'wpm trust add werm-release.public')
}
$lines += @(
    "wpm repo add https://github.com/$Repository/releases/latest/download",
    'wpm update',
    "wpm install werm$allow",
    '```'
)
if ($Signed) {
    $lines += @('', 'The package is signed. The first two commands trust the WERM release key, and `wpm repo add` adds the WERM releases; you need those three only once. Later, `wpm update` finds each new release.')
} else {
    $lines += @('', 'The package is not signed, so `wpm` needs `--allow-unsigned`. `SHA256SUMS` lists the digest of the package.')
}

$manualPath = if ($ManualResultsPath) {
    if ([IO.Path]::IsPathRooted($ManualResultsPath)) {
        [IO.Path]::GetFullPath($ManualResultsPath)
    } else {
        [IO.Path]::GetFullPath((Join-Path $repositoryRoot $ManualResultsPath))
    }
} else {
    Join-Path $repositoryRoot "docs\releases\$BaseVersion-manual-results.json"
}
if (-not (Test-Path -LiteralPath $manualPath -PathType Leaf)) {
    throw "Manual results inventory is missing: $manualPath"
}
$manual = Get-Content -Raw -LiteralPath $manualPath | ConvertFrom-Json
$open = @($manual.results | Where-Object { $_.status -ne 'Pass' })
if ($open.Count -gt 0) {
    $lines += @('', '**Not tested by hand**', '')
    foreach ($result in $open) {
        $specification = Get-ChildItem (Join-Path $repositoryRoot 'docs\tests') `
            -Filter "$($result.id.ToLowerInvariant())-*.md" | Select-Object -First 1
        $title = if ($specification) {
            ((Get-Content -LiteralPath $specification.FullName -TotalCount 1) -replace '^# TC-\d+:\s*', '')
        } else { $result.id }
        $lines += "- $($result.id), $title`: $($result.status). $($result.evidence)"
    }
}
$lines += @(
    '',
    "**Changed in $BaseVersion**",
    '',
    'WERM is built with WFC 0.9.20 (0.1.5 used 0.9.15). A run-time error that ends the program is now shown in a message box. The database and the settings are unchanged.',
    '',
    '**First start**',
    '',
    'Use the first-run dialog to create or choose a database and initialize the maintenance password. Later, use the Database configuration page to change the database settings.',
    '',
    '**Product search and label template**',
    '',
    'On the Print label page, Search... finds active products by PLU or description. The package includes tagged sample Word templates for DYMO 30384 (59 x 190.5 mm), 30256 (58.7 x 101.6 mm), 30252 (28.6 x 88.9 mm), and 30334 (31.8 x 57.2 mm) stock. These are test examples; inspect the layout, printer settings, and actual stock before production use.'
)
$lines += @('', "Built and tested by GitHub Actions from $SourceRevision. Results are in ``werm-$Version-test-report.md``.")
New-Item -ItemType Directory -Force -Path (Split-Path -Parent ([IO.Path]::GetFullPath($OutputPath))) | Out-Null
$lines -join "`n" | Set-Content -LiteralPath $OutputPath -Encoding utf8
