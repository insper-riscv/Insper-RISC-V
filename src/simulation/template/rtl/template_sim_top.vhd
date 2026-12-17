-- ============================================================================
-- Topo de simulação da plataforma modelo
-- ============================================================================
-- Liga o núcleo (perfil rv32i) à BOOT_MEMORY, à memória de instruções e à de dados de simulação, todas
-- dentro do chip, e, quando soc_uart é verdadeiro, a uma UART sobre JTAG na
-- janela de periféricos do núcleo. O mapa vem dos genéricos, cujo valor padrão
-- é o do pacote template_map_pkg, gerado do platform.yaml.
--
-- O topo só conecta: o gerador de clock, o núcleo, as memórias e a UART são
-- entidades dos outros repositórios e do próprio diretório da plataforma.
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.utils_pkg.all;
use work.template_map_pkg.all;
use work.config_pkg.addr_st;
use work.config_pkg.word_st;
use work.interconnect_pkg.all;

entity template_sim_top is
    generic (
        -- Imagem da BOOT_MEMORY, uma palavra de 32 bits por linha em hexadecimal
        boot_memory_file       : string   := "default.hex";
        -- Imagem da memória de instruções, a partir do seu início
        instr_file             : string   := "default.hex";
        -- Imagem inicial da memória de dados; vazio deixa tudo em zero
        data_file              : string   := "";
        -- Tamanho da BOOT_MEMORY em bytes, uma potência de dois
        boot_memory_size_bytes : positive := BOOT_MEMORY_SIZE_BYTES;
        -- Tamanho do armazenamento da memória de instruções em bytes, uma potência de dois
        instr_size_bytes         : positive := INSTR_STORAGE_BYTES;
        -- Tamanho da memória de dados em bytes, uma potência de dois
        data_size_bytes         : positive := DATA_STORAGE_BYTES;
        -- Instancia a UART sobre JTAG na janela de periféricos
        soc_uart               : boolean  := false
    );
    port (
        -- Clock base; o gerador o divide por três para os estágios do núcleo
        i_clk      : in    std_logic;
        -- Reset, ativo em '1'
        i_rst      : in    std_logic                    := '0';
        -- Interrupção não mascarável do núcleo (Smrnmi), de nível e síncrona ao clock dele; o testbench a conduz.
        i_nmi      : in    std_logic := '0';
        -- Clock da cadeia JTAG da UART
        i_uart_tck : in    std_logic                    := '0';
        -- Dado serial do hospedeiro para a UART
        i_uart_tdi : in    std_logic                    := '0';
        -- Dado serial da UART para o hospedeiro
        o_uart_tdo : out   std_logic;
        -- Registrador de instrução do Virtual JTAG da UART
        i_uart_ir  : in    std_logic_vector(1 downto 0) := "00";
        -- Estado Capture-DR da cadeia virtual da UART
        i_uart_cdr : in    std_logic                    := '0';
        -- Estado Shift-DR da cadeia virtual da UART
        i_uart_sdr : in    std_logic                    := '0';
        -- Estado Update-DR da cadeia virtual da UART
        i_uart_udr : in    std_logic                    := '0';
        -- Estado Update-IR da cadeia virtual da UART
        i_uart_uir : in    std_logic                    := '0'
    );
end entity template_sim_top;

architecture behaviour of template_sim_top is

    -- Clock do estágio de busca, primeira fase do gerador
    signal pll_clk_if      : std_logic;
    -- Clock dos estágios ID, EX e MEM, segunda fase do gerador
    signal pll_clk_idexmem : std_logic;
    -- Clock do estágio de escrita (WB), terceira fase do gerador
    signal pll_clk_wb      : std_logic;

    -- Endereço de byte da busca de instrução
    signal if_addr          : addr_st;
    -- Habilitação de leitura da busca de instrução
    signal if_rden          : std_logic;
    -- Palavra lida da BOOT_MEMORY
    signal boot_memory_data : word_st;
    -- Palavra de instrução lida da memória de instruções
    signal rom_data         : word_st;
    -- Endereço de byte da segunda porta da memória de instruções (estágio MEM)
    signal rom_addr2        : addr_st;
    -- Habilitação de leitura da segunda porta da memória de instruções
    signal rom_rden2        : std_logic;
    -- Palavra de dado lida da segunda porta da memória de instruções
    signal rom_data2        : word_st;

    -- Endereço de byte do acesso à memória de dados
    signal ram_addr     : addr_st;
    -- Dado de escrita na memória de dados
    signal ram_wdata    : word_st;
    -- Dado lido da memória de dados
    signal ram_rdata    : word_st;
    -- Habilitação geral da memória de dados
    signal ram_en       : std_logic;
    -- Habilitação de escrita da memória de dados do núcleo
    signal ram_wren     : std_logic;
    -- Habilitação de leitura da memória de dados do núcleo
    signal ram_rden     : std_logic;
    -- Habilitação de bytes da escrita na memória de dados
    signal ram_byteena  : std_logic_vector(3 downto 0);
    -- Leitura da memória de dados habilitada pelo núcleo e pelo habilita geral
    signal ram_re_gated : std_logic;
    -- Escrita na memória de dados habilitada pelo núcleo e pelo habilita geral
    signal ram_we_gated : std_logic;

    -- Endereço de byte do barramento externo do núcleo
    signal ext_addr    : addr_st;
    -- Dado de escrita do barramento externo
    signal ext_wdata   : word_st;
    -- Habilitação de bytes da escrita no barramento externo
    signal ext_byteena : std_logic_vector(3 downto 0);
    -- Habilitação de leitura do barramento externo
    signal ext_rden    : std_logic;
    -- Habilitação de escrita do barramento externo
    signal ext_wren    : std_logic;
    -- Dado entregue ao núcleo pelo barramento externo
    signal ext_rdata   : word_st := (others => '0');
    -- O acesso externo do núcleo não cai na janela da UART (nenhum escravo o atende): falha de acesso.
    signal ext_error   : std_logic;

    -- O acesso do núcleo cai na janela da UART
    signal uart_selected : std_logic;
    -- Dado lido da UART
    signal uart_rdata    : word_st;
    -- Dado lido da UART, guardado para o ciclo seguinte ao acesso
    signal uart_rdata_q  : word_st := (others => '0');

