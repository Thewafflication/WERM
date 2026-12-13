[CmdletBinding()]
param(
    # The version being released, e.g. 0.1.0 or 0.1.0-rc.1.
    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?$')]
    [string] $Version,

    [string] $ManualResultsPath
)

# The release gate of a tagged build. A pre-release (a version with a suffix,
# such as 0.1.0-rc.1) always passes: it is published as a GitHub pre-release.
# A full release passes only when its generated manual-results inventory
# records every manual test as Pass, or as Waived with the owner's rationale.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Version.Contains('-')) {
    Write-Host "Release gate: $Version is a pre-release; it is published as a GitHub pre-release."
    return
}

$repositoryRoot = Split-Path -Parent $PSScriptRoot
$manualResults = if ($ManualResultsPath) {
    if ([IO.Path]::IsPathRooted($ManualResultsPath)) {
        [IO.Path]::GetFullPath($ManualResultsPath)
    } else {
        [IO.Path]::GetFullPath((Join-Path $repositoryRoot $ManualResultsPath))
    }
} else {
    Join-Path $repositoryRoot "docs\releases\$Version-manual-results.json"
}
if (-not (Test-Path -LiteralPath $manualResults -PathType Leaf)) {
    throw "Release gate: manual results inventory $manualResults does not exist, so $Version cannot be released. Tag a pre-release (v$Version-rc.1) instead."
}
$record = Get-Content -Raw -LiteralPath $manualResults | ConvertFrom-Json
if ($record.release -ne $Version) {
    throw "Release gate: $manualResults is for release '$($record.release)', not $Version."
}
$results = @($record.results)
if ($results.Count -eq 0) {
    throw "Release gate: $manualResults records no manual tests."
}
$open = @($results | Where-Object { $_.status -notin @('Pass', 'Waived') })
if ($open.Count -gt 0) {
    $list = ($open | ForEach-Object { "$($_.id) ($($_.status))" }) -join ', '
    throw "Release gate: $Version is not approved; manual tests not passed: $list. Tag a pre-release (v$Version-rc.1) instead."
}
$waived = @($results | Where-Object { $_.status -eq 'Waived' })
foreach ($result in $waived) {
    if ([string]::IsNullOrWhiteSpace([string]$result.rationale)) {
        throw "Release gate: the waiver of $($result.id) has no rationale."
    }
    Write-Host "Release gate: $($result.id) waived: $($result.rationale)"
}
Write-Host "Release gate: every manual test of $Version passed or was waived."
