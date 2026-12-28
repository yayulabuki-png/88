# 88

Windows x64 development workspace for extending **88emu** from [dsp56300/gearmulator](https://github.com/dsp56300/gearmulator).

This repository keeps our changes as small, reviewable patches instead of copying only the 88emu directory. Gearmulator's 88emu depends on shared emulation, hardware and JUCE code plus Git submodules, so CI checks out the complete upstream tree before applying our patches.

The Windows x64 CI also builds and runs the focused `hardwareDevice` regression test with JUCE input enabled. It checks that DAW MIDI events are delivered to every supported logical part port while preserving event offsets and message data. The s-carcass engine sources are integrated for JV-1080, JV-2080 and XV-3080 only; each is driven into its firmware General MIDI mode at startup, and startup fails if that mode cannot be confirmed. These remain GM-only modules in 88emu. Standalone and VST3 now show each model's distinct front panel, LCD, LEDs and VALUE dial; mode-switch and non-GM bank keys are visibly disabled and also filtered inside the board adapter. Other s-carcass boards are deliberately not registered.

The focused CI regression does not boot ROM-backed JV/XV firmware or verify rendered instrument audio. Those checks require the user's legally obtained ROM set; firmware and ROM images are deliberately not available to the hosted CI runner.

## Current target

- OS / architecture: Windows 10/11 x64
- Compiler: MSVC x64 on GitHub Actions `windows-2022`
- Build system: CMake
- Products: 88emuPlayer Standalone, 88emuPlayer VST3 (same Processor, Editor and skin assets), and 88emu Headless CLAP
- Upstream repository: `dsp56300/gearmulator`
- Pinned upstream revision: `e9108b3c51187e6aae868d2cd856ec2f5600938e`

The upstream project uses C++20 and supports 64-bit x86. 88emu covers Roland MT-32/CM devices and the Sound Canvas family.

The VST3 is built from the same JUCE plugin target as the Standalone player, so its main hardware GUI, skins, part editor and engine are shared. In a DAW, audio device settings and physical MIDI input selection are host-managed: choose the MIDI input on the DAW track and route it to 88emuPlayer. The Standalone application retains its built-in MIDI device selector. For MIDI, the DAW's single incoming stream is mirrored to every logical part port supported by the selected model, matching the Standalone player's default primary-input routing; event sample positions, controllers, program changes and SysEx are retained. Standalone still offers additional per-group routing controls.

## Install the VST3 on Windows

1. Extract the VST3 ZIP package.
2. Copy the complete `88emuPlayer.vst3` folder into `%CommonProgramFiles%\VST3` (normally `C:\Program Files\Common Files\VST3`). Keep the `.vst3` folder and its `Contents` directory intact.
3. Restart your DAW or run its VST3 plug-in rescan, then add **88emuPlayer** as an instrument.
4. Select the desired MIDI input on the DAW track and route/monitor it into the instrument. Connect the track's audio output to your DAW mixer as usual.

The Standalone player's **Settings → MIDI** page includes a primary MIDI input selector for all supported part groups, plus the per-group routing controls for additional inputs. In VST3 mode, physical MIDI input and audio-device selection belong to the DAW; the plug-in settings page explains this rather than trying to open a second audio or MIDI device.

## VST3 project state

The VST3 saves its emulated instrument state with the DAW project. The saved state includes the selected model, global synthesizer/device state, output gain, limiter, resampler, analog output mode, reverse-channel option, boot options, and PCM/style card image paths and selected style-card index.

ROM images and card files are not included in the ZIP or embedded in the project state. On the machine that opens a project, install the ROM set required by the saved model. Card image paths are absolute paths: keep the same files at those paths or select them again after opening the project. A saved model that is unavailable because its ROMs are missing is not restored.

## Build with GitHub Actions

The `Windows x64 88emu` workflow checks out the pinned Gearmulator and s-carcass revisions (including recursive submodules), initializes the x64 MSVC developer environment, and builds with the Ninja generator so CMake's compiler launcher can invoke `sccache`. It restores the Release x64 Ninja build directory and shared compiler cache, builds Standalone, VST3 and Headless CLAP, then builds and runs only the focused `hardwareDevice` regression test before uploading the ZIP packages.

Run it from the repository's **Actions** tab with **Run workflow**, or push a change to `main` or a `dev/**` branch.

## Build locally on Windows x64

Install Git, Ninja, a current CMake release (3.25 or later for MSVC compiler-cache debug information), Visual Studio 2022 with the Desktop development with C++ workload, and PowerShell 7. Run the build from an x64 Visual Studio Developer PowerShell so `cl.exe` is on `PATH`. Install `sccache` as well to reuse compiler outputs locally; on Windows it can be installed with `winget install Mozilla.sccache`. Ninja can be installed with `winget install Ninja-build.Ninja`.

From this repository's root:

```powershell
git clone https://github.com/dsp56300/gearmulator.git vendor/gearmulator
git -C vendor/gearmulator checkout e9108b3c51187e6aae868d2cd856ec2f5600938e
git -C vendor/gearmulator submodule update --init --recursive

pwsh ./scripts/apply-upstream-patches.ps1 -UpstreamPath ./vendor/gearmulator
pwsh ./scripts/build-windows-x64.ps1 -UpstreamPath ./vendor/gearmulator
```

The `Ninja` build directory is cached between runs so Ninja can reuse the generated build graph and unchanged object files. The build script checks that Gearmulator's two Release flag definitions still contain the legacy `/Zi /Oi /Ot` sequence, removes `/Zi`, and fails fast if the upstream layout changes. CMake's Embedded debug format (`/Z7`) is then the only compiler debug-information mode, preventing sccache from looking for a per-target PDB that the compiler does not create. CMake's Visual Studio generator does not execute `CMAKE_CXX_COMPILER_LAUNCHER`, so the workflow explicitly uses Ninja with the x64 MSVC developer environment; this makes `sccache` an actual MSVC compiler wrapper rather than a configured-but-unused option. Embedded debug information (`/Z7`) is selected for both cached and uncached builds. Matching compiler inputs reuse cached objects from the GitHub Actions cache. The workflow and build script set `SCCACHE_IDLE_TIMEOUT=0` so the sccache daemon does not exit during long, quiet MSVC translation units; this keeps the same server available for the post-build statistics report. The build script reports compiler-cache counters immediately after compilation and automatically falls back to ordinary Ninja incremental builds when `sccache` is not installed. ZIP packages are produced under `vendor/gearmulator/build-88emu-win64-ninja`, including `TheUsualSuspects-88emuPlayer-VST3-2.2.33-win64.zip`.

## Adding a feature

1. Edit the checked-out Gearmulator source under `vendor/gearmulator`.
2. Run the local build. CI builds Standalone, VST3 and Headless CLAP and runs only the focused `hardwareDevice` regression test, not the full upstream test suite. That test does not cover ROM-backed GM startup or rendered audio; when changing the emulation path, run relevant existing engine regressions and verify the affected model with a local playback session using legally obtained ROMs rather than adding unrelated test infrastructure.
3. Export the changes as a patch:
   ```powershell
   git -C vendor/gearmulator diff --binary > patches/0001-feature-name.patch
   ```
4. Commit the patch to this repository. The hosted runner will apply it to the pinned upstream source before building.

For newly created files, stage them first with `git -C vendor/gearmulator add -N path/to/file` so they are included in the diff.

## Firmware / ROM files

Firmware images are not downloaded or included by this build. The emulator needs matching ROM images for the hardware models you use. Keep ROM dumps out of this public repository and provide only firmware you are legally entitled to use.

## Licensing

Gearmulator is licensed under **GNU GPL v3**. Any distributed derivative work that includes or modifies Gearmulator code must comply with that license, preserve applicable copyright and license notices, and provide the corresponding source under GPL-compatible terms. Check the licenses of all upstream submodules and any assets separately before redistribution. See [UPSTREAM.md](UPSTREAM.md).

## JV-1080 / JV-2080 / XV-3080 integration

The [s-carcass fork](https://github.com/yayulabuki-png/s-carcass), based on [superctr/sound-carcass](https://github.com/superctr/sound-carcass), supplies the CPU, DSP, board firmware, MIDI and audio engine for exactly three devices: JV-1080, JV-2080 and XV-3080. The adapter preserves their GM-module identity and runs the firmware's own GM-entry sequence (SHIFT + PERFORM on both JV models; the GM key on XV-3080), then verifies `scemu_mode()` reports GM before the device is accepted. This retains only the GM sound engine path while restoring the authentic model-specific front panels, LCDs, LEDs and VALUE dials. Mode-switch and non-GM bank keys remain locked. Other s-carcass boards are not registered.

The source is pinned as the `vendor/s-carcass` Git submodule and compiled into the 88emu engine. Small Windows/MSVC portability changes required by the 88emu build are kept as ordered patches under `patches-scarcass/` and applied to the submodule working tree only during the build; they do not modify the upstream s-carcass branch. ROM and firmware images are never included in this repository or its build artifacts.

Initialize it after cloning with:

```powershell
git submodule update --init --recursive
```
