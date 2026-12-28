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

// GM-only mode: never allow mode changes or selection of non-GM banks from the front panel.
constexpr uint64_t g_jv1080GmLockedButtons =
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::Perform)) |
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::Patch)) |
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::Rhythm)) |
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::Shift)) |
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::UserCard)) |
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::Preset)) |
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::Exp)) |
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::SoundA)) |
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::SoundB)) |
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::SoundC)) |
    panelButtonBit(static_cast<uint8_t>(Jv1080PanelButton::SoundD));

constexpr uint64_t g_jv2080GmLockedButtons =
    panelButtonBit(static_cast<uint8_t>(Jv2080PanelButton::Perform)) |
    panelButtonBit(static_cast<uint8_t>(Jv2080PanelButton::Patch)) |
    panelButtonBit(static_cast<uint8_t>(Jv2080PanelButton::Rhythm)) |
    panelButtonBit(static_cast<uint8_t>(Jv2080PanelButton::Shift)) |
    panelButtonBit(static_cast<uint8_t>(Jv2080PanelButton::User)) |
    panelButtonBit(static_cast<uint8_t>(Jv2080PanelButton::Card)) |
    panelButtonBit(static_cast<uint8_t>(Jv2080PanelButton::Preset)) |
    panelButtonBit(static_cast<uint8_t>(Jv2080PanelButton::Exp)) |
    panelButtonBit(static_cast<uint8_t>(Jv2080PanelButton::Category));

constexpr uint64_t g_xv3080GmLockedButtons =
    panelButtonBit(static_cast<uint8_t>(Xv3080PanelButton::Perform)) |
    panelButtonBit(static_cast<uint8_t>(Xv3080PanelButton::Patch)) |
    panelButtonBit(static_cast<uint8_t>(Xv3080PanelButton::Rhythm)) |
    panelButtonBit(static_cast<uint8_t>(Xv3080PanelButton::PatchFinder)) |
    panelButtonBit(static_cast<uint8_t>(Xv3080PanelButton::User)) |
    panelButtonBit(static_cast<uint8_t>(Xv3080PanelButton::Card)) |
    panelButtonBit(static_cast<uint8_t>(Xv3080PanelButton::Preset)) |
    panelButtonBit(static_cast<uint8_t>(Xv3080PanelButton::Exp));
}
