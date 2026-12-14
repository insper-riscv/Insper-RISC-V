"""Auxiliares dos testes das dez plataformas.

As dez plataformas rodam o mesmo topo, ``modular_sim_top``, e cada uma
tem o seu mapa. O teste descobre onde o resultado do programa fica pelos
genéricos do topo (a base da memória de dados e se a memória de dados é
do núcleo ou externa), que vêm do pacote gerado do ``platform.yaml`` da
plataforma.
"""

from typing import Any

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, RisingEdge

POLL_CYCLES = 200
TIMEOUT_CYCLES = 400_000
# O programa guarda o marcador no fim, depois dos resultados.
DONE = 0x5B
DONE_WORD = 3


async def start(dut: Any, reset_cycles: int = 5) -> None:
    """Start the clock and release the reset.

    Parameters
    ----------
    dut : Any
        The device under test.
    reset_cycles : int, optional
        Cycles of the base clock with the reset held.
    """
    cocotb.start_soon(Clock(dut.i_clk, 10, unit="ns").start())
    dut.i_rst.value = 1
    dut.i_dbg_word_addr.value = 0
    await ClockCycles(dut.i_clk, reset_cycles)
    dut.i_rst.value = 0


def ram_is_internal(dut: Any) -> bool:
    """Say whether the data memory is the vector inside the core.

    Parameters
    ----------
    dut : Any
        The device under test.

    Returns
    -------
    bool
        True when the data memory is not reached through the port of the
        core.
    """
    return not (int(dut.data_external.value) or int(dut.mem_l1d.value))


def ram_base(dut: Any) -> int:
    """Read the data memory byte address from the top's generic.

    Parameters
    ----------
    dut : Any
        The device under test.

    Returns
    -------
    int
        The base of the data memory.
    """
    return int(dut.data_base_kib.value) * 1024


class Results:
    """Read the words the program wrote to the data memory."""

    def __init__(self, dut: Any) -> None:
        """Start watching the core's data memory when it is internal.

        Parameters
        ----------
        dut : Any
            The device under test.
        """
        self.dut = dut
        self.internal = ram_is_internal(dut)
        self.base = ram_base(dut)
        self.writes: dict[int, int] = {}
        if self.internal:
            cocotb.start_soon(self._watch())

    async def _watch(self) -> None:
        """Record every write to the core's internal data memory."""
        while True:
            await RisingEdge(self.dut.pll_clk_idexmem)
            if int(self.dut.o_dmem_en.value) and int(
                self.dut.o_dmem_wren.value
            ):
                self.writes[int(self.dut.o_dmem_addr.value)] = int(
                    self.dut.o_dmem_wdata.value
                )

    async def word(self, index: int) -> int:
        """Read the word ``index`` from the data memory base.

        Parameters
        ----------
        index : int
            Word index from the data memory base.

        Returns
        -------
        int
            The word, zero when nothing was written.
        """
        if self.internal:
            return self.writes.get(self.base + 4 * index, 0)
        self.dut.i_dbg_word_addr.value = index
        await ClockCycles(self.dut.i_clk, 2)
        return int(self.dut.o_dbg_word_data.value)

    async def wait_done(self) -> None:
        """Wait for the closing marker of the program.

        Raises
        ------
        AssertionError
            If the marker does not show up before the timeout.
        """
        cycles = 0
        while cycles < TIMEOUT_CYCLES:
            await ClockCycles(self.dut.i_clk, POLL_CYCLES)
            cycles += POLL_CYCLES
            if await self.word(DONE_WORD) == DONE:
                return
        message = "the program did not store its closing marker"
        raise AssertionError(message)
