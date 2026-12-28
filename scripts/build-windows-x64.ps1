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
    $BuildPath = Join-Path $UpstreamPath "build-88emu-win64-ninja"
}
if (-not (Get-Command cl.exe -ErrorAction SilentlyContinue)) {
    throw "MSVC x64 compiler is not on PATH. Run this script from an x64 Visual Studio Developer PowerShell."
}
if (-not (Get-Command ninja -ErrorAction SilentlyContinue)) {
    throw "Ninja is not on PATH. Install Ninja and make sure ninja.exe is available."
}

$BuildPath = [System.IO.Path]::GetFullPath($BuildPath)

if (-not (Test-Path -LiteralPath (Join-Path $UpstreamPath ".git"))) {
    throw "UpstreamPath is not a Git checkout: $UpstreamPath"
}

$UpstreamSha = (& git -C $UpstreamPath rev-parse HEAD).Trim()
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ScarcassPath = Join-Path $ProjectRoot "vendor/s-carcass"
if (-not (Test-Path -LiteralPath (Join-Path $ScarcassPath ".git"))) {
    throw "The s-carcass submodule is missing: $ScarcassPath"
}
$ScarcassSha = (& git -C $ScarcassPath rev-parse HEAD).Trim()
& (Join-Path $PSScriptRoot "apply-scarcass-patches.ps1") -ScarcassPath $ScarcassPath

$PlayerAssetsPath = Join-Path $UpstreamPath "source/ronaldo/88emu/88emuplayer/assets"
$ScarcassPanelAssets = @(
    "jv1080_panel.png", "jv1080_lamps.png",
    "jv2080_panel.png", "jv2080_lamps.png",
    "xv3080_panel.png", "xv3080_lamps.png"
)
foreach ($Asset in $ScarcassPanelAssets) {
    $SourceAsset = Join-Path $ProjectRoot ("assets/88emu/" + $Asset)
    if (-not (Test-Path -LiteralPath $SourceAsset)) {
        throw "Required JV/XV panel asset is missing: $SourceAsset"
    }
    Copy-Item -LiteralPath $SourceAsset -Destination (Join-Path $PlayerAssetsPath $Asset) -Force
}
Write-Host "Copied $($ScarcassPanelAssets.Count) JV/XV panel assets to 88emuPlayer BinaryData sources."
Write-Host "Building Gearmulator revision $UpstreamSha"
Write-Host "Linking s-carcass revision $ScarcassSha (JV-1080 / JV-2080 / XV-3080 only)"

# Gearmulator hard-codes /Zi in both Release flag strings. CMake's Embedded
# format adds /Z7 for sccache; retaining /Zi makes sccache try to collect a
# per-target PDB that the compiler does not emit with /Z7. Normalize the pinned
# upstream file explicitly and fail if its expected two flag sites change.
$BaseCMakeLists = Join-Path $UpstreamPath "source/cmake/base.cmake"
if (-not (Test-Path -LiteralPath $BaseCMakeLists)) {
    throw "Gearmulator MSVC base CMake file was not found: $BaseCMakeLists"
}
$BaseCMake = [System.IO.File]::ReadAllText($BaseCMakeLists)
$ReleaseDebugFlag = " /Zi /Oi /Ot"
$ReleaseDebugFlagCount = [regex]::Matches($BaseCMake, [regex]::Escape($ReleaseDebugFlag)).Count
$LegacyDebugComment = "# /Zi Generate Debug Info PDB"
if ($ReleaseDebugFlagCount -ne 2 -or -not $BaseCMake.Contains($LegacyDebugComment)) {
    throw "Unexpected Gearmulator MSVC Release debug flags; review the sccache Embedded debug-info setup."
}
$BaseCMake = $BaseCMake.Replace($ReleaseDebugFlag, " /Oi /Ot")
$BaseCMake = $BaseCMake.Replace(
    $LegacyDebugComment,
    "# Debug information format is selected through CMAKE_MSVC_DEBUG_INFORMATION_FORMAT."
)
if ([regex]::Matches($BaseCMake, "/Zi").Count -ne 0) {
    throw "The legacy /Zi compiler flag remains after MSVC debug-info normalization."
}
[System.IO.File]::WriteAllText($BaseCMakeLists, $BaseCMake, [System.Text.UTF8Encoding]::new($false))
Write-Host "MSVC Release flags normalized: CMake Embedded (/Z7) is the sole compiler debug-information format."

