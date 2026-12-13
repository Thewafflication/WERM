[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9]+\.[0-9]+\.[0-9]+$')]
    [string] $Version,

    [string] $Tag = '',

    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9a-fA-F]{40}$')]
    [string] $SourceRevision,

    [string] $PolicyPath = 'docs\releases\manual-test-policy.json',

    [string] $OutputPath = 'out\release-evidence\manual-results.json'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot

if ($Tag -and $Tag -notmatch ("^v" + [regex]::Escape($Version) + "(?:-[0-9A-Za-z.-]+)?$")) {
    throw "Tag '$Tag' does not identify base version $Version."
}

function Resolve-RepositoryPath {
    param([string] $Path)

    if ([IO.Path]::IsPathRooted($Path)) {
        return [IO.Path]::GetFullPath($Path)
    }
    return [IO.Path]::GetFullPath((Join-Path $repositoryRoot $Path))
}

$policyFile = Resolve-RepositoryPath $PolicyPath
if (-not (Test-Path -LiteralPath $policyFile -PathType Leaf)) {
    throw "Manual test policy is missing: $policyFile"
}
$policy = Get-Content -LiteralPath $policyFile -Raw | ConvertFrom-Json
if ([string]::IsNullOrWhiteSpace([string] $policy.environment)) {
    throw 'Manual test policy must identify the manual-test environment.'
}
$policyResults = @($policy.results)
if ($policyResults.Count -eq 0) {
    throw 'Manual test policy contains no manual test results.'
}

$seenIds = @{}
$results = foreach ($result in $policyResults) {
    $id = [string] $result.id
    $status = [string] $result.status
    if ([string]::IsNullOrWhiteSpace($id) -or $seenIds.ContainsKey($id)) {
        throw "Manual test policy has a missing or duplicate test ID: $id"
    }
    $seenIds[$id] = $true
    if ($status -notin @(
        'Pass', 'Fail', 'Blocked', 'Inconclusive', 'Not run', 'Not applicable', 'Waived')) {
        throw "Manual test policy has an invalid status for $id`: $status"
    }
    if ($status -ne 'Pass' -and [string]::IsNullOrWhiteSpace([string] $result.rationale)) {
        throw "Manual test policy has no rationale for non-passing test $id."
    }
    if ([string]::IsNullOrWhiteSpace([string] $result.evidence)) {
        throw "Manual test policy has no evidence description for $id."
    }

    [ordered]@{
        id = $id
        status = $status
        rationale = [string] $result.rationale
        evidence = [string] $result.evidence
    }
}

$output = Resolve-RepositoryPath $OutputPath
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $output) | Out-Null
[ordered]@{
    release = $Version
    tag = $Tag
    implementationSourceRevision = $SourceRevision.ToLowerInvariant()
    recordedAtUtc = [DateTimeOffset]::UtcNow.ToString('O')
    environment = [string] $policy.environment
    policyUpdatedAtUtc = [string] $policy.updatedAtUtc
    results = @($results)
} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $output -Encoding utf8

Get-Item -LiteralPath $output
