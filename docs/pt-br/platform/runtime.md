# Runtime C: picolibc, crt0 e linker script da toolchain

Este projeto não tem `crt0` nem linker script próprios. Um programa C (ou assembly) é compilado e linkado com o que a toolchain do Infra já traz, e o que é deste hardware fica num único arquivo de plataforma e em três arquivos de código. Este guia diz de onde vem cada peça, como usar e o que o runtime entrega.

## 1. De onde vêm o linker script e o crt0

Ambos estão na toolchain da imagem `ghcr.io/insper-riscv/ci-elf` (a mesma instalação de `GCC_SETUP.md` do Infra, em `/opt/riscv-foundation/riscv32-elf`, com a picolibc do `riscv-gnu-toolchain`; o commit fica no `.tag` da instalação):

| Peça | Arquivo na toolchain | Como chega ao link |
| :--- | :--- | :--- |
| Linker script | `riscv32-unknown-elf/lib/picolibc.ld` | o driver do GCC o acrescenta quando não vê `-T` |
| `crt0` | `riscv32-unknown-elf/lib/crt0-hosted.o` | escolhido em `rv32im-fpga.specs` |
| Biblioteca C | `riscv32-unknown-elf/lib/libc.a` | `--specs=picolibc.specs` |

Para ver os caminhos na máquina em uso:

```bash
riscv32-unknown-elf-gcc -print-file-name=picolibc.ld
riscv32-unknown-elf-gcc --specs=picolibc.specs -print-file-name=crt0-hosted.o
```

## 2. O arquivo de plataforma

`rv32im-fpga.specs`, em `Platform/src/test/internal-mem/runtime/`, é um arquivo de especificação do GCC, escrito pelo `riscv-tools generate-memory-map` a partir do `platform.yaml` (os endereços e tamanhos não são escritos à mão). Ele inclui o `picolibc.specs` e acrescenta só o que é deste hardware:

```text
%include <picolibc.specs>
%rename link rv32imfpga_picolibc_link

*link:
%(rv32imfpga_picolibc_link) --defsym=__flash=0x1000 --defsym=__flash_size=0x7000 --defsym=__ram=0x8000 --defsym=__ram_size=0x27BE0 %{!DRV32_SPIKE:--defsym=rv32_wait_restart=0x100}

*startfile:
crt0-hosted%O%s
```

| Parte | O que faz |
| :--- | :--- |
| `__flash`, `__flash_size` | Onde o `picolibc.ld` põe `.init`, `.text` e `.rodata` (a memória de instruções, de `0x1000`, 28 KB) |
| `__ram`, `__ram_size` | Onde ele põe `.data`, `.bss`, o heap e a pilha (a memória de dados, de `0x8000`). Os 1056 bytes do topo ficam de fora: 24 do `tohost`, do `fromhost` e de 8 livres, 1032 do `stdout` (seção 5) |
| `rv32_wait_restart=0x100` | O endereço fixo da rotina da BOOT_MEMORY em que todo teste termina. Sai do link quando se compila com `-DRV32_SPIKE` (seção 6) |
| `crt0-hosted` | O startup da picolibc: ajusta `sp` e `gp`, copia `.data` da memória de instruções, zera `.bss`, prepara o TLS, roda construtores, chama `main` e chama `exit` com o que `main` retornou |

Fora do `riscv-tools`, o mesmo arquivo serve a qualquer compilação:

```bash
riscv32-unknown-elf-gcc -march=rv32im -mabi=ilp32 -Os --specs=rv32im-fpga.specs \
    programa.c Platform/src/test/internal-mem/runtime/_exit.c -o programa.elf
```

## 3. O que o runtime entrega

Um programa compilado assim é hospedado: `main` pode retornar (o retorno vira `exit`, e daí `_exit`), e a libc completa da picolibc está disponível (`string.h`, `stdlib.h`, `malloc`, `free`, `printf`, `errno`, variáveis globais com construtores e TLS). Medido num programa C comum:

| Seção | Endereço |
| :--- | :--- |
| `_start` (entrada), `.init` | `0x1000` |
| `.text`, `.rodata` (inclui o `.srodata`) | na memória de instruções, depois do `.init` |
| `.data` (inclui o `.sdata`), `.tdata` | VMA `0x8000`, LMA na memória de instruções |
| `.bss` | depois do `.data` |
| heap | de `_end` até `__stack` menos 4 KB |
| `__stack` (valor inicial de `sp`) | `0x2FBE0` |