# Add VST3 to the same JUCE target as Standalone, preserving the shared editor and assets.
$PlayerCMakeLists = Join-Path $UpstreamPath "source/ronaldo/88emu/88emuplayer/CMakeLists.txt"
if (-not (Test-Path -LiteralPath $PlayerCMakeLists)) {
    throw "88emuPlayer CMakeLists.txt was not found: $PlayerCMakeLists"
}
$PlayerCMake = [System.IO.File]::ReadAllText($PlayerCMakeLists)
# Normalize Windows CRLF before the anchored FORMATS regex and write the CMake fragment back as LF.
$PlayerCMake = $PlayerCMake.Replace("`r`n", "`n").Replace("`r", "`n")
$PlayerCMakeChanged = $false

# Add VST3 to the same JUCE target as Standalone, preserving the shared editor and assets.
$AlreadyVst3Pattern = '(?m)^[ \t]*FORMATS[ \t]+Standalone[ \t]+VST3[ \t]*$'
$Vst3FormatPattern = '(?m)^([ \t]*FORMATS[ \t]+)Standalone[ \t]*$'
if ($PlayerCMake -notmatch $AlreadyVst3Pattern) {
    $Vst3FormatRegex = [regex]::new($Vst3FormatPattern)
    $FormatMatches = $Vst3FormatRegex.Matches($PlayerCMake)
    if ($FormatMatches.Count -ne 1) {
        throw "Expected exactly one Standalone JUCE format entry in 88emuPlayer CMakeLists.txt; found $($FormatMatches.Count)"
    }
    $PlayerCMake = $Vst3FormatRegex.Replace($PlayerCMake, '${1}Standalone VST3', 1)
    $PlayerCMakeChanged = $true
}

# 88emuPlayer calls juce_add_plugin directly rather than the upstream helper macro, so
# register its VST3 bundle and accompanying license/readme as an explicit CPack component.
$Vst3InstallPresentPattern = '(?m)^[ \t]*if\(MSVC AND TARGET 88emuplayer_VST3\)[ \t]*$'
if ($PlayerCMake -notmatch $Vst3InstallPresentPattern) {
    $AnchorRegex = [regex]::new('(?m)^(set\(playerProductName "88emuPlayer"\))[ \t]*$')
    $AnchorMatches = $AnchorRegex.Matches($PlayerCMake)
    if ($AnchorMatches.Count -ne 1) {
        throw "Expected exactly one playerProductName anchor in 88emuPlayer CMakeLists.txt; found $($AnchorMatches.Count)"
    }

    $Vst3InstallBlock = @'
if(MSVC AND TARGET 88emuplayer_VST3)
	get_target_property(vst3OutputFolder 88emuplayer_VST3 ARCHIVE_OUTPUT_DIRECTORY)
	install(DIRECTORY "${vst3OutputFolder}/${playerProductName}.vst3" DESTINATION .
		COMPONENT ${playerProductName}-VST3 FILES_MATCHING PATTERN "*.vst3" PATTERN "*.json")
	install(FILES "${CMAKE_SOURCE_DIR}/LICENSE.md" DESTINATION . COMPONENT ${playerProductName}-VST3)
	install(FILES "${CMAKE_SOURCE_DIR}/doc/readme/88emuPlayer.md" DESTINATION . RENAME README.md COMPONENT ${playerProductName}-VST3)
	install(FILES "${CMAKE_SOURCE_DIR}/doc/changelog_split/changelog_${playerProductName}.txt" DESTINATION . COMPONENT ${playerProductName}-VST3 OPTIONAL)
endif()
'@
    $Vst3InstallBlock = $Vst3InstallBlock.Trim()
    $InsertInstallRule = [System.Text.RegularExpressions.MatchEvaluator]{
        param($Match)
        $Match.Groups[1].Value + [Environment]::NewLine + $Vst3InstallBlock
    }
    $PlayerCMake = $AnchorRegex.Replace($PlayerCMake, $InsertInstallRule, 1)
    $PlayerCMakeChanged = $true
}

if ($PlayerCMakeChanged) {
    [System.IO.File]::WriteAllText($PlayerCMakeLists, $PlayerCMake, [System.Text.UTF8Encoding]::new($false))
}
Write-Host "88emuPlayer JUCE formats: Standalone VST3"
Write-Host "88emuPlayer VST3 CPack component: configured"


$BuildPath = [System.IO.Path]::GetFullPath($BuildPath)
Write-Host "Build directory: $BuildPath"

