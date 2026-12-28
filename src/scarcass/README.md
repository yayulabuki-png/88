# 88emu native JV/XV board integration

This directory adapts the s-carcass JV-1080, JV-2080 and XV-3080 board implementations to 88emu.

The adapter boots each board with the pinned firmware and optionally performs its firmware factory initialization. It leaves the firmware in its normal startup mode, exposes mode and bank selection, and forwards the mapped physical buttons to the board without GM-only masks. The panel UI uses each model's original switch map and LED bitfield. LCD output is rendered through s-carcass's own glass and font renderer so the JV-1080/XV-3080 character displays and JV-2080 graphic display retain their native dimensions, glyphs, colors and cursor behavior.

The source comes from the separate `vendor/s-carcass` checkout. Preserve the upstream BSD-3-Clause license notices. ROM images are supplied by the user through 88emu's ROM scanner; no ROM image is stored in this repository.

The CMake target builds the common s-carcass CPU, DSP and peripheral core required by these three instruments, but the model registry linked into 88emu exposes only the JV-1080, JV-2080 and XV-3080.
