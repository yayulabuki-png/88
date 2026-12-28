if(NOT SCARCASS_ROOT OR NOT IS_DIRECTORY "${SCARCASS_ROOT}/src")
    message(FATAL_ERROR "SCARCASS_ROOT must point to the checked-out s-carcass repository")
endif()
if(NOT SCARCASS_THIRDPARTY OR NOT EXISTS "${SCARCASS_THIRDPARTY}/sljit/sljit_src/sljitLir.c")
    message(FATAL_ERROR "SCARCASS_THIRDPARTY must point to s-carcass/thirdparty")
endif()

# Windows supplies backslash-separated absolute paths. Normalize before embedding
# them in quoted CMake source-file arguments, where sequences such as \\a are escapes.
file(TO_CMAKE_PATH "${SCARCASS_ROOT}" SCARCASS_ROOT)
file(TO_CMAKE_PATH "${SCARCASS_THIRDPARTY}" SCARCASS_THIRDPARTY)

set(SCARCASS_SOURCE_DIR "${SCARCASS_ROOT}/src")

add_library(scarcass_sljit STATIC "${SCARCASS_THIRDPARTY}/sljit/sljit_src/sljitLir.c")
target_include_directories(scarcass_sljit PUBLIC "${SCARCASS_THIRDPARTY}/sljit/sljit_src")
target_compile_definitions(scarcass_sljit PUBLIC SLJIT_CONFIG_AUTO=1 SLJIT_DEBUG=0 SLJIT_VERBOSE=0)

add_library(scarcass_core STATIC
    "${SCARCASS_SOURCE_DIR}/cpu/h8500.cpp"
    "${SCARCASS_SOURCE_DIR}/cpu/i80c196kb.cpp"
    "${SCARCASS_SOURCE_DIR}/cpu/sh2.cpp"
    "${SCARCASS_SOURCE_DIR}/cpu/sh7042.cpp"
    "${SCARCASS_SOURCE_DIR}/cpu/sh7034.cpp"
    "${SCARCASS_SOURCE_DIR}/cpu/sh7709.cpp"
    "${SCARCASS_SOURCE_DIR}/cpu/sh2_jit.cpp"
    "${SCARCASS_SOURCE_DIR}/cpu/necv.cpp"
    "${SCARCASS_SOURCE_DIR}/cpu/v50.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/xp.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/xv.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/xv_drc.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/gp.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/lsp.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/csp.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/mr.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/meq.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/mix.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/sp.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/tvf.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/ep.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/korg_tg.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/korg_vdf.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/korg_mde.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/korg_tg88.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/korg_ws89.cpp"
    "${SCARCASS_SOURCE_DIR}/dsp/korg_df88.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/analog.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/jd990_out.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/jv880_out.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/sc55_out.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/jd800_out.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/xv_out.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/jv1080_out.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/sc88_out.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/s770_out.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/s7_in.cpp"
    "${SCARCASS_SOURCE_DIR}/analog/korg_out.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/uipc.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/sc88_hle.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/sc55_hle.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/jd990_hle.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/usb_midi.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/i8251.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/lcd.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/glcd.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/flash.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/m66273.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/fdc37c78.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/i2c_eeprom.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/sed1335.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/t6963c.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/rf5c16.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/msx_mouse.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/rc100_hle.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/st7565.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/t6a04.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/esp53c9x.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/smartmedia.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/scsi.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/upd765.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/m66291.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/usb_host.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/ee93c46.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/mb89352.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/cs8427.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/korg_mute.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/korg_ksp_hle.cpp"
    "${SCARCASS_SOURCE_DIR}/core/state.cpp"
    "${SCARCASS_SOURCE_DIR}/core/midi_queue.cpp"
    "${SCARCASS_SOURCE_DIR}/core/jit.cpp"
    "${SCARCASS_SOURCE_DIR}/core/bus.cpp"
)
if(SCARCASS_H8500_JIT)
    target_sources(scarcass_core PRIVATE "${SCARCASS_SOURCE_DIR}/cpu/h8500_jit.cpp")
    target_compile_definitions(scarcass_core PUBLIC SCEMU_H8500_JIT=1)
endif()
target_include_directories(scarcass_core PUBLIC "${SCARCASS_SOURCE_DIR}")
target_compile_definitions(scarcass_core PUBLIC SCEMU_CPP=1)
target_compile_definitions(scarcass_core PRIVATE SCEMU_SP_ONE_SHOT_MUTE=1)
target_link_libraries(scarcass_core PRIVATE scarcass_sljit)
set_target_properties(scarcass_core PROPERTIES CXX_STANDARD 20 CXX_STANDARD_REQUIRED YES POSITION_INDEPENDENT_CODE YES)

add_library(scarcass_three_models STATIC
    "${SCARCASS_SOURCE_DIR}/scemu/scemu.cpp"
    "${SCARCASS_SOURCE_DIR}/scemu/midi_map.cpp"
    "${SCARCASS_SOURCE_DIR}/scemu/modes.cpp"
    "${SCARCASS_SOURCE_DIR}/host/glass.cpp"
    "${SCARCASS_SOURCE_DIR}/host/lcd_font.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/wave_rom.cpp"
    "${SCARCASS_SOURCE_DIR}/periph/tc160g22af.cpp"
    "${SCARCASS_SOURCE_DIR}/board/jv1080.cpp"
    "${SCARCASS_SOURCE_DIR}/board/jv2080.cpp"
    "${SCARCASS_SOURCE_DIR}/board/xv3080.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/scarcass_models.cpp"
)
target_include_directories(scarcass_three_models PUBLIC "${SCARCASS_SOURCE_DIR}")
target_compile_definitions(scarcass_three_models PUBLIC SCEMU_CPP=1)
target_link_libraries(scarcass_three_models PUBLIC scarcass_core PRIVATE scarcass_sljit)
set_target_properties(scarcass_three_models PROPERTIES CXX_STANDARD 20 CXX_STANDARD_REQUIRED YES POSITION_INDEPENDENT_CODE YES)

if(MSVC)
    target_compile_options(scarcass_core PRIVATE /GR- "/FI${CMAKE_CURRENT_SOURCE_DIR}/scarcass_msvc_compat.h")
    target_compile_options(scarcass_three_models PRIVATE /GR- "/FI${CMAKE_CURRENT_SOURCE_DIR}/scarcass_msvc_compat.h")
endif()

set_property(TARGET scarcass_sljit PROPERTY FOLDER "88emu/s-carcass")
set_property(TARGET scarcass_core PROPERTY FOLDER "88emu/s-carcass")
set_property(TARGET scarcass_three_models PROPERTY FOLDER "88emu/s-carcass")