$ConfigureArguments = @(
    "-S", $UpstreamPath,
    "-B", $BuildPath,
    "-G", "Ninja",
    "-DCMAKE_BUILD_TYPE=Release",
    "-DCMAKE_POLICY_DEFAULT_CMP0141=NEW",
        "-DCMAKE_MSVC_DEBUG_INFORMATION_FORMAT=Embedded",

    "-DBUILD_TESTING=OFF",
    "-DSCARCASS_PROJECT_ROOT=$ProjectRoot",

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
 
$Sccache = Get-Command sccache -ErrorAction SilentlyContinue
if ($Sccache) {
    # Long MSVC translation units can exceed sccache's default 10-minute idle timeout.
    $env:SCCACHE_IDLE_TIMEOUT = "0"
    Write-Host "Compiler cache: $($Sccache.Source)"
    Invoke-CheckedCommand -FilePath $Sccache.Source -ArgumentList @("--version") -Description "Check sccache"
    Invoke-CheckedCommand -FilePath $Sccache.Source -ArgumentList @("--start-server") -Description "Start compiler cache server"
    $ConfigureArguments += @(
        "-DCMAKE_C_COMPILER_LAUNCHER=sccache",
        "-DCMAKE_CXX_COMPILER_LAUNCHER=sccache"
    )
} else {
    Write-Warning "sccache was not found; using the CMake build-directory cache only."
    # Clear a launcher persisted in a restored CMakeCache so local fallback builds do not
    # accidentally depend on an sccache executable that is no longer on PATH.
    $ConfigureArguments += @(
        "-DCMAKE_C_COMPILER_LAUNCHER=",
        "-DCMAKE_CXX_COMPILER_LAUNCHER="
    )
}

Invoke-CheckedCommand -FilePath "cmake" -ArgumentList $ConfigureArguments -Description "Configure Windows x64 Release"

Invoke-CheckedCommand -FilePath "cmake" -ArgumentList @(
    "--build", $BuildPath,
    "--config", "Release",
    "--parallel", "4"
) -Description "Build 88emuPlayer Standalone, VST3 and 88emu Headless CLAP"

if ($Sccache) {
    # Capture counters immediately after compilation, before packaging and test setup can
    # leave the sccache daemon idle long enough to shut down.
    Invoke-CheckedCommand -FilePath $Sccache.Source -ArgumentList @("--show-stats") -Description "Report compiler cache after Release build"
}

# Compile and execute the focused 88emu hardware/MIDI regression test. The regular
# release build keeps BUILD_TESTING=OFF so unrelated test executables are not built.
Invoke-CheckedCommand -FilePath "cmake" -ArgumentList @(
    "-S", $UpstreamPath,
    "-B", $BuildPath,
    "-DBUILD_TESTING=ON"
) -Description "Configure 88emu regression tests"

Invoke-CheckedCommand -FilePath "cmake" -ArgumentList @(
    "--build", $BuildPath,
    "--config", "Release",
    "--target", "hardwareDevice_test",
    "--parallel", "4"
) -Description "Build 88emu hardware and MIDI regression test"

Invoke-CheckedCommand -FilePath "ctest" -ArgumentList @(
    "--test-dir", $BuildPath,
    "-C", "Release",
    "-R", "^hardwareDevice$",
    "--output-on-failure"
) -Description "Run 88emu hardware and MIDI regression test"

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

$Vst3Packages = @($Packages | Where-Object { $_.Name -like "*88emuPlayer-VST3*.zip" })
if ($Vst3Packages.Count -ne 1) {
    throw "Expected exactly one 88emuPlayer VST3 ZIP package; found $($Vst3Packages.Count)"
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$Vst3Archive = [System.IO.Compression.ZipFile]::OpenRead($Vst3Packages[0].FullName)
try {
    $Vst3Entries = @($Vst3Archive.Entries | ForEach-Object { $_.FullName.Replace('\', '/') })
    $Vst3BinaryEntries = @($Vst3Entries | Where-Object {
        $_ -match '(^|/)88emuPlayer\.vst3/Contents/x86_64-win/88emuPlayer\.vst3$'
    })
    $ModuleInfoEntries = @($Vst3Entries | Where-Object {
        $_ -match '(^|/)88emuPlayer\.vst3/Contents/Resources/moduleinfo\.json$'
    })
    $LicenseEntries = @($Vst3Entries | Where-Object { $_ -match '(^|/)LICENSE\.md$' })
    $ReadmeEntries = @($Vst3Entries | Where-Object { $_ -match '(^|/)README\.md$' })

    if ($Vst3BinaryEntries.Count -eq 0) {
        throw "The VST3 ZIP is missing Contents/x86_64-win/88emuPlayer.vst3"
    }
    if ($ModuleInfoEntries.Count -eq 0) {
        throw "The VST3 ZIP is missing Contents/Resources/moduleinfo.json"
    }
    if ($LicenseEntries.Count -eq 0 -or $ReadmeEntries.Count -eq 0) {
        throw "The VST3 ZIP must include LICENSE.md and README.md"
    }
}
finally {
    $Vst3Archive.Dispose()
}

Write-Host "VST3 package contents validated: $($Vst3Packages[0].FullName)"

Write-Host ""
Write-Host "=== Generated packages ==="
$Packages | ForEach-Object { Write-Host $_.FullName }
