[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('Create', 'Remove')]
    [string] $Action,

    [Parameter(Mandatory)]
    [string] $TargetPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$resolvedTarget = [IO.Path]::GetFullPath($TargetPath)
if ($Action -eq 'Create' -and
    -not (Test-Path -LiteralPath $resolvedTarget -PathType Leaf)) {
    throw "Cannot create the WERM shortcut; executable not found: $resolvedTarget"
}

$programsDirectory = [Environment]::GetFolderPath(
    [Environment+SpecialFolder]::CommonPrograms)
if ([string]::IsNullOrWhiteSpace($programsDirectory)) {
    throw 'Windows did not provide the common Start Menu Programs directory.'
}
$shortcutDirectory = Join-Path $programsDirectory 'WERM'
$shortcutPath = Join-Path $shortcutDirectory 'WERM.lnk'
$shell = New-Object -ComObject WScript.Shell

if ($Action -eq 'Create') {
    New-Item -ItemType Directory -Force -Path $shortcutDirectory | Out-Null
    $shortcut = $shell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = $resolvedTarget
    $shortcut.WorkingDirectory = Split-Path -Parent $resolvedTarget
    $shortcut.IconLocation = "$resolvedTarget,0"
    $shortcut.Description = 'WERM label printing'
    $shortcut.Save()

    $created = $shell.CreateShortcut($shortcutPath)
    if (-not [string]::Equals(
            [IO.Path]::GetFullPath($created.TargetPath),
            $resolvedTarget,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "The WERM Start Menu shortcut points to an unexpected target: $shortcutPath"
    }
}
elseif ($Action -eq 'Remove') {
    if (Test-Path -LiteralPath $shortcutPath -PathType Leaf) {
        $existing = $shell.CreateShortcut($shortcutPath)
        if (-not [string]::IsNullOrWhiteSpace($existing.TargetPath) -and
            [string]::Equals(
                [IO.Path]::GetFullPath($existing.TargetPath),
                $resolvedTarget,
                [StringComparison]::OrdinalIgnoreCase)) {
            Remove-Item -LiteralPath $shortcutPath -Force
        }
    }

    $remainingItems = @()
    if (Test-Path -LiteralPath $shortcutDirectory -PathType Container) {
        $remainingItems = @(Get-ChildItem -LiteralPath $shortcutDirectory -Force)
    }
    if ((Test-Path -LiteralPath $shortcutDirectory -PathType Container) -and
        $remainingItems.Count -eq 0) {
        Remove-Item -LiteralPath $shortcutDirectory
    }
}
