#!/usr/bin/env bash
#
# mayhem/test.sh — RUNS cali-query / cali-stat (built by build.sh with normal flags) over a committed .cali
# file and diffs their output against committed golden files (known input -> known output).
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
cd "$SRC"

emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

Q="$SRC/build-tests/src/tools/cali-query/cali-query"
S="$SRC/build-tests/src/tools/cali-stat/cali-stat"
D="$SRC/mayhem/test-data"
for b in "$Q" "$S"; do
  [ -x "$b" ] || { echo "missing $b — mayhem/build.sh should have built it" >&2; emit_ctrf cali-golden 0 1; exit 1; }
done

cd "$D"
passed=0; failed=0
check() {  # check <name> <golden file> <command...>
  local name="$1" golden="$2"; shift 2
  if "$@" 2>&1 | diff -u "$golden" - >/dev/null; then
    passed=$((passed+1)); echo "PASS $name"
  else
    failed=$((failed+1)); echo "FAIL $name"; "$@" 2>&1 | diff -u "$golden" - | head -20
  fi
}

check passthrough   "$D/golden/passthrough.txt" "$Q" sample.cali
check expand        "$D/golden/expand.txt"      "$Q" -q "select * format expand" sample.cali
check json          "$D/golden/json.txt"        "$Q" -q "select * format json" sample.cali
check tree          "$D/golden/tree.txt"        "$Q" -q "select region,loop,sum(sum#time.duration) as t group by region,loop format tree" sample.cali
check where         "$D/golden/where.txt"       "$Q" -q "select region,sum#sum#time.duration where region=init format expand" sample.cali
check aggregate     "$D/golden/aggregate.txt"   "$Q" -q "select region,count(),max(min#aggregate.slot) group by region format expand" sample.cali
check stat          "$D/golden/stat.txt"        "$S" sample.cali

emit_ctrf cali-golden "$passed" "$failed"
