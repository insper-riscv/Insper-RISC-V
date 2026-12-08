#!/usr/bin/env bash
# Tests of formal/aggregate.sh over made-up results:  bash formal/aggregate_test.sh
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0

# result <directory> <engine> <id:wanted:verdict>...: writes the result file of an engine (a case directory is made on demand).
result() {
  local dir="$1" engine="$2" spec id wanted got
  shift 2
  mkdir -p "$dir"
  for spec in "$@"; do
    IFS=: read -r id wanted got <<<"$spec"
    printf '%s\t%s\t%s\t0\t10\tlabel of %s\n' "$id" "$wanted" "$got" "$id"
  done >"$dir/result-$engine.tsv"
}

# check <name> <wanted exit code> <directory>: runs the aggregator and compares its exit code.
check() {
  local code=0
  bash "$here/aggregate.sh" "$3" >"$work/out.txt" 2>&1 || code=$?
  if [ "$code" = "$2" ]; then echo "ok    $1"; else
    echo "WRONG $1: exit $code, wanted $2"
    cat "$work/out.txt"
    failures=$((failures + 1))
  fi
}

d="$work/agree"
result "$d" yices p1:pass:pass m1:fail:fail
result "$d" bitwuzla p1:pass:pass m1:fail:fail
check "every engine agrees with what is wanted" 0 "$d"
d="$work/one-error"
result "$d" bitwuzla p1:pass:pass m1:fail:fail
result "$d" yices p1:pass:error m1:fail:error
check "an engine with an error does not stop another from deciding" 0 "$d"
d="$work/skip"
result "$d" bitwuzla p1:pass:pass c1:pass:pass
result "$d" abc-bmc3 p1:pass:pass c1:pass:skip
check "a skip is not an answer, and the other engine decides" 0 "$d"
d="$work/disagree"
result "$d" bitwuzla p1:pass:pass
result "$d" yices p1:pass:fail
check "one engine says pass and another says fail" 1 "$d"
d="$work/nobody"
result "$d" bitwuzla p1:pass:error
result "$d" abc-bmc3 p1:pass:skip
check "no engine answered a proof" 1 "$d"
d="$work/only-broken"
result "$d" yices p1:pass:error m1:fail:error
check "the only engine is broken" 1 "$d"
d="$work/wanted-fail-passed"
result "$d" bitwuzla m1:fail:pass
result "$d" yices m1:fail:pass
check "the engines agree on pass where fail is wanted" 1 "$d"
d="$work/missing-engine"
result "$d" bitwuzla p1:pass:pass p2:pass:pass
result "$d" yices p1:pass:pass
check "an engine that lacks a proof leaves it to the others" 0 "$d"
d="$work/empty"
mkdir "$d"
check "no result file at all" 1 "$d"

if [ "$failures" -eq 0 ]; then
  echo "aggregate: all tests passed"
else
  echo "aggregate: $failures test(s) failed"
  exit 1
fi
