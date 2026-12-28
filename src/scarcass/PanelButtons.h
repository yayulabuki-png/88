#pragma once
#include <cstdint>

namespace emu88Lib
{
enum class Jv1080PanelButton : uint8_t
{
    F1, F2, F3, F4, F5, F6, F7, F8,
    PartRange, Palette, Parameter, Dec, Inc, Up, Left, Right, Down,
    Perform, Patch, Rhythm, System, Utility, Effects, Shift, Exit, Enter,
    UserCard, Preset, Exp, SoundA, SoundB, SoundC, SoundD, Preview, Value, Count
};

enum class Jv2080PanelButton : uint8_t
{
    Utility, F1, F2, F3, F4, F5, F6, Exit, Dec, Inc, Up, Left, Right, Down,
    Perform, Patch, Rhythm, System, Shift, Undo, Efx, Chorus, Reverb,
    User, Card, Preset, Exp, Category, PartA, PartB, PartC, PartD, PartRange,
    PartE, PartF, PartG, PartH, Rx, Preview, Value, Count
};

enum class Xv3080PanelButton : uint8_t
{
    PatchFinder, Perform, Patch, Rhythm, Gm, User, Card, Preset, Exp, MidiMessage,
    PartA, PartB, PartC, PartD, PartE, PartF, PartG, PartH, PartSelect,
    System, Utility, F1, F2, F3, F4, F5, F6, F7, F8, Palette, Exit,
    Dec, Up, Inc, Left, Down, Right, Shift, Enter, Undo, Effects, Preview, Value, Count
};

constexpr uint64_t panelButtonBit(const uint8_t button)
{
    return uint64_t{1} << button;
}
}
