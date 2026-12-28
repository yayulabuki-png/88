# 88emu GM-only JV/XV board integration

This directory adapts the s-carcass JV-1080, JV-2080 and XV-3080 board implementations to 88emu.

The adapter boots each board with the pinned firmware, optionally performs its firmware factory initialization, and then runs the model's original GM-entry key sequence. It verifies that the firmware reports `SCEMU_MODE_GM` before the board is considered valid. JV-1080 and JV-2080 use SHIFT + PERFORM; XV-3080 uses its GM key. This keeps these entries as General MIDI modules rather than exposing their patch, performance or rhythm operating modes.

The source comes from the separate `vendor/s-carcass` checkout. Preserve the upstream BSD-3-Clause license notices. ROM images are supplied by the user through 88emu's ROM scanner; no ROM image is stored in this repository.

The CMake target builds the common s-carcass CPU, DSP and peripheral core required by these three instruments, but the model registry linked into 88emu exposes only the JV-1080, JV-2080 and XV-3080.
