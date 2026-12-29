// Fuzzes the CalQL parser and the query pipeline behind it (aggregator, preprocessor, record selector,
// formatters). Input layout: the first line is the CalQL query, the rest is a .cali stream to run it on.
#include "caliper/common/OutputStream.h"
#include "caliper/reader/CaliReader.h"
#include "caliper/reader/CaliperMetadataDB.h"
#include "caliper/reader/CalQLParser.h"
#include "caliper/reader/QueryProcessor.h"

#include <cstddef>
#include <cstdint>
#include <sstream>
#include <string>

using namespace cali;

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    std::string in(reinterpret_cast<const char*>(data), size);
    size_t      nl    = in.find('\n');
    std::string query = in.substr(0, nl);
    std::string body  = nl == std::string::npos ? std::string() : in.substr(nl + 1);

    CalQLParser parser(query.c_str());
    if (parser.error())
        return -1; // not a query; the pipeline below needs a valid QuerySpec

    std::ostringstream os;
    OutputStream       stream;
    stream.set_stream(&os);

    QueryProcessor    proc(parser.spec(), stream);
    CaliperMetadataDB db;
    CaliReader        reader;
    std::istringstream is(body);

    reader.read(
        is,
        db,
        [](CaliperMetadataAccessInterface&, const Node*) {},
        [&](CaliperMetadataAccessInterface& d, const EntryList& rec) { proc.process_record(d, rec); });
    proc.flush(db);

    return 0;
}
