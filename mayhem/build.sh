#!/usr/bin/env bash
#
# mayhem/build.sh — builds Caliper (static libcaliper.a, sanitized) + the fuzz harnesses, and, separately with
# the project's NORMAL flags, the cali-query/cali-stat tools that mayhem/test.sh drives.
# Runs in the commit image as `mayhem` in /mayhem; re-runnable and offline (no downloads).
set -euo pipefail

[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH

: "${SANITIZER_FLAGS=-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer}"
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${MAYHEM_JOBS:=$(nproc)}"
: "${COVERAGE_FLAGS=}"
export SANITIZER_FLAGS DEBUG_FLAGS CC CXX LIB_FUZZING_ENGINE MAYHEM_JOBS COVERAGE_FLAGS

cd "$SRC"

# 1) The project, sanitized + SanCov-instrumented (fuzzer-no-link), static. Reader + runtime + ConfigManager all land in libcaliper.a.
#    Both build dirs match the upstream .gitignore (`build*`).
cmake -S . -B build-fuzz \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF -DWITH_TOOLS=OFF \
    -DWITH_GOTCHA=OFF -DWITH_KOKKOS=OFF -DBUILD_DOCS=OFF \
    -DCMAKE_C_FLAGS="$SANITIZER_FLAGS $DEBUG_FLAGS -fsanitize=fuzzer-no-link" \
    -DCMAKE_CXX_FLAGS="$SANITIZER_FLAGS $DEBUG_FLAGS -fsanitize=fuzzer-no-link" \
    -DCMAKE_C_FLAGS_RELWITHDEBINFO="-O1" -DCMAKE_CXX_FLAGS_RELWITHDEBINFO="-O1"
cmake --build build-fuzz -j"$MAYHEM_JOBS" --target caliper

# 2) Harnesses: libFuzzer binary + run-once standalone reproducer each.
$CC $SANITIZER_FLAGS $DEBUG_FLAGS -c "$STANDALONE_FUZZ_MAIN" -o build-fuzz/standalone_main.o
$CXX $SANITIZER_FLAGS $DEBUG_FLAGS -c mayhem/lsan_off.cc -o build-fuzz/lsan_off.o

INC="-I$SRC/include -I$SRC/build-fuzz/include -I$SRC/src/caliper"
LIBS="$SRC/build-fuzz/src/libcaliper.a -lpthread -ldl"
for h in fuzz_cali_reader fuzz_calql_query fuzz_config_string fuzz_config_spec fuzz_region_filter; do
    $CXX -std=c++17 $SANITIZER_FLAGS $DEBUG_FLAGS $LIB_FUZZING_ENGINE $INC \
        "mayhem/harnesses/$h.cpp" build-fuzz/lsan_off.o $LIBS -o "/mayhem/$h"
    $CXX -std=c++17 $SANITIZER_FLAGS $DEBUG_FLAGS $INC \
        "mayhem/harnesses/$h.cpp" build-fuzz/standalone_main.o build-fuzz/lsan_off.o $LIBS -o "/mayhem/$h-standalone"
done

# 3) The test build: normal flags, only the CLI tools test.sh runs.
cmake -S . -B build-tests \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF -DWITH_TOOLS=ON \
    -DWITH_GOTCHA=OFF -DWITH_KOKKOS=OFF -DBUILD_DOCS=OFF \
    -DCMAKE_C_FLAGS="$COVERAGE_FLAGS" -DCMAKE_CXX_FLAGS="$COVERAGE_FLAGS"
cmake --build build-tests -j"$MAYHEM_JOBS" --target cali-query cali-stat
