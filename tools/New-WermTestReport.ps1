[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9a-fA-F]{40}$')]
    [string]$SourceRevision,

    # The version the package carries (0.1.0, 0.1.0-rc.2, 0.1.0-ci.<run>).
    [Parameter(Mandatory)]
    [string]$Version,

    # XML results of the compiled execution (werm-test-results.xml).
    [Parameter(Mandatory)]
    [string]$CompiledResultsPath,

    # XML results of the WFC interpreter execution.
    [string]$InterpreterResultsPath,

    [Parameter(Mandatory)]
    [string]$PackagePath,

    [string[]]$IntegrationResultsPath = @(),

    [Parameter(Mandatory)]
    [string]$ManualResultsPath,

    [string]$WpmVersion = 'Unknown',

    [string]$WfcVersion = 'Unknown',

    [string]$OutputPath = 'out\release-evidence\werm-test-report.md',

    [string]$JsonOutputPath = 'out\release-evidence\werm-test-report.json'
)

# Combines the compiled and interpreted XML results, the integration JSON, the
# package identity, and the manual-result inventory into a Markdown and JSON
# test report for one source revision.

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$repositoryRoot = Split-Path -Parent $PSScriptRoot

function Resolve-ReportPath {
    param([string]$Path)

    if ([IO.Path]::IsPathRooted($Path)) {
        return [IO.Path]::GetFullPath($Path)
    }
    return [IO.Path]::GetFullPath((Join-Path $repositoryRoot $Path))
}

function Get-TestStatus {
    param([object[]]$Records)

    $statuses = @($Records | Select-Object -ExpandProperty Status -Unique)
    foreach ($candidate in @('Fail', 'Blocked', 'Inconclusive', 'Not run', 'Not applicable', 'Waived')) {
        if ($statuses -contains $candidate) {
            return $candidate
        }
    }
    return 'Pass'
}

$package = Resolve-ReportPath $PackagePath
$manualResults = Resolve-ReportPath $ManualResultsPath
$executions = New-Object 'System.Collections.Generic.List[object]'
$executions.Add([pscustomobject]@{ Name = 'x64 compiled'; Path = (Resolve-ReportPath $CompiledResultsPath) })
if ($InterpreterResultsPath) {
    $executions.Add([pscustomobject]@{ Name = 'x64 interpreter'; Path = (Resolve-ReportPath $InterpreterResultsPath) })
}
foreach ($path in @($package, $manualResults) + @($executions | ForEach-Object { $_.Path })) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required report input is missing: $path"
    }
}

$records = New-Object 'System.Collections.Generic.List[object]'
$timestamps = New-Object 'System.Collections.Generic.List[DateTimeOffset]'
foreach ($execution in $executions) {
    [xml]$document = Get-Content -LiteralPath $execution.Path -Raw
    if ([string]$document.testsuite.'source-revision' -ne $SourceRevision) {
        throw "Test evidence source revision does not match the report baseline: $($execution.Path)"
    }
    $timestamps.Add([DateTimeOffset]::Parse([string]$document.testsuite.timestamp))
    foreach ($case in $document.testsuite.testcase) {
        $records.Add([pscustomobject]@{
            Id = [string]$case.id
            Configuration = $execution.Name
            Status = if ($null -ne $case.SelectSingleNode('failure')) { 'Fail' } else { 'Pass' }
            Evidence = $execution.Path
        })
    }
}
$manual = Get-Content -LiteralPath $manualResults -Raw | ConvertFrom-Json
$timestamps.Add([DateTimeOffset]$manual.recordedAtUtc)
foreach ($result in $manual.results) {
    $records.Add([pscustomobject]@{
        Id = [string]$result.id
        Configuration = 'Controlled manual environment'
        Status = [string]$result.status
        Evidence = $manualResults
    })
}
foreach ($integrationPath in $IntegrationResultsPath) {
    $resolvedIntegration = Resolve-ReportPath $integrationPath
    if (-not (Test-Path -LiteralPath $resolvedIntegration -PathType Leaf)) {
        throw "Required integration result is missing: $resolvedIntegration"
    }
    $integration = Get-Content -LiteralPath $resolvedIntegration -Raw | ConvertFrom-Json
    if ([string] $integration.sourceRevision -ne $SourceRevision) {
        throw 'Integration evidence source revision does not match the report baseline.'
    }
    $records.Add([pscustomobject]@{
        Id = [string] $integration.id
        Configuration = "$([string] $integration.architecture) integration"
        Status = [string] $integration.status
        Evidence = $resolvedIntegration
    })
}

