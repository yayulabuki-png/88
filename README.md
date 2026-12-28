# 88

Windows x64 development workspace for extending **88emu** from [dsp56300/gearmulator](https://github.com/dsp56300/gearmulator).

This repository keeps our changes as small, reviewable patches instead of copying only the 88emu directory. Gearmulator's 88emu depends on shared emulation, hardware and JUCE code plus Git submodules, so CI checks out the complete upstream tree before applying our patches.

## Current target

- OS / architecture: Windows 10/11 x64
- Compiler: MSVC x64 on GitHub Actions `windows-2022`
- Build system: CMake
- Products: 88emuPlayer Standalone, 88emuPlayer VST3 (same Processor, Editor and skin assets), and 88emu Headless CLAP
- Upstream repository: `dsp56300/gearmulator`
- Pinned upstream revision: `e9108b3c51187e6aae868d2cd856ec2f5600938e`

The upstream project uses C++20 and supports 64-bit x86. 88emu covers Roland MT-32/CM devices and the Sound Canvas family.

The VST3 is built from the same JUCE plugin target as the Standalone player, so its main hardware GUI, skins, part editor and engine are shared. In a DAW, audio device settings and physical MIDI input selection are host-managed: choose the MIDI input on the DAW track and route it to 88emuPlayer. The Standalone application retains its built-in MIDI device selector.

## Build with GitHub Actions

The `Windows x64 88emu` workflow checks out the pinned upstream revision (including recursive submodules), applies patches in `patches/*.patch`, restores a cached Release x64 build and uploads Standalone, VST3 and Headless CLAP ZIP packages. Test targets are disabled during this simple GUI-feature iteration.

Run it from the repository's **Actions** tab with **Run workflow**, or push a change to `main` or a `dev/**` branch.

## Build locally on Windows x64

Install Git, CMake, Visual Studio 2022 with the Desktop development with C++ workload, and PowerShell 7.

From this repository's root:

```powershell
git clone https://github.com/dsp56300/gearmulator.git vendor/gearmulator
git -C vendor/gearmulator checkout e9108b3c51187e6aae868d2cd856ec2f5600938e
git -C vendor/gearmulator submodule update --init --recursive

pwsh ./scripts/apply-upstream-patches.ps1 -UpstreamPath ./vendor/gearmulator
pwsh ./scripts/build-windows-x64.ps1 -UpstreamPath ./vendor/gearmulator
```

The CMake build directory is cached between runs for incremental recompilation. ZIP packages are produced under `vendor/gearmulator/build-88emu-win64`, including `TheUsualSuspects-88emuPlayer-VST3-2.2.33-win64.zip`.

## Adding a feature

1. Edit the checked-out Gearmulator source under `vendor/gearmulator`.
2. Run the local build. The workflow skips the full test suite during this focused UI change; run existing tests when changing engine behavior.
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
