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

Keep project-specific source changes as ordered patch files under `patches/`:

- `0001-short-description.patch`
- `0002-another-change.patch`

The Windows workflow applies them in filename order. Patches are intentionally applied to a clean, pinned upstream checkout. When the pinned upstream revision changes, review and rebase each patch before updating the revision in `.github/workflows/windows-x64.yml` and `README.md`.

To export a local change:

```powershell
git -C vendor/gearmulator add -N path/to/new-file
git -C vendor/gearmulator diff --binary > patches/0001-short-description.patch
```

## Licensing and redistribution

Gearmulator is GPL-3.0. Before publishing binaries or distributing a modified build:

1. Preserve upstream copyright and license notices.
2. Include the GPL-3.0 license text and the corresponding source for the distributed derivative work, including project patches.
3. Review the license terms for each Git submodule, bundled library, UI asset and other third-party component.
4. Do not bundle proprietary firmware/ROM images unless you have explicit redistribution rights.

This file is project guidance, not legal advice. The upstream repository's license and per-component notices control.
