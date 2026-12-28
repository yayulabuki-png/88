param(
    [Parameter(Mandatory = $true)]
    [string] $UpstreamPath,

    [string] $BuildPath = ""
)

$ErrorActionPreference = "Stop"

function Invoke-CheckedCommand {
    param(
        [Parameter(Mandatory = $true)][string] $FilePath,
        [Parameter(Mandatory = $true)][string[]] $ArgumentList,
        [Parameter(Mandatory = $true)][string] $Description
    )

    Write-Host ""
    Write-Host "=== $Description ==="
    & $FilePath @ArgumentList
    if ($LASTEXITCODE -ne 0) {
        throw "$Description failed with exit code $LASTEXITCODE"
    }
}

$UpstreamPath = (Resolve-Path -LiteralPath $UpstreamPath).Path
if ([string]::IsNullOrWhiteSpace($BuildPath)) {
    $BuildPath = Join-Path $UpstreamPath "build-88emu-win64"
}
$BuildPath = [System.IO.Path]::GetFullPath($BuildPath)

if (-not (Test-Path -LiteralPath (Join-Path $UpstreamPath ".git"))) {
    throw "UpstreamPath is not a Git checkout: $UpstreamPath"
}

$UpstreamSha = (& git -C $UpstreamPath rev-parse HEAD).Trim()
Write-Host "Building Gearmulator revision $UpstreamSha"
Write-Host "Build directory: $BuildPath"

$ConfigureArguments = @(
    "-S", $UpstreamPath,
    "-B", $BuildPath,
    "-A", "x64",

    "-DBUILD_TESTING=ON",

    "-Dgearmulator_BUILD_JUCEPLUGIN=ON",
    "-Dgearmulator_BUILD_JUCEPLUGIN_Standalone=ON",
    "-Dgearmulator_BUILD_JUCEPLUGIN_VST2=OFF",
    "-Dgearmulator_BUILD_JUCEPLUGIN_VST3=OFF",
    "-Dgearmulator_BUILD_JUCEPLUGIN_CLAP=OFF",
    "-Dgearmulator_BUILD_JUCEPLUGIN_LV2=OFF",
    "-Dgearmulator_BUILD_JUCEPLUGIN_AU=OFF",
    "-Dgearmulator_BUILD_FX_PLUGIN=OFF",
    "-Dgearmulator_BUILD_INSTALLER=OFF",
    "-Dgearmulator_COMPONENT_DSPBRIDGE=OFF",

    "-Dgearmulator_SYNTH_OSIRUS=OFF",
    "-Dgearmulator_SYNTH_OSTIRUS=OFF",
    "-Dgearmulator_SYNTH_VAVRA=OFF",
    "-Dgearmulator_SYNTH_GOLDFINGER=OFF",
    "-Dgearmulator_SYNTH_XENIA=OFF",
    "-Dgearmulator_SYNTH_NODALRED2X=OFF",
    "-Dgearmulator_SYNTH_JE8086=OFF",
    "-Dgearmulator_SYNTH_NOVA=OFF",
    "-Dgearmulator_SYNTH_88EMU=ON",
    "-Dgearmulator_SYNTH_JADE=OFF",
    "-Dgearmulator_SYNTH_SONIQVX=OFF",
    "-Dgearmulator_SYNTH_CANDYVERB=OFF",
    "-Dgearmulator_SYNTH_DIGISPACE=OFF",
    "-Dgearmulator_SYNTH_OL3S=OFF",
    "-Dgearmulator_SYNTH_SXX330=OFF"
)

Invoke-CheckedCommand -FilePath "cmake" -ArgumentList $ConfigureArguments -Description "Configure Windows x64 Release"

Invoke-CheckedCommand -FilePath "cmake" -ArgumentList @(
    "--build", $BuildPath,
    "--config", "Release",
    "--parallel", "4"
) -Description "Build 88emuPlayer and 88emu Headless CLAP"

Invoke-CheckedCommand -FilePath "ctest" -ArgumentList @(
    "--test-dir", $BuildPath,
    "-C", "Release",
    "--output-on-failure",
    "--parallel", "2"
) -Description "Run 88emu tests"

Push-Location $BuildPath
try {
    Invoke-CheckedCommand -FilePath "cmake" -ArgumentList @(
        "-P", (Join-Path $UpstreamPath "scripts/pack.cmake")
    ) -Description "Package 88emu ZIP artifacts"
}
finally {
    Pop-Location
}

$Packages = @(Get-ChildItem -LiteralPath $BuildPath -Filter "*.zip" -File)
if ($Packages.Count -eq 0) {
    throw "Packaging completed but no ZIP files were produced in $BuildPath"
}

Write-Host ""
Write-Host "=== Generated packages ==="
$Packages | ForEach-Object { Write-Host $_.FullName }
