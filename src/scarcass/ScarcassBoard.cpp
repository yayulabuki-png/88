#include "ScarcassBoard.h"
#include "PanelButtons.h"

#include <algorithm>
#include <array>
#include <utility>

namespace emu88Lib
{
    namespace
    {
        constexpr scemu_button_t g_jv1080Buttons[] = {
            SCEMU_BUTTON_F1, SCEMU_BUTTON_F2, SCEMU_BUTTON_F3, SCEMU_BUTTON_F4,
            SCEMU_BUTTON_F5, SCEMU_BUTTON_F6, SCEMU_BUTTON_F7, SCEMU_BUTTON_F8,
            SCEMU_BUTTON_PAGE, SCEMU_BUTTON_PALETTE, SCEMU_BUTTON_PARAMETER,
            SCEMU_BUTTON_DEC, SCEMU_BUTTON_INC, SCEMU_BUTTON_CURSOR_UP,
            SCEMU_BUTTON_CURSOR_LEFT, SCEMU_BUTTON_CURSOR_RIGHT, SCEMU_BUTTON_CURSOR_DOWN,
            SCEMU_BUTTON_PERFORM, SCEMU_BUTTON_PATCH, SCEMU_BUTTON_RHYTHM,
            SCEMU_BUTTON_SYSTEM, SCEMU_BUTTON_UTILITY, SCEMU_BUTTON_EFFECTS_ON_OFF,
            SCEMU_BUTTON_SHIFT, SCEMU_BUTTON_EXIT, SCEMU_BUTTON_ENTER,
            SCEMU_BUTTON_USER_CARD, SCEMU_BUTTON_PRESET, SCEMU_BUTTON_EXP,
            SCEMU_BUTTON_SOUND_A, SCEMU_BUTTON_SOUND_B, SCEMU_BUTTON_SOUND_C,
            SCEMU_BUTTON_SOUND_D, SCEMU_BUTTON_PREVIEW, SCEMU_BUTTON_VALUE
        };

        constexpr scemu_button_t g_jv2080Buttons[] = {
            SCEMU_BUTTON_UTILITY, SCEMU_BUTTON_F1, SCEMU_BUTTON_F2, SCEMU_BUTTON_F3,
            SCEMU_BUTTON_F4, SCEMU_BUTTON_F5, SCEMU_BUTTON_F6, SCEMU_BUTTON_EXIT,
            SCEMU_BUTTON_DEC, SCEMU_BUTTON_INC, SCEMU_BUTTON_CURSOR_UP, SCEMU_BUTTON_CURSOR_LEFT,
            SCEMU_BUTTON_CURSOR_RIGHT, SCEMU_BUTTON_CURSOR_DOWN, SCEMU_BUTTON_PERFORM,
            SCEMU_BUTTON_PATCH, SCEMU_BUTTON_RHYTHM, SCEMU_BUTTON_SYSTEM, SCEMU_BUTTON_SHIFT,
            SCEMU_BUTTON_UNDO, SCEMU_BUTTON_EFFECTS, SCEMU_BUTTON_CHORUS, SCEMU_BUTTON_REVERB,
            SCEMU_BUTTON_USER, SCEMU_BUTTON_CARD, SCEMU_BUTTON_PRESET, SCEMU_BUTTON_EXP,
            SCEMU_BUTTON_PATCH_FINDER, SCEMU_BUTTON_PART_1, SCEMU_BUTTON_PART_2, SCEMU_BUTTON_PART_3,
            SCEMU_BUTTON_PART_4, SCEMU_BUTTON_PAGE, SCEMU_BUTTON_PART_5, SCEMU_BUTTON_PART_6,
            SCEMU_BUTTON_PART_7, SCEMU_BUTTON_PART_8, SCEMU_BUTTON_RX,
            SCEMU_BUTTON_PREVIEW, SCEMU_BUTTON_VALUE
        };

