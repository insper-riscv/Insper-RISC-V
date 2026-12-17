"""Confere que cada top declara os generics de chave do seu pacote.

Um generic de chave (como ``mem_l1i``) que o top não declara quebra a
elaboração com ``cannot find in top entity generic`` quando o teste ou
a plataforma o passa ao GHDL. As constantes da ISA e do privilégio
ficam de fora de todos os tops, porque o núcleo e o SoC as leem do
``config_pkg``. Um pacote sem nenhum nome novo também é erro, para a
conferência nunca passar por não ter o que conferir.
"""

import re
import sys
from pathlib import Path

# Pacote gerado de cada plataforma e os tops que recebem os generics.
PLATFORMS: dict[str, list[str]] = {
    "src/simulation/internal-mem/rtl/internal_mem_map_pkg.vhd": [
        "src/simulation/internal-mem/rtl/rv32i3stage_core_sim_test.vhd",
        "src/simulation/internal-mem/quartus/core_fpga_test.vhd",
    ],
    "src/cyclone-v/de0-cv/de0_cv_map_pkg.vhd": [
        "src/cyclone-v/de0-cv/de0-cv_sim_top.vhd",
    ],
    "src/cyclone-v/external-data/external_data_map_pkg.vhd": [
        "src/cyclone-v/external-data/external-data_sim_top.vhd",
    ],
    "src/simulation/template/rtl/template_map_pkg.vhd": [
        "src/simulation/template/rtl/template_sim_top.vhd",
    ],
    "src/simulation/modular/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
    "src/simulation/test-integrated/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
    "src/simulation/test-external-data/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
    "src/simulation/test-external-instruction/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
    "src/simulation/test-external/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
    "src/cyclone-v/fpga-integrated/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
    "src/cyclone-v/fpga-external-data/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
    "src/cyclone-v/fpga-external-instruction/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
    "src/cyclone-v/fpga-external/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
    "src/cyclone-v/fpga-uart-jtag/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
    "src/cyclone-v/fpga-uart-pins/modular_map_pkg.vhd": [
        "Platform/src/simulation/modular_sim_top.vhd",
    ],
}

# Tops sem cache: os generics de cache só existem nos tops com cache.
CACHE = {"MEM_L1I", "MEM_L1D"}
NO_CACHE = {
    "src/simulation/internal-mem/quartus/core_fpga_test.vhd",
}

# Constantes da ISA e do privilégio: o núcleo e o SoC as leem do
# config_pkg da plataforma, então nenhum top as declara como generic.
ISA = ("RV64", "RVE", "ISA_", "PRIV_", "CAP_")

# Lugar das memórias, fora das chaves conferidas: os tops que o
# escolhem têm os generics instr_on_bus e data_on_bus, e os demais o
# leem do pacote.
PLACEMENT = {"MEM_INSTR_ON_BUS", "MEM_DATA_ON_BUS"}

# Nomes novos das chaves; o pacote também declara os anteriores.
SWITCH = r"(?:ISA|PRIV|MEM|CAP|SOC)_\w+|RVE|RV64"
CONSTANT = re.compile(rf"constant\s+({SWITCH})\s*:\s*boolean\b", re.IGNORECASE)
GENERIC = re.compile(rf"^\s*({SWITCH})\s*:", re.IGNORECASE | re.MULTILINE)


def names(pattern: re.Pattern[str], path: Path) -> set[str]:
    """Devolve os nomes de chave que o padrão acha no arquivo.

    Parameters
    ----------
    pattern : re.Pattern
        Expressão com o nome no primeiro grupo.
    path : Path
        Arquivo VHDL.

    Returns
    -------
    set of str
        Os nomes, em maiúsculas.
    """
    return {n.upper() for n in pattern.findall(path.read_text("utf-8"))}


def exempt_for(top: str, name: str) -> bool:
    """Diga se o top é dispensado de declarar o generic.

    Parameters
    ----------
    top : str
        Caminho do top, relativo à raiz do repositório.
    name : str
        Nome da chave, em maiúsculas.

    Returns
    -------
    bool
        Verdadeiro para a ISA e o privilégio em qualquer top, e para as
        caches nos tops sem cache.
    """
    return (
        name.startswith(ISA)
        or name in PLACEMENT
        or (top in NO_CACHE and name in CACHE)
    )


def missing(root: Path) -> list[str]:
    """Lista os generics de chave do pacote que o top não declara.

    Parameters
    ----------
    root : Path
        Raiz do repositório.

    Returns
    -------
    list of str
        Uma mensagem por par (top, generic) ausente, e uma por pacote
        sem nenhum nome de chave.
    """
    problems: list[str] = []
    for package, tops in PLATFORMS.items():
        wanted = names(CONSTANT, root / package)
        if not wanted:
            problems.append(f"{package}: nenhum nome de chave no pacote")
        for top in tops:
            absent = wanted - names(GENERIC, root / top)
            problems += [
                f"{top}: falta o generic {n.lower()}"
                for n in sorted(absent)
                if not exempt_for(top, n)
            ]
    return problems


def main() -> int:
    """Imprime os generics ausentes e devolve o código de saída."""
    problems = missing(Path(__file__).resolve().parents[1])
    print(
        "\n".join(problems)
        or "todos os generics de chave do pacote estão nos tops"
    )
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