O `picolibc.ld` reserva 4 KB de pilha como uma região, e o linker para com `a seção .stack não vai caber na região "ram"` se a memória de dados não comportar dados, heap e pilha.

O `memcpy` desta build da picolibc é byte a byte (`lbu` da memória de instruções, `sb` na memória de dados), e é ele que copia o `.data`; a porta B da memória de instruções atende leituras de byte e de meia palavra como a memória de dados. Os testes que exercitam isso são `c/data-init-*`, `c/bss-zero` e `c/struct-init-heap`.

## 4. Os arquivos do projeto

Em `Platform/src/test/internal-mem/runtime/`:

| Arquivo | Papel |
| :--- | :--- |
| `boot_memory.S`, `boot_memory.ld` | A BOOT_MEMORY, gravada uma vez: limpa as palavras compartilhadas, pula para `0x1000` (`RV32_BOOT_ENTRY`) e guarda o `rv32_wait_restart` em `0x100` (ver [boot.md](boot.md)) |
| `memory_map.h` | Gerado do `platform.yaml`: os endereços do `tohost`, do `fromhost`, do `stdout`, da UART e da entrada do boot (`RV32_BOOT_ENTRY`, `0x1000`), que a BOOT_MEMORY, o `_exit.c`, o `stdio.c` e o `spike_exit.S` incluem |
| `_exit.c` | O `_exit` em que o `crt0` termina: código 0 é PASS (`tohost` `1`), qualquer outro é FAIL (`tohost` `(código << 1) | 1`); depois salta para o `rv32_wait_restart` |
| `stdio.c` | A função de escrita do `stdout` (seção 5) |
| `spike_exit.S` | O substituto do `rv32_wait_restart` para o ELF do Spike (seção 6) |

No `config.yaml`: `toolchain.specs` aponta para o `rv32im-fpga.specs`, `paths.sources` lista `_exit.c` e `stdio.c` (compilados em todo teste), `paths.boot_memory` e `paths.boot_memory_linker_script` apontam para a BOOT_MEMORY, e `emulator.sources` e `emulator.gcc_flags` montam o ELF do Spike.

## 5. Saída de dados (`stdout`)

Na `internal-mem`, o `stdout` (e `stderr`) vai à UART serial e é espelhado num buffer de 1 KB na memória de dados, que o host lê por JTAG depois do teste. A região fica no topo da memória de dados, fora do espaço que o linker dá ao programa:

| Endereço | Conteúdo |
| :--- | :--- |
| `0x0002FBE0` | `length`: bytes escritos, no máximo 1024 |
| `0x0002FBE4` | `truncated`: 1 quando algum byte não coube |
| `0x0002FBE8` | `data`: 1024 bytes |

O buffer é linear: quando enche, a escrita para e `truncated` fica em 1. A BOOT_MEMORY zera o cabeçalho a cada início. O `stdin` da `internal-mem` lê a UART; no Spike devolve fim de arquivo. `printf`, `puts` e `putchar` funcionam sem alteração no código C; o teste `c/stdout-printf` confere o conteúdo e o `c/stdout-truncate` confere o estouro. O host lê essa região com o `dump-data`, no endereço `0x27BE0` relativo ao início da memória de dados.

O `printf` completo (com suporte a `double`) custa cerca de 12 KB dos 28 KB da memória de instruções.

## 6. O Spike

O programa de um teste termina no `rv32_wait_restart`, que no hardware é código da BOOT_MEMORY, num endereço fixo, e a imagem do teste não tem nada lá. Para o Spike, o ELF é montado à parte, com `-DRV32_SPIKE` (que tira o endereço fixo do link) e com `Platform/src/test/internal-mem/runtime/spike_exit.S`, que define o `rv32_wait_restart` como código comum (uma espera, já que o teste escreveu o `tohost`, onde o Spike para). `tohost` e `fromhost` são símbolos absolutos nas palavras reservadas do topo da memória de dados, então o arquivo não ocupa espaço e todo endereço do ELF do Spike, e portanto de um golden, é o da imagem que o hardware carrega.

## 7. Limites conhecidos

- O ISA é `rv32im`: sem ponto flutuante em hardware (`float` e `double` rodam por software, pela libgcc).
- O `crt0` e a `libc.a` não usam CSR, e a picolibc não faz semihosting. O núcleo implementa Zicsr e traps (ver o Core), e a BOOT aponta `mtvec` para `rv32_boot_trap`, que o `crt0` não altera.

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
