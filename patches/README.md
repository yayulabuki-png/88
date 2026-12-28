# Upstream patches

Place project-specific unified Git patches here, named in application order, for example:

- `0001-feature-name.patch`
- `0002-follow-up.patch`
- `0007-msvc-embedded-debug-info.patch` (keeps Gearmulator's Release flags compatible with CMake's embedded MSVC debug information for sccache)

The Windows x64 workflow applies every `*.patch` file in lexical filename order to a clean checkout of the Gearmulator revision pinned in the workflow. The s-carcass integration patch keeps the three supported JV/XV devices classified and labeled as GM-only modules. Keep patches based on that revision and rebase them when the upstream pin changes.

Create a patch from a local Gearmulator checkout with:

```powershell
git -C vendor/gearmulator add -N path/to/new-file
git -C vendor/gearmulator diff --binary > patches/0001-feature-name.patch
```

Do not put ROM/firmware dumps or build outputs in this directory.
