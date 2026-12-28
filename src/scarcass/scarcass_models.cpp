#include "board/model.h"

namespace scemu::board
{
    // The board translation units already define these model tables. Publish only the
    // reduced registry required by the 88emu integration; do not duplicate the tables.
    extern const Models* const all_models[] = {
        &jv1080_models,
        &jv2080_models,
        &xv3080_models
    };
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
