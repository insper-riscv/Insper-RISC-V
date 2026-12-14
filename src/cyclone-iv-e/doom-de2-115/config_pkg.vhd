-- ============================================================================
-- Pacote de configuração da plataforma (constantes de elaboração)
--
-- Gerado por `riscv-tools` a partir de src/cyclone-iv-e/doom-de2-115/platform.yaml.
-- Não edite à mão: mude o YAML da plataforma e gere de novo.
--
-- A unidade tem o nome do pacote padrão do Common-Components e as mesmas
-- constantes e tipos, então esta versão ocupa o lugar dele na lista de fontes.
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.utils_pkg.all;

package config_pkg is

    -- Configuração base do processador

    -- Base de 64 bits (RV64) quando verdadeiro, de 32 bits (RV32) quando falso.
    constant IS_64     : boolean := false;
    -- Base E (16 registradores) quando verdadeiro, base I (32) quando falso.
    constant IS_E : boolean := false;
    -- Largura do endereço físico em bits, de 16 a XLEN (o núcleo não tem MMU, então o endereço efetivo nunca passa de XLEN bits).
    constant ADDR_BITS : natural := 32;

    -- Constantes auxiliares derivadas da configuração base

    -- Largura em bits da palavra de dados, do PC lógico e dos registradores.
    constant XLEN     : natural := pick(IS_64, 64, 32);
    -- Largura em bits do índice de registrador: 4 na base E e 5 na base I.
    constant REG_BITS : natural := pick(IS_E, 4, 5);
    -- Número de registradores de uso geral, 2 elevado a REG_BITS.
    constant NUM_REGS : natural := 2 ** REG_BITS;

    -- Definições de tipos derivados da configuração base

    -- Palavra de dados de XLEN bits.
    subtype word_st is std_logic_vector((XLEN - 1) downto 0);

    -- Índice de registrador de uso geral de REG_BITS bits.
    subtype reg_st is std_logic_vector((REG_BITS - 1) downto 0);

    -- Endereço físico de ADDR_BITS bits.
    subtype addr_st is std_logic_vector((ADDR_BITS - 1) downto 0);

    -- Endereço de mapa em bytes, com um bit a mais para representar o fim exclusivo 2**ADDR_BITS.
    subtype map_addr_st is unsigned(ADDR_BITS downto 0);

    -- Ajuste do sistema de memória

    -- Existe cache de instruções; exige FLASH_ON_BUS.
    constant HAS_ICACHE   : boolean := true;
    -- A FLASH é alcançada pelo barramento (verdadeiro) ou pela porta direta do núcleo (falso).
    constant FLASH_ON_BUS : boolean := true;
    -- A RAM é alcançada pelo barramento (verdadeiro) ou pela porta direta do núcleo (falso).
    constant RAM_ON_BUS   : boolean := true;
    -- Existe cache de dados; exige RAM_ON_BUS.
    constant HAS_DCACHE   : boolean := true;

    -- Extensões de memória

    -- Acesso desalinhado à memória principal atendido em hardware (Zicclsm).
    constant HAS_ZICCLSM  : boolean := true;
    -- Extensão Zifencei (fence.i) presente.
    constant HAS_ZIFENCEI : boolean := true;

    -- Extensões do conjunto de instruções I

    -- Extensão Zimop (mop.r.n e mop.rr.n) presente.
    constant HAS_ZIMOP         : boolean := true;
    -- Extensão Zicond (czero.eqz e czero.nez) presente.
    constant HAS_ZICOND        : boolean := true;

    -- Extensões MISA

    -- Extensão Zmmul (só multiplicação) presente.
    constant HAS_ZMMUL         : boolean := true;
    -- Extensão M (multiplicação e divisão) presente; se true, Zmmul é ignorada.
    constant HAS_M             : boolean := true;

    -- Extensões de controle e status

    -- Extensão Zicsr e tratamento de exceções do modo máquina presentes.
    constant HAS_ZICSR         : boolean := true;
    -- Interrupções de máquina presentes (mip e mie); exige HAS_ZICSR.
    constant HAS_INTERRUPTS    : boolean := true;
    -- Falhas de acesso (causas 1, 5 e 7) geradas fora do mapa válido; exige HAS_ZICSR.
    constant HAS_ACCESS_FAULTS : boolean := true;
    -- Extensão Zicntr (mcycle, minstret, time) presente; exige HAS_ZICSR.
    constant HAS_ZICNTR        : boolean := true;
    -- Extensão Zihpm (contadores de eventos) presente; exige HAS_ZICSR.
    constant HAS_ZIHPM         : boolean := true;
    -- Extensão Sscofpmf (estouro de contador de eventos) presente; exige HAS_ZIHPM e HAS_INTERRUPTS.
    constant HAS_SSCOFPMF      : boolean := true;

    -- Extensões Hint

    -- Extensão Zihintntl (dicas ntl.*) presente.
    constant HAS_ZIHINTNTL     : boolean := true;
    -- Extensão Zihintpause (dica pause) presente.
    constant HAS_ZIHINTPAUSE   : boolean := true;

    -- Constantes derivadas de dependências entre extensões

    -- Multiplicação presente, por M ou por Zmmul.
    constant HAS_MULTIPLICATION : boolean := HAS_M or HAS_ZMMUL;
    -- Algum contador de hardware presente, Zicntr ou Zihpm.
    constant HAS_ANY_COUNTER    : boolean := HAS_ZICNTR or HAS_ZIHPM;
    -- Interrupção de estouro de contador (Sscofpmf) ativa, o que exige Zihpm e interrupções.
    constant HAS_SSCOF          : boolean := HAS_SSCOFPMF and HAS_ZIHPM and HAS_INTERRUPTS;

    -- Nome novo de IS_64.
    constant RV64               : boolean := IS_64;
    -- Nome novo de IS_E.
    constant RVE                : boolean := IS_E;
    -- Nome novo de HAS_ICACHE.
    constant MEM_L1I            : boolean := HAS_ICACHE;
    -- Nome novo de HAS_DCACHE.
    constant MEM_L1D            : boolean := HAS_DCACHE;
    -- Nome novo de HAS_ZICCLSM.
    constant ISA_ZICCLSM        : boolean := HAS_ZICCLSM;
    -- Nome novo de HAS_ZIFENCEI.
    constant ISA_ZIFENCEI       : boolean := HAS_ZIFENCEI;
    -- Nome novo de HAS_ZIMOP.
    constant ISA_ZIMOP          : boolean := HAS_ZIMOP;
    -- Nome novo de HAS_ZICOND.
    constant ISA_ZICOND         : boolean := HAS_ZICOND;
    -- Nome novo de HAS_ZMMUL.
    constant ISA_ZMMUL          : boolean := HAS_ZMMUL;
    -- Nome novo de HAS_M.
    constant ISA_M              : boolean := HAS_M;
    -- Nome novo de HAS_ZICSR.
    constant ISA_ZICSR          : boolean := HAS_ZICSR;
    -- Nome novo de HAS_INTERRUPTS.
    constant PRIV_M_INTERRUPTS  : boolean := HAS_INTERRUPTS;
    -- Nome novo de HAS_ACCESS_FAULTS.
    constant PRIV_ACCESS_FAULTS : boolean := HAS_ACCESS_FAULTS;
    -- Nome novo de HAS_ZICNTR.
    constant ISA_ZICNTR         : boolean := HAS_ZICNTR;
    -- Nome novo de HAS_ZIHPM.
    constant ISA_ZIHPM          : boolean := HAS_ZIHPM;
    -- Nome novo de HAS_SSCOFPMF.
    constant ISA_SSCOFPMF       : boolean := HAS_SSCOFPMF;
    -- Nome novo de HAS_ZIHINTNTL.
    constant ISA_ZIHINTNTL      : boolean := HAS_ZIHINTNTL;
    -- Nome novo de HAS_ZIHINTPAUSE.
    constant ISA_ZIHINTPAUSE    : boolean := HAS_ZIHINTPAUSE;
    -- Nome novo de HAS_ANY_COUNTER.
    constant CAP_COUNTERS       : boolean := HAS_ANY_COUNTER;

    -- Configurações das memórias principais (BOOT, $I, FLASH, $D e RAM).

    -- Configurações da BOOT_MEMORY (memória de inicialização).

    -- Expoente do tamanho da BOOT_MEMORY, que ocupa os endereços [0, 2**BOOT_MEMORY_BITS).
    constant BOOT_MEMORY_BITS  : natural    := 12;
    -- Base da BOOT_MEMORY em bytes, sempre o endereço 0.
    constant BOOT_MEMORY_BASE  : map_addr_st := to_unsigned(0, ADDR_BITS + 1);
    -- Fim exclusivo da BOOT_MEMORY em bytes, 2**BOOT_MEMORY_BITS.
    constant BOOT_MEMORY_END   : map_addr_st := shift_left(to_unsigned(1, ADDR_BITS + 1), BOOT_MEMORY_BITS);

    -- Configurações da FLASH (memória de instruções)

    -- Largura em bits da janela de endereços da cache de instruções, se cache estiver habilitada (12 = 4 KiB).
    constant I_CACHE_WINDOW_BITS : natural    := 26;
    -- Base da FLASH em bytes, logo depois da BOOT_MEMORY.
    constant FLASH_BASE          : map_addr_st := resize(unsigned'(x"00001000"), ADDR_BITS + 1);
    -- Fim exclusivo da FLASH em bytes.
    constant FLASH_END           : map_addr_st := resize(unsigned'(x"00400000"), ADDR_BITS + 1);
    -- Janela da FLASH que o roteador de regiões cobre, em KiB (o tamanho da região).
    constant FLASH_WINDOW_KIB    : natural    := 4092;
    -- Byte do chip onde a FLASH começa (0 sem `offset`).
    constant FLASH_CHIP_OFFSET   : natural  := 130027520;
    -- Bits baixos do endereço do SoC que percorrem a FLASH.
    constant FLASH_CHIP_LOW_BITS : natural  := 22;
    -- A FLASH usa uma constante nos bits altos, sem somador.
    constant FLASH_CHIP_ALIGNED  : boolean  := true;
    -- Constante dos bits altos da FLASH (vale com CHIP_ALIGNED).
    constant FLASH_CHIP_HIGH     : natural  := 31;

    -- Configurações da RAM (memória de dados)

    -- Largura em bits da janela de endereços da cache de dados, se cache estiver habilitada (12 = 4 KiB).
    constant D_CACHE_WINDOW_BITS : natural    := 26;
    -- Base da RAM em bytes.
    constant RAM_BASE            : map_addr_st := resize(unsigned'(x"40000000"), ADDR_BITS + 1);
    -- Fim exclusivo da RAM em bytes.
    constant RAM_END             : map_addr_st := resize(unsigned'(x"43C00000"), ADDR_BITS + 1);
    -- Byte do chip onde a RAM começa (0 sem `offset`).
    constant RAM_CHIP_OFFSET   : natural  := 0;
    -- Bits baixos do endereço do SoC que percorrem a RAM.
    constant RAM_CHIP_LOW_BITS : natural  := 26;
    -- A RAM usa uma constante nos bits altos, sem somador.
    constant RAM_CHIP_ALIGNED  : boolean  := true;
    -- Constante dos bits altos da RAM (vale com CHIP_ALIGNED).
    constant RAM_CHIP_HIGH     : natural  := 0;

    -- Devolve o nome da ISA configurada, como rv32im_zicclsm, na ordem canônica das extensões.
    function isa_string return string;

    -- Confere as dependências entre as constantes e falha na elaboração quando a configuração é
    -- inválida; devolve sempre verdadeiro.

    function check_isa return boolean;

    -- Nome por função de FLASH_ON_BUS.
    constant INSTR_ON_BUS           : boolean := FLASH_ON_BUS;
    -- Nome por função de RAM_ON_BUS.
    constant DATA_ON_BUS            : boolean := RAM_ON_BUS;
    -- Nome por função de FLASH_BASE.
    constant INSTR_BASE             : map_addr_st := FLASH_BASE;
    -- Nome por função de FLASH_END.
    constant INSTR_END              : map_addr_st := FLASH_END;
    -- Nome por função de FLASH_WINDOW_KIB.
    constant INSTR_WINDOW_KIB       : natural := FLASH_WINDOW_KIB;
    -- Nome por função de FLASH_CHIP_OFFSET.
    constant INSTR_CHIP_OFFSET      : natural := FLASH_CHIP_OFFSET;
    -- Nome por função de FLASH_CHIP_LOW_BITS.
    constant INSTR_CHIP_LOW_BITS    : natural := FLASH_CHIP_LOW_BITS;
    -- Nome por função de FLASH_CHIP_ALIGNED.
    constant INSTR_CHIP_ALIGNED     : boolean := FLASH_CHIP_ALIGNED;
    -- Nome por função de FLASH_CHIP_HIGH.
    constant INSTR_CHIP_HIGH        : natural := FLASH_CHIP_HIGH;
    -- Nome por função de RAM_BASE.
    constant DATA_BASE              : map_addr_st := RAM_BASE;
    -- Nome por função de RAM_END.
    constant DATA_END               : map_addr_st := RAM_END;
    -- Nome por função de RAM_CHIP_OFFSET.
    constant DATA_CHIP_OFFSET       : natural := RAM_CHIP_OFFSET;
    -- Nome por função de RAM_CHIP_LOW_BITS.
    constant DATA_CHIP_LOW_BITS     : natural := RAM_CHIP_LOW_BITS;
    -- Nome por função de RAM_CHIP_ALIGNED.
    constant DATA_CHIP_ALIGNED      : boolean := RAM_CHIP_ALIGNED;
    -- Nome por função de RAM_CHIP_HIGH.
    constant DATA_CHIP_HIGH         : natural := RAM_CHIP_HIGH;

end package config_pkg;

package body config_pkg is

    function isa_string return string is

        -- Texto acumulado, com folga para todas as extensões.
        variable text  : string(1 to 128) := (others => ' ');
        -- Número de caracteres já escritos em text.
        variable count : natural          := 0;

        -- Acrescenta o trecho s ao final do texto.

        procedure add (
            s : in string
        ) is
        begin

            for i in s'range loop

                count       := count + 1;
                text(count) := s(i);

            end loop;

        end procedure add;

        -- Acrescenta o trecho s quando a condição cond é verdadeira.

        procedure add_if (
            cond : in boolean;
            s    : in string
        ) is
        begin

            if cond then
                add(s);
            end if;

        end procedure add_if;

    begin

        add_if(IS_64, "rv64");
        add_if(not IS_64, "rv32");
        add_if(IS_E, "e");
        add_if(not IS_E, "i");
        add_if(HAS_M, "m");
        add_if(HAS_ZICCLSM, "_zicclsm");
        add_if(HAS_ZICNTR, "_zicntr");
        add_if(HAS_ZICOND, "_zicond");
        add_if(HAS_ZICSR, "_zicsr");
        add_if(HAS_ZIFENCEI, "_zifencei");
        add_if(HAS_ZIHINTNTL, "_zihintntl");
        add_if(HAS_ZIHINTPAUSE, "_zihintpause");
        add_if(HAS_ZIHPM, "_zihpm");
        add_if(HAS_ZIMOP, "_zimop");
        add_if(HAS_ZMMUL and not HAS_M, "_zmmul");
        add_if(HAS_SSCOFPMF, "_sscofpmf");
        return text(1 to count);

    end function isa_string;

    function check_isa return boolean is

        -- Um, na largura de map_addr_st, base das potências de dois do mapa.
        constant ONE       : map_addr_st := to_unsigned(1, ADDR_BITS + 1);
        -- Fim do espaço de endereços físico em bytes, 2**ADDR_BITS.
        constant SPACE_END : map_addr_st := shift_left(ONE, ADDR_BITS);

    begin

        assert not (HAS_ZICNTR or HAS_ZIHPM) or HAS_ZICSR
            report "Zicntr e Zihpm exigem Zicsr"
            severity failure;
        assert not HAS_INTERRUPTS or HAS_ZICSR
            report "Interrupcoes exigem Zicsr"
            severity failure;
        assert not HAS_SSCOFPMF or (HAS_ZIHPM and HAS_INTERRUPTS)
            report "Sscofpmf exige Zihpm e interrupcoes"
            severity failure;
        assert not HAS_ACCESS_FAULTS or HAS_ZICSR
            report "Falhas de acesso exigem Zicsr"
            severity failure;
        assert ADDR_BITS >= 16 and ADDR_BITS <= 64
            report "ADDR_BITS fora de 16..64"
            severity failure;
        assert ADDR_BITS <= XLEN
            report "ADDR_BITS maior que XLEN"
            severity failure;
        assert BOOT_MEMORY_BITS < ADDR_BITS
            report "BOOT_MEMORY_BITS deve ser menor que ADDR_BITS"
            severity failure;
        assert BOOT_MEMORY_BASE = 0
            report "A BOOT_MEMORY deve comecar no endereco 0"
            severity failure;
        assert BOOT_MEMORY_END <= FLASH_BASE
            report "A memoria de instruções deve comecar depois da BOOT_MEMORY"
            severity failure;
        assert FLASH_BASE < FLASH_END
            report "A FLASH deve ter tamanho positivo"
            severity failure;
        assert FLASH_END <= RAM_BASE
            report "A memoria de instruções deve terminar antes da RAM"
            severity failure;
        assert RAM_BASE < RAM_END
            report "A RAM deve ter tamanho positivo"
            severity failure;
        assert RAM_END <= SPACE_END
            report "A RAM deve caber no espaço de endereços fisico"
            severity failure;
        assert not HAS_ICACHE or FLASH_ON_BUS
            report "Cache de instruções exige FLASH_ON_BUS"
            severity failure;
        assert not HAS_DCACHE or RAM_ON_BUS
            report "Cache de dados exige RAM_ON_BUS"
            severity failure;
        return true;

    end function check_isa;

end package body config_pkg;
