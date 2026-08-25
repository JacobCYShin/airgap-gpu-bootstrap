[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Target,

    [Parameter(Mandatory = $true)]
    [string]$ArtifactDirectory,

    [string]$Distro = 'Ubuntu-22.04',

    [switch]$KeepImage
)

$ErrorActionPreference = 'Stop'

function ConvertTo-WslPath {
    param([Parameter(Mandatory = $true)][string]$Path)

    $fullPath = [System.IO.Path]::GetFullPath($Path)
    if ($fullPath -notmatch '^([A-Za-z]):\\(.*)$') {
        throw "Only local Windows drive paths are supported: $fullPath"
    }

    $drive = $Matches[1].ToLowerInvariant()
    $tail = $Matches[2].Replace('\', '/')
    return "/mnt/$drive/$tail"
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
New-Item -ItemType Directory -Force -Path $ArtifactDirectory | Out-Null
$artifactPath = (Resolve-Path -LiteralPath $ArtifactDirectory).Path

$wslRepo = ConvertTo-WslPath -Path $repoRoot
$wslArtifacts = ConvertTo-WslPath -Path $artifactPath

$arguments = @('-d', $Distro, '--', 'bash', "$wslRepo/scripts/build-images.sh", $Target, $wslArtifacts)
if ($KeepImage) {
    $arguments += '--keep-image'
}

& wsl @arguments
if ($LASTEXITCODE -ne 0) {
    throw "WSL build failed with exit code $LASTEXITCODE."
}
