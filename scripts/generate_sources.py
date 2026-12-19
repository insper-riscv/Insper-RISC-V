"""Escreve as listas de fontes dos topos a partir do ``provides``.

Cada repositório declara no ``paths.yaml`` os componentes que fornece,
as fontes de cada um em ordem de análise e o que cada um requer. O
``riscv-tools sources <componente>`` resolve essa árvore, entre
repositórios, e imprime os arquivos na ordem certa. Este script escreve
essa saída nos arquivos que listam fontes de topo (os ``config*.yaml``
e o ``tests.json``) e, com ``--check``, falha quando o que
está versionado difere do que o ``provides`` gera.

O que não é lista de fontes (o resto de cada arquivo) é mantido.
"""

import argparse
import json
import re
import shutil
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path

# Aviso que encabeça cada lista gerada, nos arquivos com comentário.
AVISO = (
    "Lista gerada por `make generate-sources` "
    "(scripts/generate_sources.py) a partir do provides; "
    "não edite à mão."
)


@dataclass(frozen=True)
class Saida:
    """Um arquivo que contém uma lista de fontes e de onde ela vem.

    Attributes
    ----------
    arquivo : str
        Caminho do arquivo, a partir da raiz do repositório.
    alvos : tuple of str
        Componentes passados ao ``riscv-tools sources``.
    chave : str
        Nome da entrada do ``tests.json``; vazio nos outros tipos.
    extras : tuple of str
        Arquivos que a entrada acrescenta ao fim da lista gerada.
    """

    arquivo: str
    alvos: tuple[str, ...]
    chave: str = ""
    extras: tuple[str, ...] = field(default=())


# Os ``vhdl_sources`` de cada configuração de simulação deste
# repositório. As das plataformas de teste são geradas no Platform.
YAMLS = (Saida("src/DOOM/DE0-CV/config.yaml", ("doom_sim_top",)),)

TESTS_JSON = "tests/python/tests.json"

# Pastas dos periféricos que o CoreFpgaTest lista à mão.
GPIO = "Platform/Peripherals/src/GPIO/soc"
UART = "Platform/Peripherals/src/UART/serial"
UART2BUS = f"{UART}/vendor/opencores_uart2bus"

