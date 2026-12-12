[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Version,
    [Parameter(Mandatory)] [string] $BaseVersion,
    [Parameter(Mandatory)] [string] $Tag,
    [Parameter(Mandatory)] [string] $Repository,
    [Parameter(Mandatory)] [string] $SourceRevision,

    # The package is signed by the key in release_keys\werm-release.public.
    [switch] $Signed,

    [Parameter(Mandatory)] [string] $OutputPath
)

# Writes the notes of a GitHub release: what it is, how to install it, and the
# manual tests that were waived or are still open, taken from
# docs\releases\<version>-manual-results.json so the notes cannot omit them.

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
    'Needs 64-bit Windows and 64-bit Microsoft Word. The package brings its own SQLite ODBC driver and registers it. From an administrator prompt:',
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

$manualPath = Join-Path $repositoryRoot "docs\releases\$BaseVersion-manual-results.json"
if (Test-Path -LiteralPath $manualPath -PathType Leaf) {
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
}
$lines += @('', '**First start**', '', 'WERM offers to create its database. Accept, or choose another file, then set the maintenance password it asks for. That is all the setup there is; the Database configuration tab is only for changing it later.')
$lines += @('', "Built and tested by GitHub Actions from $SourceRevision. Results are in ``werm-$Version-test-report.md``.")
New-Item -ItemType Directory -Force -Path (Split-Path -Parent ([IO.Path]::GetFullPath($OutputPath))) | Out-Null
$lines -join "`n" | Set-Content -LiteralPath $OutputPath -Encoding utf8