$statusNames = @('Pass', 'Waived', 'Fail', 'Blocked', 'Inconclusive', 'Not run', 'Not applicable')
$counts = [ordered]@{}
foreach ($status in $statusNames) {
    $counts[$status] = @($records | Where-Object { $_.Status -eq $status }).Count
}
$overall = if (@($records | Where-Object { $_.Status -ne 'Pass' }).Count -eq 0) {
    'Pass'
} elseif (@($records | Where-Object { $_.Status -notin @('Pass', 'Waived') }).Count -eq 0) {
    'Pass with waivers'
} else {
    'Fail'
}

$testRequirements = @{}
foreach ($file in Get-ChildItem (Join-Path $repositoryRoot 'docs\tests') -Filter 'tc-*.md') {
    $text = Get-Content -LiteralPath $file.FullName -Raw
    $testId = [regex]::Match($text, '(?m)^# (TC-\d{4}):').Groups[1].Value
    $testRequirements[$testId] = @([regex]::Matches($text, 'REQ-\d{4}') |
        ForEach-Object { $_.Value } | Sort-Object -Unique)
}
$coverageRows = New-Object 'System.Collections.Generic.List[object]'
foreach ($file in Get-ChildItem (Join-Path $repositoryRoot 'docs\requirements') -Filter 'req-*.md') {
    $text = Get-Content -LiteralPath $file.FullName -Raw
    $requirementId = [regex]::Match($text, '(?m)^# (REQ-\d{4}):').Groups[1].Value
    $testIds = @($testRequirements.Keys | Where-Object {
        $testRequirements[$_] -contains $requirementId
    } | Sort-Object)
    $requirementRecords = @($records | Where-Object { $testIds -contains $_.Id })
    $kinds = @()
    if (@($requirementRecords | Where-Object { $_.Configuration -like 'x64 compiled' -or $_.Configuration -like 'x64 interpreter' }).Count) { $kinds += 'automated XML' }
    if (@($requirementRecords | Where-Object { $_.Configuration -match ' integration$' }).Count) { $kinds += 'integration JSON' }
    if (@($requirementRecords | Where-Object { $_.Configuration -eq 'Controlled manual environment' }).Count) { $kinds += 'manual inventory' }
    $coverageRows.Add([pscustomobject]@{
        Requirement = $requirementId
        Tests = ($testIds -join ', ')
        Status = Get-TestStatus $requirementRecords
        Evidence = (($kinds -join ', ').Substring(0, 1).ToUpperInvariant() + ($kinds -join ', ').Substring(1))
    })
}

