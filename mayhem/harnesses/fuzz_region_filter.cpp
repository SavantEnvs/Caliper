// Fuzzes the region filter expression parser (RegionFilter::from_config -> parse_filter_config). Input: the
// include filter on the first line, the exclude filter on the rest. Then the filter is applied to a region name.
#include "RegionFilter.h"

#include "caliper/common/Variant.h"

#include <cstddef>
#include <cstdint>
#include <string>

using namespace cali;

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    std::string in(reinterpret_cast<const char*>(data), size);
    size_t      nl      = in.find('\n');
    std::string include = in.substr(0, nl);
    std::string exclude = nl == std::string::npos ? std::string() : in.substr(nl + 1);

    auto res = RegionFilter::from_config(include, exclude);

    if (res.second.empty()) {
        (void) res.first.pass(Variant("main"));
        (void) res.first.pass(Variant("foo.bar"));
    }

    return 0;
}