# Entradas do ``tests.json`` cujas fontes vêm do provides, com o que
# cada uma acrescenta (o topo de teste, que não é componente). O
# axi_slave_periph_bank usa a ponte de palavra, que o provides do
# axi_interconnect não requer.
ENTRADAS = (
    Saida(TESTS_JSON, ("Platform/internal_mem_sim_top",), "InternalMemSimTop"),
    Saida(
        TESTS_JSON,
        (
            "Platform/internal_mem_map",
            "Platform/interconnect_pkg",
            "Common-Components/synchronizer",
            "Common-Components/tristate_buffer",
            "Core/core",
        ),
        "CoreFpgaTest",
        (
            "Platform/src/test/internal-mem/rtl/Blinky.vhd",
            "Platform/Memory/src/ROM/SoC/flash_loader.vhd",
            "tests/vhdl/fpga_ip_models.vhd",
            "Platform/src/test/internal-mem/pll/pll_sim.vhd",
            f"{GPIO}/gpio_pads.vhd",
            f"{GPIO}/gpio_pkg.vhd",
            f"{GPIO}/gpio_operation_decoder.vhd",
            f"{GPIO}/gpio_cell.vhd",
            f"{GPIO}/gpio_group.vhd",
            f"{GPIO}/gpio.vhd",
            f"{UART2BUS}/uart2BusTop_pkg.vhd",
            f"{UART2BUS}/baudGen.vhd",
            f"{UART2BUS}/uartRx.vhd",
            f"{UART2BUS}/uartTx.vhd",
            f"{UART2BUS}/uartTop.vhd",
            f"{UART}/uart_fifo.vhd",
            f"{UART}/uart.vhd",
            "Platform/src/test/internal-mem/quartus/core_fpga_test.vhd",
        ),
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_map", "Platform/modular_sim_top"),
        "ModularIntegrated",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_map", "Platform/modular_sim_top"),
        "ModularInterrupts",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_ram_direct_map", "Platform/modular_sim_top"),
        "ModularExternalData",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_bridge_direct_map", "Platform/modular_sim_top"),
        "ModularExternal",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/fpga_integrated_map", "Platform/modular_sim_top"),
        "PlatformFpgaIntegrated",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/fpga_external_instruction_map", "Platform/modular_sim_top"),
        "PlatformFpgaExternalInstruction",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/fpga_external_map", "Platform/modular_sim_top"),
        "PlatformFpgaExternal",
    ),
    Saida(TESTS_JSON, ("Platform/modular_map", "Platform/soc"), "SocRoles"),
    Saida(
        TESTS_JSON,
        ("Platform/modular_map", "Platform/soc"),
        "SocTimers0",
        ("tests/vhdl/soc_timers_top.vhd",),
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_map", "Platform/soc"),
        "SocTimers1",
        ("tests/vhdl/soc_timers_top.vhd",),
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_map", "Platform/soc"),
        "SocTimers3",
        ("tests/vhdl/soc_timers_top.vhd",),
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_bridge_dcache_map", "Platform/modular_sim_top"),
        "ModularBridgeDcacheWindow128",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_bridge_caches_map", "Platform/modular_sim_top"),
        "ModularBridgeCachesWindow128",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_bridge_caches_map", "Platform/modular_sim_top"),
        "ModularBridgeCaches",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_icache_direct_map", "Platform/modular_sim_top"),
        "ModularIcacheDirect",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_bridge_dcache_map", "Platform/modular_sim_top"),
        "ModularBridgeDcache",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_bridge_direct_map", "Platform/modular_sim_top"),
        "ModularBridgeDirect",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_ram_direct_map", "Platform/modular_sim_top"),
        "ModularRamDirect",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_rom_bridge_map", "Platform/modular_sim_top"),
        "ModularRomBridge",
    ),
    Saida(
        TESTS_JSON,
        ("Platform/modular_rom_bridge_map", "Platform/modular_sim_top"),
        "ModularExternalInstruction",
    ),
    Saida(TESTS_JSON, ("Platform/de0_cv_sim_top",), "De0CvSimTop"),
    Saida(TESTS_JSON, ("doom_sim_top",), "DoomSimTop"),
    Saida(
        TESTS_JSON,
        ("Peripherals/jtag_uart", "Platform/ext_interconnect"),
        "ExtBus",
        ("tests/vhdl/ext_bus_system.vhd",),
    ),
    Saida(
        TESTS_JSON,
        (
            "Peripherals/jtag_uart",
            "Memory/axi_slave_word_bridge",
            "Platform/axi_interconnect",
        ),
        "ExtAxiBus",
        ("tests/vhdl/ext_axi_bus_system.vhd",),
    ),
    Saida(
        TESTS_JSON,
        (
            "Peripherals/jtag_uart",
            "Memory/axi_slave_word_bridge",
            "Platform/axi_interconnect",
        ),
        "ExtAxiCache",
        ("tests/vhdl/ext_axi_bus_system.vhd",),
    ),
)


class Fontes:
    """Pergunta ao ``riscv-tools sources`` e guarda as respostas."""

    def __init__(self, raiz: Path, ferramenta: str) -> None:
        """Guarda a raiz e o executável.

        Parameters
        ----------
        raiz : Path
            Raiz do repositório.
        ferramenta : str
            Nome ou caminho do ``riscv-tools``.
        """
        self.raiz = raiz
        self.ferramenta = ferramenta
        self.memoria: dict[tuple[str, ...], list[str]] = {}

    def de(self, alvos: tuple[str, ...]) -> list[str]:
        """Lista as fontes dos alvos, em ordem de análise.

        Parameters
        ----------
        alvos : tuple of str
            Componentes do ``provides``.

        Returns
        -------
        list of str
            Os arquivos, a partir da raiz, dependências primeiro.
        """
        if alvos not in self.memoria:
            exe = shutil.which(self.ferramenta)
            if exe is None:
                sys.exit(f"generate_sources: {self.ferramenta} não achado")
            fim = subprocess.run(  # noqa: S603
                [exe, "--root", str(self.raiz), "sources", *alvos],
                check=False,
                capture_output=True,
                text=True,
            )
            if fim.returncode != 0:
                sys.exit(f"generate_sources: {fim.stderr.strip()}")
            self.memoria[alvos] = fim.stdout.split()
        return self.memoria[alvos]


