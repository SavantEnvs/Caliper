// Fuzzes the .cali text-format reader: CaliReader::read -> CaliperMetadataDB node/attribute merging.
#include "caliper/reader/CaliReader.h"
#include "caliper/reader/CaliperMetadataDB.h"

#include <cstddef>
#include <cstdint>
#include <sstream>
#include <string>

using namespace cali;

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    std::istringstream is(std::string(reinterpret_cast<const char*>(data), size));

    CaliperMetadataDB db;
    CaliReader        reader;
    size_t            nrec = 0;

    reader.read(
        is,
        db,
        [&nrec](CaliperMetadataAccessInterface&, const Node*) { ++nrec; },
        [&nrec](CaliperMetadataAccessInterface&, const EntryList&) { ++nrec; });

    return 0;
}
