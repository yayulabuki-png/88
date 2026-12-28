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

# Enable VST3 on the existing JUCE plugin target while keeping Standalone.
# This is intentionally a small, idempotent edit against the pinned upstream file.
$PlayerCMakeLists = Join-Path $UpstreamPath "source/ronaldo/88emu/88emuplayer/CMakeLists.txt"
if (-not (Test-Path -LiteralPath $PlayerCMakeLists)) {
    throw "88emuPlayer CMakeLists.txt was not found: $PlayerCMakeLists"
}
$PlayerCMake = [System.IO.File]::ReadAllText($PlayerCMakeLists)
$Vst3FormatPattern = '(?m)^([ \t]*FORMATS[ \t]+)Standalone[ \t]*Write-Host "Building Gearmulator revision $UpstreamSha"
Write-Host "Build directory: $BuildPath"

$ConfigureArguments = @(
    "-S", $UpstreamPath,
    "-B", $BuildPath,
    "-A", "x64",

    "-DBUILD_TESTING=OFF",

    "-Dgearmulator_BUILD_JUCEPLUGIN=ON",
    "-Dgearmulator_BUILD_JUCEPLUGIN_Standalone=ON",
    "-Dgearmulator_BUILD_JUCEPLUGIN_VST2=OFF",
    "-Dgearmulator_BUILD_JUCEPLUGIN_VST3=ON",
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
) -Description "Build 88emuPlayer Standalone, VST3 and 88emu Headless CLAP"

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

$AlreadyVst3Pattern = '(?m)^[ \t]*FORMATS[ \t]+Standalone[ \t]+VST3[ \t]*Write-Host "Building Gearmulator revision $UpstreamSha"
Write-Host "Build directory: $BuildPath"

$ConfigureArguments = @(
    "-S", $UpstreamPath,
    "-B", $BuildPath,
    "-A", "x64",

    "-DBUILD_TESTING=OFF",

    "-Dgearmulator_BUILD_JUCEPLUGIN=ON",
    "-Dgearmulator_BUILD_JUCEPLUGIN_Standalone=ON",
    "-Dgearmulator_BUILD_JUCEPLUGIN_VST2=OFF",
    "-Dgearmulator_BUILD_JUCEPLUGIN_VST3=ON",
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
) -Description "Build 88emuPlayer Standalone, VST3 and 88emu Headless CLAP"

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

if ($PlayerCMake -notmatch $AlreadyVst3Pattern) {
    $FormatMatches = [regex]::Matches($PlayerCMake, $Vst3FormatPattern)
    if ($FormatMatches.Count -ne 1) {
        throw "Expected exactly one 'FORMATS Standalone' entry in $PlayerCMakeLists; found $($FormatMatches.Count)"
    }
    $Vst3FormatRegex = [regex]::new($Vst3FormatPattern)
    $PlayerCMake = $Vst3FormatRegex.Replace($PlayerCMake, '${1}Standalone VST3', 1)
    [System.IO.File]::WriteAllText($PlayerCMakeLists, $PlayerCMake, [System.Text.UTF8Encoding]::new($false))
}
Write-Host "88emuPlayer JUCE formats: Standalone VST3"

Write-Host "Building Gearmulator revision $UpstreamSha"
Write-Host "Build directory: $BuildPath"

$ConfigureArguments = @(
    "-S", $UpstreamPath,
    "-B", $BuildPath,
    "-A", "x64",

    "-DBUILD_TESTING=OFF",

    "-Dgearmulator_BUILD_JUCEPLUGIN=ON",
    "-Dgearmulator_BUILD_JUCEPLUGIN_Standalone=ON",
    "-Dgearmulator_BUILD_JUCEPLUGIN_VST2=OFF",
    "-Dgearmulator_BUILD_JUCEPLUGIN_VST3=ON",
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
) -Description "Build 88emuPlayer Standalone, VST3 and 88emu Headless CLAP"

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
