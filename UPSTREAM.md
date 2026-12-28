# Upstream and licensing notes

## Source

- Project: [dsp56300/gearmulator](https://github.com/dsp56300/gearmulator)
- Upstream license reported by GitHub: GNU General Public License v3.0 (GPL-3.0)
- Pinned source revision: `e9108b3c51187e6aae868d2cd856ec2f5600938e`
- 88emu source root: `source/ronaldo/88emu`
- Core library: `source/ronaldo/88emu/88lib`
- Standalone player: `source/ronaldo/88emu/88emuplayer`
- Headless CLAP device: `source/ronaldo/88emu/88emuClapHeadless`

The 88emu build also depends on common Gearmulator code and recursively checked-out Git submodules. This project therefore checks out the complete upstream repository during the build rather than copying the 88emu folder in isolation.

## How local changes are carried

Keep Gearmulator changes as ordered patch files under `patches/`, and MSVC-only source compatibility changes for the pinned s-carcass submodule under `patches-scarcass/`:

- `0001-short-description.patch`
- `0002-another-change.patch`

The Windows workflow applies both patch sets in filename order. Gearmulator patches are applied to a clean checkout of the pinned Gearmulator commit; s-carcass compatibility patches are applied only to the checked-out `vendor/s-carcass` submodule working tree immediately before configuration. The submodule commit itself is not rewritten. When either upstream pin changes, review and rebase only the corresponding patch set before updating `.gitmodules`, the recorded submodule gitlink, `.github/workflows/windows-x64.yml` and `README.md`.

To export a Gearmulator change:

```powershell
git -C vendor/gearmulator add -N path/to/new-file
git -C vendor/gearmulator diff --binary > patches/0001-short-description.patch
```

## Native JV/XV integration

The 88emu integration uses the s-carcass JV-1080, JV-2080 and XV-3080 board implementations while preserving each model's native firmware startup and mode behavior. The adapter does not force General MIDI mode, does not reject other firmware modes, and does not mask front-panel keys. Every mapped mode, bank, part, function and cursor switch is passed to the matching s-carcass board. LCD pixels are rendered by s-carcass's own glass/font pipeline, including model-specific colors, character geometry, cursor and blink phase; the player maps the panel's full LED bitfield to its original lamp positions.

## Build cache

The hosted workflow uses two independent cache layers. The project uses the Ninja generator inside an x64 MSVC developer environment because CMake's compiler-launcher property is executed by Makefile and Ninja generators, not the Visual Studio generator. The build script validates Gearmulator's expected two Release flag strings, removes its hard-coded `/Zi`, and fails fast if upstream changes that layout. The Embedded format (`/Z7`) is the sole debug-information switch for sccache. The build script passes the Embedded format policy independently of sccache availability, so release debug information is consistent in both paths.

1. `actions/cache` restores `vendor/gearmulator/build-88emu-win64-ninja`, preserving the Ninja generator state, dependency discovery and unchanged build outputs. Its primary key includes the pinned Gearmulator and s-carcass revisions plus hashes of patches, integration sources, build scripts and workflow configuration. A restore prefix allows a previous build for the same pair of upstream revisions to seed the next incremental build after ordinary project edits.
2. `mozilla-actions/sccache-action` provides the shared compiler cache. CMake uses `sccache` as the C and C++ compiler launcher, with embedded MSVC debug information for cache-compatible object compilation. `SCCACHE_GHA_ENABLED=true` stores cache entries in GitHub Actions cache; each run reports hit/miss statistics.

The two layers are intentionally separate: Ninja still decides which translation units need rebuilding, while sccache reuses a matching MSVC compilation result even when the CMake build directory is regenerated or restored from a nearby key. Local builds use sccache automatically when installed; otherwise they fall back to ordinary CMake incremental builds.

## Licensing and redistribution

Gearmulator is GPL-3.0. Before publishing binaries or distributing a modified build:

1. Preserve upstream copyright and license notices.
2. Include the GPL-3.0 license text and the corresponding source for the distributed derivative work, including project patches.
3. Review the license terms for each Git submodule, bundled library, UI asset and other third-party component.
4. Do not bundle proprietary firmware/ROM images unless you have explicit redistribution rights.

This file is project guidance, not legal advice. The upstream repository's license and per-component notices control.
