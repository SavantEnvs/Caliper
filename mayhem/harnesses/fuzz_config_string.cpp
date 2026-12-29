// Fuzzes ConfigManager's config-string parser and option checking. Channels are created but never started.
#include "caliper/ConfigManager.h"

#include <cstddef>
#include <cstdint>
#include <string>

using namespace cali;

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    std::string str(reinterpret_cast<const char*>(data), size);

    ConfigManager mgr;
    mgr.add(str.c_str());
    (void) mgr.error_msg();

    (void) ConfigManager::check_config_string(str.c_str());
    (void) ConfigManager::check_config_string(str.c_str(), true);

    return 0;
}