        constexpr scemu_button_t g_xv3080Buttons[] = {
            SCEMU_BUTTON_PATCH_FINDER, SCEMU_BUTTON_PERFORM, SCEMU_BUTTON_PATCH,
            SCEMU_BUTTON_RHYTHM, SCEMU_BUTTON_GM, SCEMU_BUTTON_USER, SCEMU_BUTTON_CARD,
            SCEMU_BUTTON_PRESET, SCEMU_BUTTON_EXP, SCEMU_BUTTON_MIDI_MESSAGE,
            SCEMU_BUTTON_PART_1, SCEMU_BUTTON_PART_2, SCEMU_BUTTON_PART_3, SCEMU_BUTTON_PART_4,
            SCEMU_BUTTON_PART_5, SCEMU_BUTTON_PART_6, SCEMU_BUTTON_PART_7, SCEMU_BUTTON_PART_8,
            SCEMU_BUTTON_PART_SELECT, SCEMU_BUTTON_SYSTEM, SCEMU_BUTTON_UTILITY,
            SCEMU_BUTTON_F1, SCEMU_BUTTON_F2, SCEMU_BUTTON_F3, SCEMU_BUTTON_F4,
            SCEMU_BUTTON_F5, SCEMU_BUTTON_F6, SCEMU_BUTTON_F7, SCEMU_BUTTON_F8,
            SCEMU_BUTTON_PALETTE, SCEMU_BUTTON_EXIT, SCEMU_BUTTON_DEC, SCEMU_BUTTON_CURSOR_UP,
            SCEMU_BUTTON_INC, SCEMU_BUTTON_CURSOR_LEFT, SCEMU_BUTTON_CURSOR_DOWN,
            SCEMU_BUTTON_CURSOR_RIGHT, SCEMU_BUTTON_SHIFT, SCEMU_BUTTON_ENTER,
            SCEMU_BUTTON_UNDO, SCEMU_BUTTON_EFFECTS_ON_OFF, SCEMU_BUTTON_PREVIEW, SCEMU_BUTTON_VALUE
        };

        template<size_t N>
        void applyButtons(scemu_t* machine, uint64_t& current, const uint64_t next,
                          const scemu_button_t (&mapping)[N])
        {
            if(!machine)
                return;
            const uint64_t valid = (uint64_t{1} << N) - 1;
            const uint64_t changed = (current ^ next) & valid;
            for(size_t bit = 0; bit < N; ++bit)
            {
                const uint64_t mask = uint64_t{1} << bit;
                if(changed & mask)
                    scemu_button(machine, mapping[bit], (next & mask) != 0);
            }
            current = next & valid;
        }

        const char* modelName(const DeviceModel model)
        {
            switch(model)
            {
            case DeviceModel::Nu10b: return "jv1080";
            case DeviceModel::Nu20b: return "jv2080";
            case DeviceModel::Miig5: return "xv3080";
            default: return "";
            }
        }

        RomDevice romDevice(const DeviceModel model)
        {
            switch(model)
            {
            case DeviceModel::Nu10b: return RomDevice::Nu10b;
            case DeviceModel::Nu20b: return RomDevice::Nu20b;
            case DeviceModel::Miig5: return RomDevice::Miig5;
            default: return RomDevice::Nu10b;
            }
        }
    }

    void ScarcassBoard::runSilent(const uint32_t frames)
    {
        if(!m_machine || !frames)
            return;
        // scemu_render permits NULL output pairs; advance firmware and MIDI timing without
        // writing audio while the one-time GM startup sequence is running.
        std::array<int32_t*, SCEMU_MAX_OUTPUTS> outputs{};
        scemu_render(m_machine, outputs.data(), frames);
    }

    void ScarcassBoard::tapButton(const scemu_button_t button, const uint32_t holdFrames,
                                  const uint32_t gapFrames)
    {
        if(!m_machine)
            return;
        scemu_button(m_machine, button, true);
        runSilent(holdFrames);
        scemu_button(m_machine, button, false);
        runSilent(gapFrames);
    }