begin

    ext_error <= (ext_rden or ext_wren) and not uart_selected;

    ram_re_gated <= ram_rden and ram_en;
    ram_we_gated <= ram_wren and ram_en;

    inst_clock : entity work.clk_gen_3way
        port map (
            i_clk  => i_clk,
            i_rst  => i_rst,
            o_clk0 => pll_clk_if,
            o_clk1 => pll_clk_idexmem,
            o_clk2 => pll_clk_wb
        );

    inst_core : entity work.core
        port map (
            i_nmi => i_nmi,
            o_trap             => open,
            o_retire           => open,
            o_trap_cause       => open,
            o_trap_pc          => open,
            i_clk              => pll_clk_idexmem,
            i_rst              => i_rst,
            o_if_addr          => if_addr,
            o_if_rden          => if_rden,
            i_boot_memory_data => boot_memory_data,
            i_imem_data        => rom_data,
            o_imem_addr2       => rom_addr2,
            o_imem_rden2       => rom_rden2,
            i_imem_data2       => rom_data2,
            o_dmem_addr        => ram_addr,
            o_dmem_wdata       => ram_wdata,
            i_dmem_rdata       => ram_rdata,
            o_dmem_en          => ram_en,
            o_dmem_wren        => ram_wren,
            o_dmem_rden        => ram_rden,
            o_dmem_byteena     => ram_byteena,
            o_ext_addr         => ext_addr,
            o_ext_wdata        => ext_wdata,
            o_ext_byteena      => ext_byteena,
            o_ext_rden         => ext_rden,
            o_ext_wren         => ext_wren,
            i_ext_rdata        => ext_rdata,
            i_ext_error        => ext_error
        );

    inst_boot_memory : entity work.rom_simulation
        generic map (
            instr_file => boot_memory_file, size_bytes => boot_memory_size_bytes
        )
        port map (
            i_addr => if_addr(31 downto 2),
            i_clk  => pll_clk_if,
            i_re   => if_rden,
            o_data => boot_memory_data
        );

    -- A memória de instruções tem duas portas: instruções e dados de somente leitura
    inst_rom : entity work.rom_simulation
        generic map (
            instr_file => instr_file, size_bytes => instr_size_bytes
        )
        port map (
            i_addr  => if_addr(31 downto 2),
            i_clk   => pll_clk_if,
            i_re    => if_rden,
            o_data  => rom_data,
            i_addr2 => rom_addr2(31 downto 2),
            i_clk2  => pll_clk_idexmem,
            i_re2   => rom_rden2,
            o_data2 => rom_data2
        );

    inst_ram : entity work.ram_simulation
        generic map (
            size_bytes => data_size_bytes, data_file => data_file
        )
        port map (
            i_addr     => ram_addr(31 downto 2),
            i_mask     => ram_byteena,
            i_clk      => pll_clk_idexmem,
            i_data_in  => ram_wdata,
            i_re_ram   => ram_re_gated,
            i_we_ram   => ram_we_gated,
            i_en_ram   => ram_en,
            o_data_out => ram_rdata
        );

    -- Sem UART, o barramento externo não tem dispositivo e o topo não o usa

    gen_no_uart : if not soc_uart generate
    begin
        uart_selected <= '0';
        uart_rdata    <= (others => '0');
        o_uart_tdo    <= '0';
    end generate gen_no_uart;

    -- Com UART, ela responde na janela de periféricos cuja base é UART_BASE

    gen_uart : if soc_uart generate
    begin
        uart_selected <= '1' when window_hit(ext_addr, UART_BASE, PERIPH_MASKS(UART_INDEX)) else '0';

        inst_uart : entity work.jtag_uart
            port map (
                i_clk       => pll_clk_idexmem,
                i_rst       => i_rst,
                i_addr      => ext_addr(9 downto 2),
                i_wdata     => ext_wdata,
                i_we        => ext_wren and uart_selected,
                i_re        => ext_rden and uart_selected,
                o_rdata     => uart_rdata,
                i_tck       => i_uart_tck,
                i_tdi       => i_uart_tdi,
                o_tdo       => o_uart_tdo,
                i_ir_in     => i_uart_ir,
                i_state_cdr => i_uart_cdr,
                i_state_sdr => i_uart_sdr,
                i_state_udr => i_uart_udr,
                i_state_uir => i_uart_uir
            );

    end generate gen_uart;

    -- O núcleo lê o dado do barramento externo no ciclo seguinte ao pedido
    proc_uart_read : process (pll_clk_idexmem, i_rst) is
    begin

        if i_rst = '1' then
            uart_rdata_q <= (others => '0');
        elsif rising_edge(pll_clk_idexmem) then
            if ext_rden = '1' and uart_selected = '1' then
                uart_rdata_q <= uart_rdata;
            end if;
        end if;

    end process proc_uart_read;

    ext_rdata <= uart_rdata_q;

end architecture behaviour;
