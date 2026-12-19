"""Auxiliares dos testes que rodam o programa mínimo num topo."""

from typing import Any

from cocotb.triggers import RisingEdge

FIRST = 0x5A
SECOND = 0x5B
POLL_CYCLES = 200
TIMEOUT_CYCLES = 200_000


async def watch_ram(dut: Any, writes: dict[int, int]) -> None:
    """Record every write on the data memory bus of the core.

    Parameters
    ----------
    dut : Any
        The device under test.
    writes : dict of int to int
        Filled with the last word written to each byte address.
    """
    while True:
        await RisingEdge(dut.pll_clk_idexmem)
        if int(dut.ram_en.value) and int(dut.ram_wren.value):
            writes[int(dut.ram_addr.value)] = int(dut.ram_wdata.value)