    bool ScarcassBoard::enterGmMode()
    {
        if(!m_machine)
            return false;
        const uint32_t rate = scemu_sample_rate(m_machine);
        if(!rate)
            return false;
        const auto milliseconds = [rate](const uint32_t ms)
        {
            return static_cast<uint32_t>(std::max<uint64_t>(
                1, (static_cast<uint64_t>(rate) * ms) / 1000));
        };

        switch(m_model)
        {
        case DeviceModel::Nu10b:
            // Match Gearmulator's original JV-1080 boot: SHIFT + PERFORM.
            scemu_button(m_machine, SCEMU_BUTTON_SHIFT, true);
            runSilent(milliseconds(40));
            tapButton(SCEMU_BUTTON_PERFORM, milliseconds(40), milliseconds(90));
            scemu_button(m_machine, SCEMU_BUTTON_SHIFT, false);
            runSilent(rate);
            break;
        case DeviceModel::Nu20b:
            // Match Gearmulator's original JV-2080 boot: hold SHIFT, then tap PERFORM.
            scemu_button(m_machine, SCEMU_BUTTON_SHIFT, true);
            runSilent(milliseconds(60));
            tapButton(SCEMU_BUTTON_PERFORM, milliseconds(100), 0);
            scemu_button(m_machine, SCEMU_BUTTON_SHIFT, false);
            runSilent(rate);
            break;
        case DeviceModel::Miig5:
            // The XV-3080 has a dedicated GM key rather than the JV key chord.
            tapButton(SCEMU_BUTTON_GM, milliseconds(40), milliseconds(160));
            runSilent(rate);
            break;
        default:
            return false;
        }
        return scemu_mode(m_machine) == SCEMU_MODE_GM;
    }

    ScarcassBoard::ScarcassBoard(const DeviceModel model, const RomInventory& inventory,
                                 const bool factoryReset)
        : m_model(model)
    {
        const auto device = romDevice(model);
        std::vector<uint8_t> boot;
        std::vector<uint8_t> program;
        scemu_roms_t roms{};

        if(!inventory.read(boot, device, RomSlot::Internal) ||
           !inventory.read(program, device, RomSlot::Program))
        {
            m_error = "Required internal or program ROM is missing.";
            return;
        }

        roms.boot_rom = boot.data();
        roms.boot_rom_size = boot.size();
        roms.program_rom = program.data();
        roms.program_rom_size = program.size();

        std::array<std::vector<uint8_t>, 4> waveChips;
        std::vector<uint8_t> wave;
        if(model == DeviceModel::Miig5)
        {
            if(!inventory.read(wave, device, RomSlot::Wave))
            {
                m_error = "The XV-3080 wave ROM is missing.";
                return;
            }
            roms.wave_rom = wave.data();
            roms.wave_rom_size = wave.size();
        }
        else
        {
            for(uint8_t chip = 0; chip < waveChips.size(); ++chip)
            {
                if(!inventory.read(waveChips[chip], device, RomSlot::Wave, chip))
                {
                    m_error = "One or more JV wave ROM chips are missing.";
                    return;
                }
                roms.wave_chip[chip] = waveChips[chip].data();
                roms.wave_chip_size[chip] = waveChips[chip].size();
            }
            roms.wave_chip_count = static_cast<int>(waveChips.size());
        }

        scemu_config_t config{};
        if(model == DeviceModel::Miig5)
            config.fixes = scemu_fixes_known("xv3080", program.data(), program.size());

        m_machine = scemu_create(modelName(model), &roms, &config);
        if(!m_machine)
        {
            const char* error = scemu_error(nullptr);
            m_error = error ? error : "s-carcass rejected the ROM set.";
            return;
        }

        m_midiOutBytes.reserve(65536);
        scemu_set_midi_out(m_machine, &ScarcassBoard::midiOutThunk, this);
        scemu_boot(m_machine);
        if(!scemu_idle(m_machine))
        {
            m_error = "The emulated board did not settle after power-on.";
            return;
        }
        if(factoryReset && !scemu_factory_reset(m_machine))
        {
            m_error = "The emulated board could not complete its factory initialization.";
            return;
        }
        if(!scemu_idle(m_machine))
        {
            m_error = "The emulated board did not settle after factory initialization.";
            return;
        }
        if(!enterGmMode())
        {
            m_error = "The firmware did not enter or confirm General MIDI mode.";
            return;
        }

        // Discard any setup MIDI generated by firmware key sequences. It is not user output.
        m_midiOutBytes.clear();
    }

    ScarcassBoard::~ScarcassBoard()
    {
        if(m_machine)
            scemu_destroy(m_machine);
    }

