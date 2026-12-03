[CmdletBinding()]
param(
    # Appends WPM_EXE and WPM_DATA_DIR to this file (GITHUB_ENV in Actions).
    [string] $EnvironmentFile
)

# Installs the pinned Waughtal Package Manager release on a CI runner, after
# checking its SHA-256 digest, and returns the path of wpm.exe.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$version = '1.0.17'
$expected = '7ad65ab64f62a26a638356fa475c0584d44d81d7bf6a8e77c298aa4f92d9ccaa'
$temp = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [IO.Path]::GetTempPath() }
$archive = Join-Path $temp "wpm-x64-$version.zip"
$destination = Join-Path $temp "wpm-$version"

Invoke-WebRequest -UseBasicParsing `
    -Uri "https://github.com/Thewafflication/wpm/releases/download/$version/wpm-x64-$version.zip" `
    -OutFile $archive
$actual = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
if ($actual -ne $expected) {
    throw "WPM archive digest mismatch. Expected $expected; received $actual."
}
Expand-Archive -LiteralPath $archive -DestinationPath $destination -Force
& (Join-Path $destination 'setup.cmd') (Join-Path $destination 'wpm.exe') | Out-Host
if ($LASTEXITCODE -ne 0) {
    throw "WPM setup failed with exit code $LASTEXITCODE."
}
$wpm = Join-Path $env:ProgramFiles 'WPM\wpm.exe'
if (-not (Test-Path -LiteralPath $wpm -PathType Leaf)) {
    throw 'WPM setup did not install wpm.exe.'
}
if ($EnvironmentFile) {
    @("WPM_DATA_DIR=$temp\wpm-data", "WPM_EXE=$wpm") |
        Out-File -FilePath $EnvironmentFile -Encoding utf8 -Append
}
& $wpm --version | Out-Host
return $wpm
