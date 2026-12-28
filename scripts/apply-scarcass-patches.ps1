param(
    [Parameter(Mandatory = $true)]
    [string] $ScarcassPath
)

$ErrorActionPreference = "Stop"
$ScarcassPath = (Resolve-Path -LiteralPath $ScarcassPath).Path
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$PatchDirectory = Join-Path $ProjectRoot "patches-scarcass"

if (-not (Test-Path -LiteralPath $PatchDirectory)) {
    Write-Host "No s-carcass compatibility patches; nothing to apply."
    exit 0
}

$Patches = @(Get-ChildItem -LiteralPath $PatchDirectory -Filter "*.patch" -File | Sort-Object Name)
foreach ($Patch in $Patches) {
    Write-Host "Checking s-carcass patch: $($Patch.Name)"
    & git -C $ScarcassPath apply --check $Patch.FullName
    if ($LASTEXITCODE -ne 0) {
        throw "s-carcass patch check failed: $($Patch.Name)"
    }

    Write-Host "Applying s-carcass patch: $($Patch.Name)"
    & git -C $ScarcassPath apply $Patch.FullName
    if ($LASTEXITCODE -ne 0) {
        throw "Could not apply s-carcass patch: $($Patch.Name)"
    }
}
Write-Host "Applied $($Patches.Count) s-carcass compatibility patch(es)."
