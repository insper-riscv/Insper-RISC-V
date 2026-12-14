-- ===========================================================================
-- Mapa de memória da plataforma, gerado por
-- `riscv-tools generate-memory-map` a partir de src/simulation/modular/platform.yaml.
--
-- Não edite à mão: mude o YAML da plataforma e rode o comando de novo. Os
-- limites estão em KiB, como os genéricos do núcleo, e os endereços dos
-- periféricos em bytes.
-- ===========================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.config_pkg.ADDR_BITS;
use work.config_pkg.addr_st;

package modular_map_pkg is

	-- O perfil é o RV32E (16 registradores); falso é o RV32I (32).
	constant IS_E                : boolean  := false;
	-- A extensão M está no perfil.
	constant HAS_M               : boolean  := true;
	-- A extensão Zmmul está no perfil.
	constant HAS_ZMMUL           : boolean  := true;
	-- A extensão Zicsr está no perfil.
	constant HAS_ZICSR           : boolean  := true;
	-- A extensão Zicntr está no perfil.
	constant HAS_ZICNTR          : boolean  := false;
	-- A extensão Zihpm está no perfil.
	constant HAS_ZIHPM           : boolean  := false;
	-- A extensão Zimop está no perfil.
	constant HAS_ZIMOP           : boolean  := true;
	-- A extensão Zicond está no perfil.
	constant HAS_ZICOND          : boolean  := true;
	-- A extensão Zihintntl está no perfil.
	constant HAS_ZIHINTNTL       : boolean  := false;
	-- A extensão Zihintpause está no perfil.
	constant HAS_ZIHINTPAUSE     : boolean  := false;
	-- A extensão Zifencei está no perfil.
	constant HAS_ZIFENCEI        : boolean  := false;
	-- A extensão Zicclsm está no perfil.
	constant HAS_ZICCLSM         : boolean  := true;
	-- A extensão Interrupts está no perfil.
	constant HAS_INTERRUPTS      : boolean  := true;
	-- A extensão Sscofpmf está no perfil.
	constant HAS_SSCOFPMF        : boolean  := false;
	-- A extensão Access_faults está no perfil.
	constant HAS_ACCESS_FAULTS   : boolean  := false;
	-- Expoente do tamanho da BOOT_MEMORY, em [0, 2**BOOT_MEMORY_BITS).
	constant BOOT_MEMORY_BITS       : natural  := 12;
	-- Tamanho da BOOT_MEMORY, em bytes.
	constant BOOT_MEMORY_SIZE_BYTES : positive := 4096;
	-- Base da FLASH, em KiB, logo depois da BOOT_MEMORY.
	constant FLASH_BASE_KIB      : natural  := 4;
	-- Fim exclusivo da FLASH, em KiB.
	constant FLASH_END_KIB       : natural  := 1024;
	-- Armazenamento da FLASH, em bytes: a menor potência de dois que cobre
	-- [0, fim da FLASH).
	constant FLASH_STORAGE_BYTES : positive := 1048576;
	-- A FLASH é alcançada pelo barramento (verdadeiro) ou pela porta direta (falso).
	constant FLASH_ON_BUS        : boolean  := false;
	-- Base da RAM, em KiB.
	constant RAM_BASE_KIB        : natural  := 1024;
	-- Fim exclusivo da RAM, em KiB.
	constant RAM_END_KIB         : natural  := 2048;
	-- Armazenamento da RAM, em bytes: a menor potência de dois que cobre
	-- o tamanho da RAM.
	constant RAM_STORAGE_BYTES   : positive := 1048576;
	-- Página de 4 KiB no topo da RAM (bits 31:12 do endereço), onde ficam as
	-- palavras que o hospedeiro compartilha com o programa.
	constant RAM_LAST_PAGE       : std_logic_vector(19 downto 0) :=
		x"001FF";
	-- A RAM é alcançada pelo barramento (verdadeiro) ou pela porta direta (falso).
	constant RAM_ON_BUS          : boolean  := false;
	-- Existe cache de instruções.
	constant HAS_ICACHE          : boolean  := false;
	-- Existe cache de dados.
	constant HAS_DCACHE          : boolean  := false;
	-- Tamanho da cache de instruções, em bits (256 se não existe).
	constant ICACHE_SIZE_BITS    : positive := 256;
	-- Tamanho da cache de dados, em bits (256 se não existe).
	constant DCACHE_SIZE_BITS    : positive := 256;
	-- Largura da janela de endereços da cache de instruções, em bits: a tag guarda os bits abaixo dela (26 é 64 MiB, 27 é 128 MiB).
	constant I_CACHE_WINDOW_BITS : natural  := 26;
	-- Largura da janela de endereços da cache de dados, em bits: a tag guarda os bits abaixo dela (26 é 64 MiB, 27 é 128 MiB).
	constant D_CACHE_WINDOW_BITS : natural  := 26;

	-- Número de periféricos do mapa, o tamanho das tabelas abaixo.
	constant PERIPH_COUNT : natural := 8;
	-- Periféricos estritos: o interconector termina com erro o acesso ao que sobra da janela depois dos registradores.
	constant STRICT_PERIPH : boolean := true;
	-- Tabela de endereços, um por periférico.
	type periph_addr_array_t is array (natural range <>) of addr_st;

	-- Endereço base do periférico TIMER.
	constant TIMER_BASE : addr_st := std_logic_vector(resize(unsigned'(x"80000000"), ADDR_BITS));
	-- Índice do periférico TIMER nas tabelas PERIPH_BASES e PERIPH_MASKS.
	constant TIMER_INDEX : natural := 0;

	-- Endereço base do periférico SWITCHES.
	constant SWITCHES_BASE : addr_st := std_logic_vector(resize(unsigned'(x"90000000"), ADDR_BITS));
	-- Índice do periférico SWITCHES nas tabelas PERIPH_BASES e PERIPH_MASKS.
	constant SWITCHES_INDEX : natural := 1;

	-- Endereço base do periférico KEYS.
	constant KEYS_BASE : addr_st := std_logic_vector(resize(unsigned'(x"A0000000"), ADDR_BITS));
	-- Índice do periférico KEYS nas tabelas PERIPH_BASES e PERIPH_MASKS.
	constant KEYS_INDEX : natural := 2;

	-- Endereço base do periférico UART.
	constant UART_BASE : addr_st := std_logic_vector(resize(unsigned'(x"B0000000"), ADDR_BITS));
	-- Índice do periférico UART nas tabelas PERIPH_BASES e PERIPH_MASKS.
	constant UART_INDEX : natural := 3;

	-- Endereço base do periférico UART_JTAG.
	constant UART_JTAG_BASE : addr_st := std_logic_vector(resize(unsigned'(x"C0000000"), ADDR_BITS));
	-- Índice do periférico UART_JTAG nas tabelas PERIPH_BASES e PERIPH_MASKS.
	constant UART_JTAG_INDEX : natural := 4;

	-- Endereço base do periférico DISPLAY.
	constant DISPLAY_BASE : addr_st := std_logic_vector(resize(unsigned'(x"D0000000"), ADDR_BITS));
	-- Índice do periférico DISPLAY nas tabelas PERIPH_BASES e PERIPH_MASKS.
	constant DISPLAY_INDEX : natural := 5;

	-- Endereço base do periférico CLINT.
	constant CLINT_BASE : addr_st := std_logic_vector(resize(unsigned'(x"E0000000"), ADDR_BITS));
	-- Índice do periférico CLINT nas tabelas PERIPH_BASES e PERIPH_MASKS.
	constant CLINT_INDEX : natural := 6;

	-- Endereço base do periférico PLIC.
	constant PLIC_BASE : addr_st := std_logic_vector(resize(unsigned'(x"F0000000"), ADDR_BITS));
	-- Índice do periférico PLIC nas tabelas PERIPH_BASES e PERIPH_MASKS.
	constant PLIC_INDEX : natural := 7;

	-- Base de cada periférico, na ordem de `peripherals`.
	constant PERIPH_BASES : periph_addr_array_t(0 to PERIPH_COUNT - 1) := (
		TIMER_INDEX => TIMER_BASE,
		SWITCHES_INDEX => SWITCHES_BASE,
		KEYS_INDEX => KEYS_BASE,
		UART_INDEX => UART_BASE,
		UART_JTAG_INDEX => UART_JTAG_BASE,
		DISPLAY_INDEX => DISPLAY_BASE,
		CLINT_INDEX => CLINT_BASE,
		PLIC_INDEX => PLIC_BASE
	);

	-- Máscara de cada janela: o periférico i responde quando (endereço and PERIPH_MASKS(i)) = PERIPH_BASES(i); a janela é a menor potência de dois que cobre o tamanho, com no mínimo 16 bytes.
	constant PERIPH_MASKS : periph_addr_array_t(0 to PERIPH_COUNT - 1) := (
		TIMER_INDEX => std_logic_vector(resize(unsigned'(x"FFFFFFE0"), ADDR_BITS)),
		SWITCHES_INDEX => std_logic_vector(resize(unsigned'(x"FFFFFFC0"), ADDR_BITS)),
		KEYS_INDEX => std_logic_vector(resize(unsigned'(x"FFFFFFC0"), ADDR_BITS)),
		UART_INDEX => std_logic_vector(resize(unsigned'(x"FFFFFC00"), ADDR_BITS)),
		UART_JTAG_INDEX => std_logic_vector(resize(unsigned'(x"FFFFFC00"), ADDR_BITS)),
		DISPLAY_INDEX => std_logic_vector(resize(unsigned'(x"FFFFFC00"), ADDR_BITS)),
		CLINT_INDEX => std_logic_vector(resize(unsigned'(x"FFFF0000"), ADDR_BITS)),
		PLIC_INDEX => std_logic_vector(resize(unsigned'(x"FFC00000"), ADDR_BITS))
	);

	-- Frequência do clock do domínio do núcleo e do CLINT, em Hz.
	constant CLOCK_HZ          : positive := 10000000;
	-- Frequência com que o mtime do CLINT conta, em Hz; é independente do CSR time.
	constant MTIME_HZ          : positive := 10000000;
	-- Ciclos de clock por incremento do mtime (tick_cycles do CLINT).
	constant CLINT_TICK_CYCLES : positive := 1;

	-- Número de fontes do PLIC (o maior identificador de fonte).
	constant PLIC_N_SOURCES     : positive := 6;
	-- Largura da prioridade e do limiar do PLIC, em bits.
	constant PLIC_PRIORITY_BITS : positive := 3;
	-- Largura do endereço de palavra da janela do PLIC.
	constant PLIC_ADDR_WIDTH    : positive := 20;
	-- Identificador da fonte UART no PLIC.
	constant IRQ_UART : positive := 1;
	-- Identificador da fonte UART_JTAG no PLIC.
	constant IRQ_UART_JTAG : positive := 2;
	-- Identificador da fonte SWITCHES no PLIC.
	constant IRQ_SWITCHES : positive := 3;
	-- Identificador da fonte KEYS no PLIC.
	constant IRQ_KEYS : positive := 4;
	-- Identificador da fonte TIMER no PLIC.
	constant IRQ_TIMER : positive := 5;
	-- Identificador da fonte FLASH no PLIC.
	constant IRQ_FLASH : positive := 6;

	-- Número de temporizadores de uso geral do mapa (`kind: timer`), o tamanho das tabelas abaixo.
	constant TIMER_COUNT : natural := 1;
	-- Índice de cada temporizador nas tabelas PERIPH_BASES e PERIPH_MASKS, na ordem de `peripherals`.
	constant TIMER_INDICES : integer_vector(0 to TIMER_COUNT - 1) := (
		0 => TIMER_INDEX
	);
	-- Fonte do PLIC de cada temporizador, na mesma ordem (zero sem PLIC).
	constant TIMER_IRQ_IDS : integer_vector(0 to TIMER_COUNT - 1) := (
		0 => IRQ_TIMER
	);


    -- Nome novo de IS_E.
    constant RVE                : boolean := IS_E;
    -- Nome novo de HAS_M.
    constant ISA_M              : boolean := HAS_M;
    -- Nome novo de HAS_ZMMUL.
    constant ISA_ZMMUL          : boolean := HAS_ZMMUL;
    -- Nome novo de HAS_ZICSR.
    constant ISA_ZICSR          : boolean := HAS_ZICSR;
    -- Nome novo de HAS_ZICNTR.
    constant ISA_ZICNTR         : boolean := HAS_ZICNTR;
    -- Nome novo de HAS_ZIHPM.
    constant ISA_ZIHPM          : boolean := HAS_ZIHPM;
    -- Nome novo de HAS_ZIMOP.
    constant ISA_ZIMOP          : boolean := HAS_ZIMOP;
    -- Nome novo de HAS_ZICOND.
    constant ISA_ZICOND         : boolean := HAS_ZICOND;
    -- Nome novo de HAS_ZIHINTNTL.
    constant ISA_ZIHINTNTL      : boolean := HAS_ZIHINTNTL;
    -- Nome novo de HAS_ZIHINTPAUSE.
    constant ISA_ZIHINTPAUSE    : boolean := HAS_ZIHINTPAUSE;
    -- Nome novo de HAS_ZIFENCEI.
    constant ISA_ZIFENCEI       : boolean := HAS_ZIFENCEI;
    -- Nome novo de HAS_ZICCLSM.
    constant ISA_ZICCLSM        : boolean := HAS_ZICCLSM;
    -- Nome novo de HAS_INTERRUPTS.
    constant PRIV_M_INTERRUPTS  : boolean := HAS_INTERRUPTS;
    -- Nome novo de HAS_SSCOFPMF.
    constant ISA_SSCOFPMF       : boolean := HAS_SSCOFPMF;
    -- Nome novo de HAS_ACCESS_FAULTS.
    constant PRIV_ACCESS_FAULTS : boolean := HAS_ACCESS_FAULTS;
    -- Nome novo de HAS_ICACHE.
    constant MEM_L1I            : boolean := HAS_ICACHE;
    -- Nome novo de HAS_DCACHE.
    constant MEM_L1D            : boolean := HAS_DCACHE;

    -- Nome por função de FLASH_BASE_KIB.
    constant INSTR_BASE_KIB         : natural := FLASH_BASE_KIB;
    -- Nome por função de FLASH_END_KIB.
    constant INSTR_END_KIB          : natural := FLASH_END_KIB;
    -- Nome por função de FLASH_STORAGE_BYTES.
    constant INSTR_STORAGE_BYTES    : positive := FLASH_STORAGE_BYTES;
    -- Nome por função de FLASH_ON_BUS.
    constant INSTR_ON_BUS           : boolean := FLASH_ON_BUS;
    -- Nome por função de RAM_BASE_KIB.
    constant DATA_BASE_KIB          : natural := RAM_BASE_KIB;
    -- Nome por função de RAM_END_KIB.
    constant DATA_END_KIB           : natural := RAM_END_KIB;
    -- Nome por função de RAM_STORAGE_BYTES.
    constant DATA_STORAGE_BYTES     : positive := RAM_STORAGE_BYTES;
    -- Nome por função de RAM_LAST_PAGE.
    constant DATA_LAST_PAGE         : std_logic_vector := RAM_LAST_PAGE;
    -- Nome por função de RAM_ON_BUS.
    constant DATA_ON_BUS            : boolean := RAM_ON_BUS;

end package modular_map_pkg;
