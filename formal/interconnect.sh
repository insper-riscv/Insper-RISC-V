#!/usr/bin/env bash
# Formal verification of the external interconnect with SymbiYosys. Needs
# ghdl, yosys, sby and the engine chosen by FORMAL_ENGINE (all in the ci-vhdl image). Run from the root of the
# repository:  FORMAL_ENGINE=bitwuzla bash formal/interconnect.sh
#
# FORMAL_ENGINE is one of yices, bitwuzla (the default) and abc-bmc3. The first two are SMT solvers
# of the smtbmc engine; abc-bmc3 is the bounded model checker of ABC, which has no induction and no cover, so it
# skips those proofs. FORMAL_TIMEOUT (seconds, 900 by default) bounds each proof.
#
# Besides the report, the run writes build/formal/result-<engine>.tsv, one line per proof with the columns
# id, wanted (pass or fail), verdict (pass, fail, error or skip), sby exit code, milliseconds and the label, which
# formal/aggregate.sh joins across engines.
# A warning of GHDL, Yosys or SymbiYosys is an error (formal/common.sh): it is fixed, never silenced.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="$root/build/formal"
rm -rf "$out"
mkdir -p "$out"
cd "$out"

engine="${FORMAL_ENGINE:-bitwuzla}"
case "$engine" in
  yices | bitwuzla | abc-bmc3) ;;
  *)
    echo "FORMAL_ENGINE must be yices, bitwuzla or abc-bmc3, not '$engine'" >&2; exit 2
    ;;
esac
timeout_s="${FORMAL_TIMEOUT:-900}"
results="$out/result-$engine.tsv"
: >"$results"
# shellcheck source=formal/common.sh
source "$root/formal/common.sh"
# shellcheck source=formal/prove.sh
source "$root/formal/prove.sh"
# shellcheck source=formal/netlist.sh
source "$root/formal/netlist.sh"

fail=0

ic="$root/Platform/src/interconnect/ext_interconnect.vhd"
props="$root/formal/ext_interconnect_props.sv"

echo "ext_interconnect"
netlist "$ic" ext
expect "one slave per access, memory and peripheral apart, one pulse, no hang, the data of the selected slave, the error of an access with no slave (induction)" PASS "$(prove ext.v "$props" prove 6 '' ext_safety)"
expect "cover: a read and a write of peripherals, a delivered peripheral read, a memory read and a read and a write that end in an error are reachable" PASS "$(prove ext.v "$props" cover 12 '-DCOVER' ext_cover)"

# Mutants of the VHDL: each defect must make a proof fail.
mutant() { # <file> <props> <entity> <defines> <name> <sed expression> [bmc depth]
  local copy="$out/mut_$5.vhd"
  sed "$6" "$1" >"$copy"
  cmp -s "$1" "$copy" && {
    echo "mutant $5: the edit did not change the file"; exit 1
  }
  netlist "$copy" "mut_$5"
  expect "mutant $5 is caught" FAIL "$(prove "mut_$5.v" "$2" bmc "${7:-10}" "$4" "mut_$5")"
}
mutant "$ic" "$props" ext_interconnect '' window_of_slot_zero "s/hit(i)    <= '1' when window_hit(i_addr, BASES(i), MASKS(i)) else '0';/hit(i)    <= '1' when window_hit(i_addr, BASES(0), MASKS(0)) else '0';/"
mutant "$ic" "$props" ext_interconnect '' pulse_not_gated "s/pulse <= '1' when st = ST_SEL and is_periph = '1' else '0';/pulse <= '1' when is_periph = '1' else '0';/"
mutant "$ic" "$props" ext_interconnect '' memory_sees_periph "s/o_m_rden    <= i_rden and is_mem;/o_m_rden    <= i_rden;/"
mutant "$ic" "$props" ext_interconnect '' ready_always "s/'1' when st = ST_DONE else/'1' when true else/"
mutant "$ic" "$props" ext_interconnect '' slot_zero_data "s/pending <= i_p_rdata(XLEN \* idx + XLEN - 1 downto XLEN \* idx);/pending <= i_p_rdata(31 downto 0);/"
mutant "$ic" "$props" ext_interconnect '' select_kept "s/sel_wb <= '0';/null;/"
mutant "$ic" "$props" ext_interconnect '' write_reads "s/o_p_we(idx) <= p_we_q;/o_p_we(idx) <= p_re_q;/"
mutant "$ic" "$props" ext_interconnect '' address_dropped "s/p_addr_q  <= std_logic_vector(resize(unsigned(i_addr(ADDR_BITS - 1 downto 2)), periph_addr_width));/p_addr_q  <= std_logic_vector(resize(unsigned(i_addr(ADDR_BITS - 1 downto 3)), periph_addr_width));/"
mutant "$ic" "$props" ext_interconnect '' hole_without_error "s/err_q   <= '1';/err_q   <= '0';/"
mutant "$ic" "$props" ext_interconnect '' padding_is_a_slave "s/(not strict_periph or in_reg_q(idx) = '1')/(true)/"
mutant "$ic" "$props" ext_interconnect '' hole_is_memory "s/(data_on_bus and in_range(i_addr, data_base, data_last))/(data_on_bus)/"
mutant "$ic" "$props" ext_interconnect '' error_kept "s/o_error <= '1' when st = ST_DONE and err_q = '1' else '0';/o_error <= err_q;/;s/err_q <= '0';/null;/"

if [ "$fail" -eq 0 ]; then
  echo "formal: all expectations met"
else
  echo "formal: FAILED (logs in build/formal)"
  exit 1
fi
