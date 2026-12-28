param(
    [Parameter(Mandatory = $true)]
    [string] $UpstreamPath
)

$ErrorActionPreference = "Stop"

$UpstreamPath = (Resolve-Path -LiteralPath $UpstreamPath).Path
$PatchDirectory = Join-Path (Split-Path -Parent $PSScriptRoot) "patches"

if (-not (Test-Path -LiteralPath $PatchDirectory)) {
    Write-Host "No patches directory; nothing to apply."
    exit 0
}

$Patches = @(Get-ChildItem -LiteralPath $PatchDirectory -Filter "*.patch" -File | Sort-Object Name)

if ($Patches.Count -eq 0) {
    Write-Host "No upstream patches found. Using Gearmulator unchanged."
    exit 0
}

foreach ($Patch in $Patches) {
    # Patch files are stored with LF endings; Windows worktrees may check out CRLF.
    # Ignore whitespace-only differences while retaining the patch context checks.
    Write-Host "Checking patch: $($Patch.Name)"
    & git -C $UpstreamPath apply --ignore-space-change --check $Patch.FullName
    if ($LASTEXITCODE -ne 0) {
        throw "Patch check failed: $($Patch.Name). The patch may target a different upstream revision."
    }

    Write-Host "Applying patch: $($Patch.Name)"
    & git -C $UpstreamPath apply --ignore-space-change $Patch.FullName
    if ($LASTEXITCODE -ne 0) {
        throw "Could not apply patch: $($Patch.Name)"
    }
}

Write-Host "Applied $($Patches.Count) patch(es)."
