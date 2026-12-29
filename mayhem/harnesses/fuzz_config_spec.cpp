// Fuzzes ConfigManager's JSON config/option spec deserializer. Input: the first line is an option spec,
// the rest a config spec; then a fixed config string is added so the specs are exercised.
#include "caliper/ConfigManager.h"

#include <cstddef>
#include <cstdint>
#include <string>

using namespace cali;

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    std::string in(reinterpret_cast<const char*>(data), size);
    size_t      nl = in.find('\n');
    std::string optspec = in.substr(0, nl);
    std::string cfgspec = nl == std::string::npos ? std::string() : in.substr(nl + 1);

    ConfigManager mgr;
    mgr.add_option_spec(optspec.c_str());
    mgr.add_config_spec(cfgspec.c_str());
    (void) mgr.available_config_specs();
    mgr.add("");
    (void) mgr.error_msg();

    return 0;
}
