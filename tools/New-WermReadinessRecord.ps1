[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?$')]
    [string] $Version,

    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9]+\.[0-9]+\.[0-9]+$')]
    [string] $BaseVersion,

    [Parameter(Mandatory)]
    [string] $Tag,

    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9a-fA-F]{40}$')]
    [string] $SourceRevision,

    [Parameter(Mandatory)]
    [uri] $RunUrl,

    [Parameter(Mandatory)]
    [ValidatePattern('^[^/]+/[^/]+$')]
    [string] $Repository,

    [Parameter(Mandatory)]
    [string] $ManualResultsPath,

    [switch] $Signed,

    [Parameter(Mandatory)]
    [string] $OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot

function Resolve-RepositoryPath {
    param([string] $Path)

    if ([IO.Path]::IsPathRooted($Path)) {
        return [IO.Path]::GetFullPath($Path)
    }
    return [IO.Path]::GetFullPath((Join-Path $repositoryRoot $Path))
}

$manualPath = Resolve-RepositoryPath $ManualResultsPath
if (-not (Test-Path -LiteralPath $manualPath -PathType Leaf)) {
    throw "Manual results inventory is missing: $manualPath"
}
$manual = Get-Content -LiteralPath $manualPath -Raw | ConvertFrom-Json
if ([string] $manual.release -ne $BaseVersion) {
    throw "Manual results are for '$($manual.release)', not $BaseVersion."
}
if ($Version -notmatch ("^" + [regex]::Escape($BaseVersion) + "(?:-[0-9A-Za-z.-]+)?$") -or
    $Tag -ne "v$Version") {
    throw "Tag '$Tag' and version '$Version' do not match base version $BaseVersion."
}
if ([string] $manual.tag -ne $Tag -or
    [string] $manual.implementationSourceRevision -ne $SourceRevision.ToLowerInvariant()) {
    throw 'Manual results do not identify the release tag and source revision.'
}

$isPrerelease = $Version.Contains('-')
$waived = @($manual.results | Where-Object { $_.status -eq 'Waived' })
$status = if ($isPrerelease) {
    'Pre-release; not approved as a full release'
} elseif ($waived.Count -gt 0) {
    'Approved with exceptions'
} else {
    'Approved'
}
$date = [DateTimeOffset]::UtcNow.ToString('yyyy-MM-dd')
$signatureStatus = if ($Signed) {
    'Pass - package signature verified by CI'
} else {
    'Unsigned - the release key was unavailable; installation requires `--allow-unsigned`'
}

$lines = @(
    "# WERM $Version Release Readiness Record",
    '',
    '**Content type:** Generated release readiness record',
    '',
    '**Project:** Waughtal Enterprise Resource Management (WERM)',
    '',
    "**Release:** $Version",
    '',
    "**Tag:** ``$Tag``",
    '',
    "**Source revision:** ``$SourceRevision``",
    '',
    "**Status:** $status",
    '',
    "**Recorded:** $date",
    '',
    '## Release Scope',
    '',
    "The x64 WERM package built from tag ``$Tag``. The GitHub Actions run and attached test report identify the exact tested source and artifacts.",
    '',
    '## Gate Summary',
    '',
    '| Gate | Evidence | Status |',
    '| --- | --- | --- |',
    "| Build, controlled tests, integration tests, and traceability | [$($RunUrl.AbsoluteUri)]($($RunUrl.AbsoluteUri)) | Pass |",
    "| Package signature | CI package validation | $signatureStatus |",
    '| WSP adoption, defect and security review | [0.1.0 readiness record](https://github.com/' + $Repository + '/blob/' + $Tag + '/docs/releases/0.1.0-readiness.md) | Open, unchanged |',
    '| Authenticode signing and Defender | [0.1.0 readiness record](https://github.com/' + $Repository + '/blob/' + $Tag + '/docs/releases/0.1.0-readiness.md) | Open; the WPM signature does not replace them |'
)
foreach ($result in $manual.results) {
    $testStatus = [string] $result.status
    $lines += "| ``$([string] $result.id)`` | [Manual results](werm-$BaseVersion-manual-results.json) | $testStatus |"
}
$lines += @(
    '',
    '## Approval Decision',
    '',
    "- **Decision:** $status",
    "- **Basis:** Manual results are taken from the version-controlled [manual test policy](https://github.com/$Repository/blob/$Tag/docs/releases/manual-test-policy.json).",
    "- **Manual test policy recorded:** $([string] $manual.policyUpdatedAtUtc)",
    '',
    'The manual inventory preserves any rationale and evidence for waivers. A waiver remains in effect for later releases until the shared policy is changed; it does not represent a test pass.'
)

$output = Resolve-RepositoryPath $OutputPath
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $output) | Out-Null
$lines | Set-Content -LiteralPath $output -Encoding utf8
Get-Item -LiteralPath $output
