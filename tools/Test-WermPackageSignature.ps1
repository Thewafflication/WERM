[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string] $PackagePath,

    [Parameter(Mandatory)]
    [string] $WpmPath,

    # The public key WERM packages are signed with.
    [string] $PublicKeyPath
)

# Checks that a WERM package is signed with the release key: the key in the
# package's signature is the one committed in release_keys\werm-release.public,
# and wpm verify accepts the package once that key is trusted. Only public
# material is read. The key stays trusted by this WPM afterwards.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
if (-not $PublicKeyPath) {
    $PublicKeyPath = Join-Path $repositoryRoot 'release_keys\werm-release.public'
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $PackagePath).Path)
try {
    $entry = $archive.Entries | Where-Object { $_.FullName.Replace('\', '/') -eq '.wpm/signature.json' }
    if (-not $entry) {
        throw "The package is not signed: $PackagePath"
    }
    $reader = [IO.StreamReader]::new($entry.Open())
    try { $signature = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
}
finally {
    $archive.Dispose()
}
Write-Host "Signed by key $($signature.key_id), public key $($signature.public_key)"

if (-not (Test-Path -LiteralPath $PublicKeyPath -PathType Leaf)) {
    throw "The package is signed, but $PublicKeyPath does not exist to check it against."
}
$expected = (Get-Content -LiteralPath $PublicKeyPath) -match '^public-key=' |
    ForEach-Object { $_.Substring('public-key='.Length).Trim() } | Select-Object -First 1
if ($signature.public_key -ne $expected) {
    throw "The package is signed with another key than $PublicKeyPath."
}
& $WpmPath trust add (Resolve-Path -LiteralPath $PublicKeyPath).Path | Out-Host
if ($LASTEXITCODE -ne 0) {
    throw "wpm trust add failed ($LASTEXITCODE)."
}
& $WpmPath verify (Resolve-Path -LiteralPath $PackagePath).Path | Out-Host
if ($LASTEXITCODE -ne 0) {
    throw "wpm verify rejected the package ($LASTEXITCODE)."
}
Write-Host 'The package signature is valid.'
