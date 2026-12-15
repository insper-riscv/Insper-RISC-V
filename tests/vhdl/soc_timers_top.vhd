-- =============================================================================
-- Topo de teste do SoC com de zero a três temporizadores
--
-- O SoC com a tabela padrão de oito janelas, o PLIC no índice 7 e `timers` temporizadores nas janelas de índice
-- 0, 1 e 2 (0x80000000, 0x90000000 e 0xA0000000), cada um na sua fonte do PLIC (5, 7 e 8). O testbench faz o
-- papel da BOOT_MEMORY e observa a memória de dados interna do núcleo. Os generics de tabela do SoC não se passam pelo
-- simulador, então este topo os monta a partir do número de temporizadores.
-- =============================================================================

library ieee;
use ieee.std_logic_1164.all;
use work.config_pkg.all;

entity soc_timers_top is
    generic (
        -- Quantidade de temporizadores instanciados no SoC (de 0 a 3).
        timers : natural range 0 to 3 := 0
    );
    port (
        -- Relógio das memórias de instrução (estágio IF).
        i_clk_fetch  : in    std_logic;
        -- Relógio do núcleo e das memórias de dados.
        i_clk_core   : in    std_logic;
        -- Reset, ativo em '1'.
        i_rst        : in    std_logic;
        -- Endereço de palavra da busca de instrução.
        o_if_addr    : out   std_logic_vector(ADDR_BITS - 3 downto 0);
        -- Habilitação de leitura da busca de instrução.
        o_if_rden    : out   std_logic;
        -- Palavra de instrução devolvida pelo testbench.
        i_boot_data  : in    word_st;
        -- Habilitação geral da memória de dados interna do núcleo.
        o_dmem_en    : out   std_logic;
        -- Habilitação de escrita da memória de dados interna do núcleo.
        o_dmem_wren  : out   std_logic;
        -- Endereço de byte do acesso à memória de dados interna.
        o_dmem_addr  : out   addr_st;
        -- Dado de escrita na memória de dados interna.
        o_dmem_wdata : out   word_st
    );
end entity soc_timers_top;

architecture rtl of soc_timers_top is

    -- Índice na tabela padrão de cada um dos três temporizadores possíveis.
    constant ALL_INDICES : integer_vector(0 to 2) := (0, 1, 2);
    -- Fonte do PLIC de cada um dos três temporizadores possíveis: a primeira linha livre e as duas seguintes.
    constant ALL_LINES   : integer_vector(0 to 2) := (5, 7, 8);

begin

    inst_soc : entity work.soc
        generic map (
            boot_memory_size_bytes => 4096,
            instr_end_kib            => 1024,
            data_base_kib          => 1024,
            data_end_kib            => 2048,
            plic_n_sources         => 8,
            timer_indices          => ALL_INDICES(0 to timers - 1),
            timer_irq_ids          => ALL_LINES(0 to timers - 1)
        )
        port map (
            i_clk_core   => i_clk_core,
            i_clk_fetch  => i_clk_fetch,
            i_rst        => i_rst,
            o_if_addr    => o_if_addr,
            o_if_rden    => o_if_rden,
            i_boot_data  => i_boot_data,
            o_dmem_en    => o_dmem_en,
            o_dmem_wren  => o_dmem_wren,
            o_dmem_addr  => o_dmem_addr,
            o_dmem_wdata => o_dmem_wdata
        );

end architecture rtl;