    uint32_t ScarcassBoard::sampleRate() const
    {
        return m_machine ? scemu_sample_rate(m_machine) : 32000u;
    }

    uint64_t ScarcassBoard::cpuClockHz() const
    {
        return m_model == DeviceModel::Miig5 ? 33000000u : 20000000u;
    }

    std::pair<int32_t, int32_t> ScarcassBoard::renderSample()
    {
        if(!m_machine)
            return {};
        flushMidi();
        m_frame.fill(0);
        std::array<int32_t*, SCEMU_MAX_OUTPUTS> outputs{};
        for(size_t pair = 0; pair < outputs.size(); ++pair)
            outputs[pair] = m_frame.data() + pair * 2;
        scemu_render(m_machine, outputs.data(), 1);
        return {m_frame[0], m_frame[1]};
    }

    void ScarcassBoard::addMidiEvent(const synthLib::SMidiEvent& event)
    {
        if(!m_machine || event.port != 0)
            return;
        PendingMidi pending;
        if(!event.sysex.empty())
            pending.bytes.assign(event.sysex.begin(), event.sysex.end());
        else
        {
            const auto length = static_cast<size_t>(synthLib::MidiBufferParser::lengthFromStatusByte(event.a));
            if(!length)
                return;
            pending.bytes = {event.a, event.b, event.c};
            pending.bytes.resize(length);
        }
        if(!pending.bytes.empty())
            m_pendingMidi.emplace_back(std::move(pending));
    }

    void ScarcassBoard::flushMidi()
    {
        if(!m_machine)
            return;
        while(!m_pendingMidi.empty())
        {
            auto& pending = m_pendingMidi.front();
            const auto count = std::min(pending.bytes.size() - pending.offset,
                                        static_cast<size_t>(SCEMU_MIDI_WRITE_MAX));
            if(!count || !scemu_midi_write(m_machine, 0, pending.bytes.data() + pending.offset, count, 0))
                break;
            pending.offset += count;
            if(pending.offset == pending.bytes.size())
                m_pendingMidi.pop_front();
        }
    }

    void ScarcassBoard::midiOutThunk(const int port, const uint8_t* bytes, const size_t count, void* user)
    {
        (void)port;
        if(user)
            static_cast<ScarcassBoard*>(user)->midiOut(bytes, count);
    }

    void ScarcassBoard::midiOut(const uint8_t* bytes, const size_t count)
    {
        if(bytes && count)
            m_midiOutBytes.insert(m_midiOutBytes.end(), bytes, bytes + count);
    }

    void ScarcassBoard::readMidiOut(std::vector<synthLib::SMidiEvent>& events)
    {
        if(m_midiOutBytes.empty())
            return;
        m_midiOutParser.write(m_midiOutBytes);
        m_midiOutBytes.clear();
        m_midiOutParser.getEvents(events);
    }

    void ScarcassBoard::transportDiscontinuity()
    {
        // Drop host packets that have not yet entered the emulated MIDI wire queue.
        m_pendingMidi.clear();
    }

    void ScarcassBoard::setButtons(const uint64_t buttons)
    {
        // Enforce GM-only operation at the adapter boundary, not only in the player UI.
        switch(m_model)
        {
        case DeviceModel::Nu10b:
            applyButtons(m_machine, m_buttons, buttons & ~g_jv1080GmLockedButtons, g_jv1080Buttons);
            break;
        case DeviceModel::Nu20b:
            applyButtons(m_machine, m_buttons, buttons & ~g_jv2080GmLockedButtons, g_jv2080Buttons);
            break;
        case DeviceModel::Miig5:
            applyButtons(m_machine, m_buttons, buttons & ~g_xv3080GmLockedButtons, g_xv3080Buttons);
            break;
        default:
            break;
        }
    }

    void ScarcassBoard::turnDial(const int steps)
    {
        if(m_machine && steps)
            scemu_dial(m_machine, steps);
    }

    uint32_t ScarcassBoard::leds() const
    {
        return m_machine ? scemu_leds(m_machine) : 0;
    }

