#include "board/model.h"
#include "board/jv1080.h"
#include "board/jv2080.h"
#include "board/xv3080.h"

namespace scemu::board
{
namespace
{
const scemu_pair_t g_jvOutputs[] = {
    {"MIX OUT", "mix", true, false},
    {"DIRECT OUT 1", "direct1", true, false},
    {"DIRECT OUT 2", "direct2", true, false}
};
const scemu_pair_t g_xvOutputs[] = {
    {"OUTPUT A (MIX)", "a", true, false},
    {"OUTPUT B", "b", true, false},
    {"OUTPUT C", "c", true, false}
};

const Model g_jv1080Rows[] = {
    {14,
     {SCEMU_MODEL("jv1080", "JV-1080", "JV"),
      .emulated = true,
      .headless = false,
      .sockets = {SCEMU_SRJV80_SLOTS, 0, true, true, "M-512E"},
      SCEMU_PAIRS(g_jvOutputs, 3),
      SCEMU_MIDI(MIDI_IN_ONE, MIDI_OUT_ONE),
      SCEMU_ANALOG(analog::standard_variants)},
     &Jv1080::type, 1, 0, JV1080_DATA_CARD_MAX, false, false, false}
};
const Model g_jv2080Rows[] = {
    {16,
     {SCEMU_MODEL("jv2080", "JV-2080", "JV"),
      .emulated = true,
      .headless = false,
      .sockets = {JV2080_SLOTS, 0, false, true, "M-512E"},
      SCEMU_PAIRS(g_jvOutputs, 3),
      SCEMU_MIDI(MIDI_IN_ONE, MIDI_OUT_ONE),
      SCEMU_ANALOG(analog::standard_variants)},
     &Jv2080::type, 6, 0, JV2080_DATA_CARD_MAX, false, false, false}
};
const Model g_xv3080Rows[] = {
    {18,
     {SCEMU_MODEL("xv3080", "XV-3080", "XV"),
      .emulated = true,
      .headless = false,
      .sockets = {SCEMU_SRJV80_SLOTS, XV3080_SRX_SLOTS, false, true, "SmartMedia"},
      SCEMU_PAIRS(g_xvOutputs, 3),
      SCEMU_MIDI(MIDI_IN_ONE, MIDI_OUT_ONE),
      SCEMU_ANALOG(analog::standard_variants),
      .fixes = SCEMU_FIX_TIMER_RELINK},
     &Xv3080::type, 0, 32, 0, false, false, false}
};
}

extern const Models jv1080_models = {g_jv1080Rows, 1};
extern const Models jv2080_models = {g_jv2080Rows, 1};
extern const Models xv3080_models = {g_xv3080Rows, 1};

// This integration intentionally makes only the three JV/XV boards discoverable.
extern const Models* const all_models[] = {&jv1080_models, &jv2080_models, &xv3080_models};
extern const size_t all_models_count = sizeof(all_models) / sizeof(all_models[0]);

struct editor_file_t
{
    const char* name;
    const unsigned char* data;
    size_t size;
};
// No unrelated Korg card bundles are exposed in this three-model build.
extern const editor_file_t card_bundle[] = {{nullptr, nullptr, 0}};
extern const size_t card_bundle_count = 0;
}
