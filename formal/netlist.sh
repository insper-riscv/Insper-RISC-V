# Shared by formal/interconnect.sh (sourced, never run): the Verilog netlist of the design under proof. The script
# that sources it sets root and out, and sources formal/common.sh first.
# shellcheck disable=SC2154

# expose <netlist> <signal[:high bit]>...: adds the wires of the last module (the top, GHDL writes it last) as
# the outputs dbg_<signal>. The logic is the same; the proof states the invariants over these registers.
expose() {
  local v="$1"; shift
  local ports="" assigns="" s w nm width src
  for s in "$@"; do
    nm="${s%%:*}"
    w=""
    width=1
    if [ "$s" != "$nm" ]; then
      w="[${s#*:}:0] "
      width=$((${s#*:} + 1))
    fi
    ports+=",
   output ${w}dbg_$nm"
    # a signal the netlist no longer has (GHDL drops what nothing reads) is exposed as 0, never left without a driver
    # (GHDL puts a (* src=... *) attribute before the declaration, so the keyword is not always the first field)
    if awk -v nm="$nm;" '/^module / { n = 0 } $NF == nm { for (i = 1; i < NF; i++) if ($i == "reg" || $i == "wire") n = 1 } END { exit !n }' "$v"; then src="$nm"; else src="${width}'b0"; fi
    assigns+="  assign dbg_$nm = $src;
"
  done
  awk -v ports="$ports" -v assigns="$assigns" '
    { line[NR] = $0 }
    /^module / { m = NR }
    /^endmodule/ { e = NR }
    END {
      done = 0
      for (i = 1; i <= NR; i++) {
        l = line[i]
        if (i >= m && !done && l ~ /\);[ \t]*$/) { sub(/\);[ \t]*$/, ports ");", l); done = 1 }
        if (i == e) printf "%s", assigns
        print l
      }
    }' "$v" >"$v.tmp" && mv "$v.tmp" "$v"
  grep -q "dbg_${1%%:*}" "$v" || true
}

# netlist <vhdl> <name>: the Verilog netlist GHDL synthesizes for the interconnect, with the state exposed. The interconnect
# reads the types of the config_pkg (the default one, 32-bit addresses and words) and the table functions of the
# interconnect_pkg, which GHDL analyzes first; the generics keep their defaults (the table of eight windows).
netlist() {
  local work="$out/work_$2"
  mkdir -p "$work"
  ghdl_run -a --std=08 --workdir="$work" "$root/Platform/Common-Components/src/utils_pkg.vhd" "$root/Platform/Common-Components/src/config_pkg.vhd" \
    "$root/Platform/src/interconnect/interconnect_pkg.vhd" "$1"
  ghdl_run --synth --std=08 --workdir="$work" --out=verilog ext_interconnect >"$2.v"
  expose "$2.v" st:1 sel_wb p_rdata_q:31 pending:31 err_q hit_q:7 in_reg_q:7 p_addr_q:13 p_wdata_q:31 p_be_q:3 p_re_q p_we_q
  grep -q dbg_st "$2.v" || {
    echo "the netlist has no register named st: the exposure did not apply"; exit 1
  }
}
