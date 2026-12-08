# Shared by formal/interconnect.sh (sourced, never run): the verdict of each proof and the run of SymbiYosys. The
# script that sources it sets root, out, engine, timeout_s, results and fail, and sources formal/common.sh first.
# shellcheck disable=SC2154,SC2034

# expect <label> <wanted: PASS|FAIL> <result: PASS|FAIL|SKIP|ERROR ...>. An ERROR (the tool did not reach a verdict)
# never matches, not even a wanted FAIL; a SKIP is a proof this engine does not do and is not a failure. The id,
# the exit code and the time of the proof come from the files prove left for its tag.
expect() {
  local tag verdict rc ms
  tag="$(cat "$out/.last")"
  IFS=$'\t' read -r verdict rc ms <"$out/$tag.res"
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$tag" "${2,,}" "$verdict" "$rc" "$ms" "$1" >>"$results"
  case "$3" in
    SKIP*) printf '  skip  %-62s %s\n' "$1" "${3#SKIP }" ;;
    ERROR*)
      printf '  ERROR %-62s %s\n' "$1" "${3#ERROR }"
      fail=1
      ;;
    "$2") printf '  ok    %-62s %s (%s ms)\n' "$1" "$3" "$ms" ;;
    *)
      printf '  WRONG %-62s wanted %s, got %s\n' "$1" "$2" "$3"
      fail=1
      ;;
  esac
}

# prove <netlist> <props> <mode: prove|bmc|cover> <depth> <defines> <tag>  ->  PASS, FAIL, SKIP or ERROR
# PASS is sby exit code 0, FAIL is 2 (a counterexample or a goal that cannot be covered) and any other code
# (4 unknown, 8 timeout, 16 error, 124 the FORMAL_TIMEOUT) is ERROR: the tool did not reach a verdict. The
# abc-bmc3 engine only checks bounded properties of designs with registers, so it answers SKIP for a proof by
# induction, for a cover and for a combinational design.
# The verdict, the exit code and the milliseconds go to <tag>.res, and the tag to .last, for expect.
prove() {
  echo "$6" >"$out/.last"
  local engine_lines script_lines options_lines="" rc=0 verdict began ended
  case "$engine" in
    abc-bmc3)
      if [ "$3" != bmc ]; then
        printf 'SKIP\t-\t0\n' >"$6.res"
        echo "SKIP abc-bmc3 has no $3"; return
      fi
      engine_lines="abc bmc3"
      options_lines="aigsmt none"
      script_lines=$'techmap\nopt -fast\nsetundef -anyseq'
      ;;
    *)
      engine_lines="smtbmc $engine"
      script_lines=""
      ;;
  esac
  cat >"$6.sby" <<EOS
[options]
mode $3
depth $4
$options_lines
[engines]
$engine_lines
[script]
read_verilog -formal -sv $5 $1 $2
prep -top props
$script_lines
[files]
$1
$2
EOS
  began=$(date +%s%N)
  timeout "$timeout_s" sby -f "$6.sby" >"$6.log" 2>&1 || rc=$?
  ended=$(date +%s%N)
  local found
  # ABC refuses a design without registers (the trap unit is combinational): that is a proof this engine does
  # not do, not a failure of the tool.
  if [ "$engine" = abc-bmc3 ] && [ "$rc" = 16 ] && grep -q 'Does not work for combinational networks' "$6.log"; then
    printf 'skip\t%s\t0\n' "$rc" >"$6.res"
    echo "SKIP abc-bmc3 does not work for a combinational design"; return
  fi
  # A warning is an error, whatever the exit code was: no verdict is reached
  found="$(warnings_in "$6.log" "$out/$6.log")"
  if [ -n "$found" ]; then
    echo "formal: the log of the proof has warnings, which are errors:" >&2
    echo "$found" >&2
    printf 'error\t%s\t%s\n' "$rc" "$(((ended - began) / 1000000))" >"$6.res"
    echo "ERROR warning in the log of the proof, first at $(echo "$found" | head -n 1 | cut -c1-200)"; return
  fi
  case "$rc" in
    0) verdict=PASS ;;
    2) verdict=FAIL ;;
    *) verdict=ERROR ;;
  esac
  printf '%s\t%s\t%s\n' "${verdict,,}" "$rc" "$(((ended - began) / 1000000))" >"$6.res"
  case "$verdict" in
    ERROR) echo "ERROR sby exited with code $rc, not a verdict (see $6.log)" ;;
    *) echo "$verdict" ;;
  esac
}
