# 88emu JV/XV board integration

This directory links the s-carcass JV-1080, JV-2080 and XV-3080 board implementations into 88emu.

The source and front-panel artwork come from the separate \`vendor/s-carcass\` checkout. Preserve the upstream BSD-3-Clause license notices. ROM images are supplied by the user through 88emu's ROM scanner; no ROM image is stored in this repository.

The CMake target builds the common s-carcass CPU, DSP and peripheral core required by these three instruments, but the model registry linked into 88emu exposes only the JV-1080, JV-2080 and XV-3080.
