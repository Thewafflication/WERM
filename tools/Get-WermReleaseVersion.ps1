[CmdletBinding()]
param(
    # The git ref being built (GITHUB_REF in Actions), e.g. refs/tags/v0.1.0.
    [string] $Ref = $env:GITHUB_REF,

    # The Actions run number, for the version of an untagged build.
    [string] $RunNumber = $env:GITHUB_RUN_NUMBER,

    # Appends WERM_VERSION, WERM_BASE_VERSION, WERM_RELEASE_TAG and
    # WERM_PRERELEASE to this file (GITHUB_ENV in Actions).
    [string] $EnvironmentFile
)

# Decides the version a build packages and, for a tag, checks the tag.
#
# - A tag v<major>.<minor>.<patch>[-<prerelease>] releases that version. Its
#   <major>.<minor>.<patch> must equal the AssemblyInformationalVersion in
#   src\Werm.VersionInfo.cs, so the tag and the program agree.
# - Anything else (a branch or pull request) builds <project version>-ci.<run>.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repositoryRoot = Split-Path -Parent $PSScriptRoot
$versionInfo = Get-Content -Raw -LiteralPath (Join-Path $repositoryRoot 'src\Werm.VersionInfo.cs')
if ($versionInfo -notmatch 'AssemblyInformationalVersion\("(?<version>[0-9]+\.[0-9]+\.[0-9]+)"\)') {
    throw 'src\Werm.VersionInfo.cs has no AssemblyInformationalVersion.'
}
$projectVersion = $Matches.version

$tag = ''
$prerelease = $false
if ($Ref -and $Ref.StartsWith('refs/tags/')) {
    $tag = $Ref.Substring('refs/tags/'.Length)
    if ($tag -notmatch '^v(?<base>[0-9]+\.[0-9]+\.[0-9]+)(?:-(?<pre>[0-9A-Za-z.-]+))?$') {
        throw "The tag '$tag' is not a release tag (v<major>.<minor>.<patch>[-<prerelease>])."
    }
    if ($Matches.base -ne $projectVersion) {
        throw "The tag '$tag' does not match the project version $projectVersion (src\Werm.VersionInfo.cs)."
    }
    $version = $tag.Substring(1)
    $prerelease = $Matches.ContainsKey('pre') -and $Matches.pre
}
else {
    if (-not $RunNumber) {
        $RunNumber = '0'
    }
    $version = "$projectVersion-ci.$RunNumber"
}

$result = [ordered]@{
    Version     = $version
    BaseVersion = $projectVersion
    Tag         = $tag
    Prerelease  = [bool]$prerelease
}
if ($EnvironmentFile) {
    @(
        "WERM_VERSION=$version",
        "WERM_BASE_VERSION=$projectVersion",
        "WERM_RELEASE_TAG=$tag",
        "WERM_PRERELEASE=$(([bool]$prerelease).ToString().ToLowerInvariant())"
    ) | Out-File -FilePath $EnvironmentFile -Encoding utf8 -Append
}
[pscustomobject]$result