def reescreve_yaml(texto: str, fontes: list[str]) -> str:
    """Troca a lista ``vhdl_sources`` de uma configuração.

    Parameters
    ----------
    texto : str
        Conteúdo do ``config*.yaml``.
    fontes : list of str
        As fontes geradas.

    Returns
    -------
    str
        O conteúdo com a lista nova e o aviso acima dela.

    Raises
    ------
    ValueError
        Se o arquivo não tem uma lista ``vhdl_sources``.
    """
    padrao = re.compile(
        r"(?:^ *# Lista gerada[^\n]*\n)?"
        r"^( +)vhdl_sources:[ ]*\n((?: +- [^\n]*\n)+)",
        re.MULTILINE,
    )
    achado = padrao.search(texto)
    if achado is None:
        raise ValueError("sem lista vhdl_sources")
    recuo = achado.group(1)
    itens = "".join(f"{recuo}  - {f}\n" for f in fontes)
    novo = f"{recuo}# {AVISO}\n{recuo}vhdl_sources:\n{itens}"
    inicio, fim = achado.span()
    return texto[:inicio] + novo + texto[fim:]


def reescreve_json(texto: str, entradas: dict[str, list[str]]) -> str:
    """Troca as fontes de entradas do ``tests.json``.

    Parameters
    ----------
    texto : str
        Conteúdo do arquivo.
    entradas : dict of str to list of str
        As fontes novas de cada entrada.

    Returns
    -------
    str
        O JSON com recuo de 4 espaços e quebra de linha final.
    """
    dados = json.loads(texto)
    for nome, fontes in entradas.items():
        dados[nome]["sources"] = fontes
    return json.dumps(dados, indent=4, ensure_ascii=False) + "\n"


def gera(raiz: Path, fontes: Fontes) -> dict[str, str]:
    """Calcula o conteúdo novo de cada arquivo de lista.

    Parameters
    ----------
    raiz : Path
        Raiz do repositório.
    fontes : Fontes
        O consultor do ``riscv-tools sources``.

    Returns
    -------
    dict of str to str
        O conteúdo novo, por caminho de arquivo.
    """
    novos: dict[str, str] = {}
    for saida in YAMLS:
        texto = (raiz / saida.arquivo).read_text("utf-8")
        novos[saida.arquivo] = reescreve_yaml(texto, fontes.de(saida.alvos))
    texto = (raiz / TESTS_JSON).read_text("utf-8")
    entradas = {e.chave: [*fontes.de(e.alvos), *e.extras] for e in ENTRADAS}
    novos[TESTS_JSON] = reescreve_json(texto, entradas)
    return novos


def main() -> int:
    """Escreve as listas, ou só confere com ``--check``.

    Returns
    -------
    int
        0 quando está tudo em dia ou foi escrito; 1 quando ``--check``
        acha um arquivo desatualizado.
    """
    analisador = argparse.ArgumentParser(description=__doc__)
    analisador.add_argument("--root", default=".", type=Path)
    analisador.add_argument("--tools", default="riscv-tools")
    analisador.add_argument("--check", action="store_true")
    args = analisador.parse_args()
    raiz = args.root.resolve()
    novos = gera(raiz, Fontes(raiz, args.tools))
    velhos = [
        arquivo
        for arquivo, texto in novos.items()
        if (raiz / arquivo).read_text("utf-8") != texto
    ]
    if args.check:
        for arquivo in velhos:
            print(f"desatualizado: {arquivo} (rode make generate-sources)")
        return 1 if velhos else 0
    for arquivo in velhos:
        (raiz / arquivo).write_text(novos[arquivo], "utf-8")
        print(f"escrito: {arquivo}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