$packageDigest = (Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash.ToLowerInvariant()
$sorted = @($timestamps | Sort-Object)

$lines = New-Object 'System.Collections.Generic.List[string]'
$lines.Add("# WERM $Version Test Report")
$lines.Add('')
$lines.Add('**Content type:** Generated controlled test report')
$lines.Add('')
$lines.Add("**Report status:** Generated by CI; overall result $overall")
$lines.Add('')
$lines.Add("**Software baseline:** $Version at ``$SourceRevision``")
$lines.Add('')
$lines.Add("**Test baseline:** ``$SourceRevision``")
$lines.Add('')
$lines.Add("**Execution period:** $($sorted[0].ToUniversalTime().ToString('O')) through $($sorted[-1].ToUniversalTime().ToString('O'))")
$lines.Add('')
$lines.Add('**Approval:** See the release-readiness record')
$lines.Add('')
$lines.Add('## Purpose and Scope')
$lines.Add('')
$lines.Add('This report combines the compiled and WFC-interpreter executions of the')
$lines.Add('controlled automated tests, the real ODBC/WSH and WPM install integration')
$lines.Add('results, the package identity, and the manual-result inventory. Waived manual')
$lines.Add('tests are reported as Waived, with the owner''s rationale; they are not passes.')
$lines.Add('')
$lines.Add('## Tested Configuration')
$lines.Add('')
$lines.Add('| Attribute | Value |')
$lines.Add('| --- | --- |')
$lines.Add("| Source revision | ``$SourceRevision`` |")
$lines.Add("| Architecture | x64: controlled tests compiled and in the WFC interpreter; x64 WPM package |")
$lines.Add("| Operating system | $([Environment]::OSVersion.VersionString) |")
$lines.Add("| Toolchain | WFC $WfcVersion (VB6 projects src/Werm.vbp and tests/WermTests.vbp) |")
$lines.Add("| WPM | $WpmVersion |")
$lines.Add('| External dependencies | SQLite ODBC 0.99991 and WSH 1.4.0 are pinned integration inputs; Word, printer, and stock remain manual preconditions |')
$lines.Add('')
$lines.Add('## Result Summary')
$lines.Add('')
$lines.Add('| Status | Count |')
$lines.Add('| --- | ---: |')
foreach ($status in $statusNames) {
    $lines.Add("| $status | $($counts[$status]) |")
}
$lines.Add('')
$lines.Add("**Overall result:** $overall")
$lines.Add('')
$lines.Add('## Requirement Coverage')
$lines.Add('')
$lines.Add('| Requirement | Verification | Status | Evidence |')
$lines.Add('| --- | --- | --- | --- |')
foreach ($row in $coverageRows) {
    $lines.Add("| ``$($row.Requirement)`` | $($row.Tests) | $($row.Status) | $($row.Evidence) |")
}
$lines.Add('')
$lines.Add('## Detailed Results')
$lines.Add('')
$lines.Add('| Test | Configuration | Status | Evidence |')
$lines.Add('| --- | --- | --- | --- |')
foreach ($record in $records) {
    $lines.Add("| ``$($record.Id)`` | $($record.Configuration) | $($record.Status) | ``$([IO.Path]::GetFileName($record.Evidence))`` |")
}
$lines.Add('')
$lines.Add('## Deviations and Unresolved Issues')
$lines.Add('')
$deviations = @($manual.results | Where-Object { $_.status -ne 'Pass' })
if ($deviations.Count -eq 0) {
    $lines.Add('None.')
}
foreach ($result in $deviations) {
    $lines.Add("- ``$($result.id)`` — **$($result.status):** $($result.rationale)")
}
$lines.Add('')
$lines.Add('## Evidence Inventory')
$lines.Add('')
$lines.Add('| Evidence | Purpose | SHA-256 | Retention |')
$lines.Add('| --- | --- | --- | --- |')
foreach ($execution in $executions) {
    $lines.Add("| $([IO.Path]::GetFileName($execution.Path)) | $($execution.Name) controlled XML | $((Get-FileHash $execution.Path -Algorithm SHA256).Hash.ToLowerInvariant()) | CI artifact |")
}
$lines.Add("| $([IO.Path]::GetFileName($package)) | x64 WPM package | $packageDigest | CI artifact / release |")
$lines.Add("| $([IO.Path]::GetFileName($manualResults)) | Manual statuses and rationale | $((Get-FileHash $manualResults -Algorithm SHA256).Hash.ToLowerInvariant()) | Source baseline |")
foreach ($integrationPath in $IntegrationResultsPath) {
    $resolvedIntegration = Resolve-ReportPath $integrationPath
    $lines.Add("| $([IO.Path]::GetFileName($resolvedIntegration)) | Controlled integration result | $((Get-FileHash $resolvedIntegration -Algorithm SHA256).Hash.ToLowerInvariant()) | CI artifact |")
}

$resolvedOutput = Resolve-ReportPath $OutputPath
$resolvedJson = Resolve-ReportPath $JsonOutputPath
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $resolvedOutput) | Out-Null
$lines | Set-Content -LiteralPath $resolvedOutput -Encoding utf8

[ordered]@{
    generatedAtUtc = [DateTimeOffset]::UtcNow.ToString('O')
    sourceRevision = $SourceRevision
    version = $Version
    overallResult = $overall
    counts = $counts
    packages = @([ordered]@{ architecture = 'x64'; path = $package; sha256 = $packageDigest })
    coverage = $coverageRows.ToArray()
    results = $records.ToArray()
} | ConvertTo-Json -Depth 7 | Set-Content -LiteralPath $resolvedJson -Encoding utf8

Get-Item -LiteralPath $resolvedOutput
Get-Item -LiteralPath $resolvedJson
