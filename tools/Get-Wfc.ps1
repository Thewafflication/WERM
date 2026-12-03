[CmdletBinding()]
param(
    [ValidateSet('x64')]
    [string] $Architecture = 'x64',

    # The WFC release the VB6 port is built and tested with.
    [string] $Version = '0.9.0',

    # Where the release is unpacked (default out\tools\wfc-<version>).
    [string] $Destination
)

# Downloads the pinned WFC release from GitHub, checks its SHA-256 digest
# against the value pinned below, unpacks it and returns the path of wfc.exe.
# A release zip runs where it is unpacked; nothing is installed.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# SHA-256 of wfc-<arch>-<version>.zip as published in the release's
# SHA256SUMS. Add a version here before building with it.
$pinned = @{
    '0.9.0' = @{
        x64 = '5736cc0771829777552259c480f7664fae050fa1fdcad649d90bc7092a42785c'
    }
}

if (-not $pinned.ContainsKey($Version) -or -not $pinned[$Version].ContainsKey($Architecture)) {
    throw "WFC $Version ($Architecture) has no pinned digest in tools\Get-Wfc.ps1."
}
$expected = $pinned[$Version][$Architecture].ToLowerInvariant()

$repositoryRoot = Split-Path -Parent $PSScriptRoot
if (-not $Destination) {
    $Destination = Join-Path $repositoryRoot "out\tools\wfc-$Version"
}
$wfc = Join-Path $Destination "$Architecture\wfc.exe"
if (Test-Path -LiteralPath $wfc -PathType Leaf) {
    return $wfc
}

$name = "wfc-$Architecture-$Version.zip"
$archive = Join-Path ([IO.Path]::GetTempPath()) "$name.$PID"
try {
    Invoke-WebRequest -UseBasicParsing `
        -Uri "https://github.com/Thewafflication/wfc/releases/download/$Version/$name" `
        -OutFile $archive
    $actual = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $expected) {
        throw "WFC archive digest mismatch. Expected $expected; received $actual."
    }
    if (Test-Path -LiteralPath $Destination) {
        Remove-Item -LiteralPath $Destination -Recurse -Force
    }
    Expand-Archive -LiteralPath $archive -DestinationPath $Destination
}
finally {
    Remove-Item -LiteralPath $archive -ErrorAction SilentlyContinue
}
if (-not (Test-Path -LiteralPath $wfc -PathType Leaf)) {
    throw "The WFC $Version archive did not contain $Architecture\wfc.exe."
}
return $wfc
