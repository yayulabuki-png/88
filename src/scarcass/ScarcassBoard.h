#pragma once

#include <array>
#include <cstddef>
#include <cstdint>
#include <deque>
#include <string>
#include <utility>
#include <vector>

#include "88lib/deviceModel.h"
#include "88lib/rom/romloader.h"
#include "scemu/scemu.h"
#include "synthLib/midiBufferParser.h"
#include "synthLib/midiTypes.h"

namespace emu88Lib
{
    // These three s-carcass boards are initialized in their firmware GM mode only.
    class ScarcassBoard
    {
    public:
        ScarcassBoard(DeviceModel model, const RomInventory& inventory, bool factoryReset);
        ~ScarcassBoard();

        ScarcassBoard(const ScarcassBoard&) = delete;
        ScarcassBoard& operator=(const ScarcassBoard&) = delete;

        bool isValid() const { return m_machine != nullptr && m_error.empty(); }
        const std::string& error() const { return m_error; }
        uint32_t sampleRate() const;
        uint64_t cpuClockHz() const;
        std::pair<int32_t, int32_t> renderSample();

        void addMidiEvent(const synthLib::SMidiEvent& event);
        void readMidiOut(std::vector<synthLib::SMidiEvent>& events);
        void transportDiscontinuity();
        void setButtons(uint64_t buttons);
        void turnDial(int steps);
        uint32_t leds() const;

        scemu_display_kind_t displayKind() const;
        bool backlight() const;
        const scemu_lcd_t* lcd() const;
        void acknowledgeLcd();
        void lcdText(char line1[41], char line2[41]) const;
        bool bitmap(std::vector<uint8_t>& pixels, int& width, int& height);
        uint32_t bitmapGeneration() const;

        size_t stateSize() const;
        size_t saveState(void* buffer, size_t size) const;
        bool loadState(const void* buffer, size_t size);
        size_t nvramSize() const;
        size_t getNvram(void* buffer, size_t size) const;
        bool setNvram(const void* buffer, size_t size);

        const char* setExpansion(scemu_slot_kind_t kind, int slot, const void* image, size_t size);
        bool hasExpansion(scemu_slot_kind_t kind, int slot) const;
        const char* setDataCard(const void* image, size_t size, bool writeProtected);
        bool hasDataCard() const;
        bool dataCardProtected() const;
        uint32_t dataCardWrites() const;
        size_t dataCardSize() const;
        size_t getDataCard(void* buffer, size_t size) const;

    private:
        struct PendingMidi
        {
            std::vector<uint8_t> bytes;
            size_t offset = 0;
        };

        void runSilent(uint32_t frames);
        void tapButton(scemu_button_t button, uint32_t holdFrames, uint32_t gapFrames);
        bool enterGmMode();

        static void midiOutThunk(int port, const uint8_t* bytes, size_t count, void* user);
        void midiOut(const uint8_t* bytes, size_t count);
        void flushMidi();

        scemu_t* m_machine = nullptr;
        DeviceModel m_model;
        std::string m_error;
        uint64_t m_buttons = 0;
        std::deque<PendingMidi> m_pendingMidi;
        std::vector<uint8_t> m_midiOutBytes;
        synthLib::MidiBufferParser m_midiOutParser{synthLib::MidiEventSource::Device};
        std::array<int32_t, SCEMU_MAX_OUTPUTS * 2> m_frame{};
    };
}