    scemu_display_kind_t ScarcassBoard::displayKind() const
    {
        return m_machine ? scemu_display_kind(m_machine) : SCEMU_DISPLAY_NONE;
    }

    bool ScarcassBoard::backlight() const
    {
        return m_machine && scemu_backlight(m_machine);
    }

    const scemu_lcd_t* ScarcassBoard::lcd() const
    {
        return m_machine ? scemu_lcd(const_cast<scemu_t*>(m_machine)) : nullptr;
    }

    void ScarcassBoard::acknowledgeLcd()
    {
        if(m_machine)
            scemu_lcd_ack(m_machine);
    }

    void ScarcassBoard::lcdText(char line1[41], char line2[41]) const
    {
        if(m_machine)
            scemu_lcd_text(m_machine, line1, line2);
    }

    bool ScarcassBoard::bitmap(std::vector<uint8_t>& pixels, int& width, int& height)
    {
        width = height = 0;
        if(!m_machine)
            return false;
        scemu_bitmap_size(m_machine, &width, &height);
        if(width <= 0 || height <= 0 || width > SCEMU_BITMAP_MAX_WIDTH || height > SCEMU_BITMAP_MAX_HEIGHT)
            return false;
        std::array<uint8_t, SCEMU_BITMAP_PIXELS> frame{};
        if(!scemu_bitmap(m_machine, frame.data()))
            return false;
        pixels.assign(frame.begin(), frame.begin() + static_cast<size_t>(width) * height);
        return true;
    }

    uint32_t ScarcassBoard::bitmapGeneration() const
    {
        return m_machine ? scemu_bitmap_generation(m_machine) : 0;
    }

    size_t ScarcassBoard::stateSize() const
    {
        return m_machine ? scemu_state_size(m_machine) : 0;
    }

    size_t ScarcassBoard::saveState(void* buffer, const size_t size) const
    {
        return m_machine ? scemu_state_save(m_machine, buffer, size) : 0;
    }

    bool ScarcassBoard::loadState(const void* buffer, const size_t size)
    {
        return m_machine && scemu_state_load(m_machine, buffer, size);
    }

    size_t ScarcassBoard::nvramSize() const
    {
        return m_machine ? scemu_nvram_size(m_machine) : 0;
    }

    size_t ScarcassBoard::getNvram(void* buffer, const size_t size) const
    {
        return m_machine ? scemu_nvram_get(m_machine, buffer, size) : 0;
    }

    bool ScarcassBoard::setNvram(const void* buffer, const size_t size)
    {
        return m_machine && scemu_nvram_set(m_machine, buffer, size);
    }

    const char* ScarcassBoard::setExpansion(const scemu_slot_kind_t kind, const int slot,
                                            const void* image, const size_t size)
    {
        if(!m_machine || !scemu_set_board(m_machine, kind, slot, image, size))
        {
            const char* error = scemu_error(m_machine);
            return error ? error : "Expansion board is not accepted by this model.";
        }
        return nullptr;
    }

    bool ScarcassBoard::hasExpansion(const scemu_slot_kind_t kind, const int slot) const
    {
        return m_machine && scemu_has_board(m_machine, kind, slot);
    }

    const char* ScarcassBoard::setDataCard(const void* image, const size_t size, const bool writeProtected)
    {
        if(!m_machine || !scemu_set_data_card(m_machine, image, size, writeProtected))
        {
            const char* error = scemu_error(m_machine);
            return error ? error : "Data card is not accepted by this model.";
        }
        return nullptr;
    }

    bool ScarcassBoard::hasDataCard() const
    {
        return m_machine && scemu_has_data_card(m_machine);
    }

    bool ScarcassBoard::dataCardProtected() const
    {
        return m_machine && scemu_data_card_protected(m_machine);
    }

    uint32_t ScarcassBoard::dataCardWrites() const
    {
        return m_machine ? scemu_data_card_writes(m_machine) : 0;
    }

    size_t ScarcassBoard::dataCardSize() const
    {
        return m_machine ? scemu_data_card_size(m_machine) : 0;
    }

    size_t ScarcassBoard::getDataCard(void* buffer, const size_t size) const
    {
        return m_machine ? scemu_data_card_get(m_machine, buffer, size) : 0;
    }
}
