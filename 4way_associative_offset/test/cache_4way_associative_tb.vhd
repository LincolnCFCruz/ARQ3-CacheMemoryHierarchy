library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;

entity cache_4way_associative_tb is
end cache_4way_associative_tb;

architecture Behavioral of cache_4way_associative_tb is
    component cache_4way_associative
        generic (
            ADDR_WIDTH  : integer := 32;
            CACHE_SIZE  : integer := 256;
            WORD_WIDTH  : integer := 32;
            REPLACEMENT_POLICY : string := "LRU"
        );
        port (
            clk      : in  std_logic;
            reset    : in  std_logic;
            addr     : in  std_logic_vector(31 downto 0);
            data_in  : in  std_logic_vector(31 downto 0);
            rd_en    : in  std_logic;
            wr_en    : in  std_logic;
            data_out : out std_logic_vector(31 downto 0);
            hit      : out std_logic;
            miss     : out std_logic
        );
    end component;

    -- Sinais de entrada
    signal clk     : std_logic := '0';
    signal reset   : std_logic := '0';
    signal addr    : std_logic_vector(31 downto 0) := (others => '0');
    signal data_in : std_logic_vector(31 downto 0) := (others => '0');
    signal rd_en   : std_logic := '0';
    signal wr_en   : std_logic := '0';
    
    -- Sinais de saída
    signal data_out : std_logic_vector(31 downto 0);
    signal hit      : std_logic;
    signal miss     : std_logic;
    
    -- Constante do período do clock
    constant CLK_PERIOD : time := 10 ns;
    
begin
    -- Instância da Unit Under Test (UUT) com política LRU
    uut: cache_4way_associative
        generic map (
            ADDR_WIDTH => 32,
            CACHE_SIZE => 256,
            WORD_WIDTH => 32,
            REPLACEMENT_POLICY => "LRU"
        )
        port map (
            clk      => clk,
            reset    => reset,
            addr     => addr,
            data_in  => data_in,
            rd_en    => rd_en,
            wr_en    => wr_en,
            data_out => data_out,
            hit      => hit,
            miss     => miss
        );

    -- Processo para gerar o clock
    clk_process: process
    begin
        clk <= '0';
        wait for CLK_PERIOD/2;
        clk <= '1';
        wait for CLK_PERIOD/2;
    end process;

    -- Processo de estímulo
    stim_proc: process
        procedure write_cache(
            addr_val : in std_logic_vector(31 downto 0);
            data_val : in std_logic_vector(31 downto 0)) is
        begin
            wait until falling_edge(clk);
            addr <= addr_val;
            data_in <= data_val;
            wr_en <= '1';
            rd_en <= '0';
            wait until rising_edge(clk);
            wait for 1 ns;
            wr_en <= '0';
        end procedure;
        
        procedure read_cache(
            addr_val : in std_logic_vector(31 downto 0);
            expected_hit : in std_logic) is
        begin
            wait until falling_edge(clk);
            addr <= addr_val;
            wr_en <= '0';
            rd_en <= '1';
            wait until rising_edge(clk);
            wait for 1 ns;
            
            if expected_hit = '1' then
                assert hit = '1' report "Erro: Esperava HIT mas obteve MISS";
            else
                assert miss = '1' report "Erro: Esperava MISS mas obteve HIT";
            end if;
            
            rd_en <= '0';
        end procedure;
        
        variable my_line : line;
    begin
        -- Inicialização com reset
        write(my_line, string'("Aplicando reset..."));
        writeline(output, my_line);
        reset <= '1';
        wait for CLK_PERIOD * 2;
        reset <= '0';
        wait for CLK_PERIOD;
        
        write(my_line, string'("Iniciando teste de escrita e leitura com uma substituicao..."));
        writeline(output, my_line);
        
        write_cache(x"00000000", x"AAAAAAAA"); -- Index 0, Linha 0
        write_cache(x"00000400", x"BBBBBBBB"); -- Index 0, Linha 3
        write_cache(x"00000800", x"CCCCCCCC"); -- Index 0, Linha 2
        write_cache(x"00000C00", x"DDDDDDDD"); -- Index 0, Linha 1

        read_cache(x"00000000", '1'); -- HIT
        read_cache(x"00000400", '1'); -- HIT
        read_cache(x"00000800", '1'); -- HIT
        read_cache(x"00000C00", '1'); -- HIT
        read_cache(x"00001000", '0'); -- MISS

        write_cache(x"00001000", x"12121212"); -- Linha 0

        write(my_line, string'("Iniciando teste de escrita e leitura com substituicao total..."));
        writeline(output, my_line);

        write_cache(x"00000104", x"11111111"); -- Index 1, Linha 0
        write_cache(x"00000204", x"22222222"); -- Index 1, Linha 3
        write_cache(x"00000304", x"33333333"); -- Index 1, Linha 2
        write_cache(x"00000404", x"44444444"); -- Index 1, Linha 1

        read_cache(x"00000104", '1'); -- HIT
        read_cache(x"00000204", '1'); -- HIT
        read_cache(x"00000304", '1'); -- HIT
        read_cache(x"00000404", '1'); -- HIT

        write_cache(x"00000804", x"55555555"); -- Index 1, Linha 0
        write_cache(x"00001004", x"66666666"); -- Index 1, Linha 3
        write_cache(x"00002004", x"77777777"); -- Index 1, Linha 2
        write_cache(x"00004004", x"88888888"); -- Index 1, Linha 1

        read_cache(x"00000104", '0'); -- MISS
        read_cache(x"00000204", '0'); -- MISS
        read_cache(x"00000304", '0'); -- MISS
        read_cache(x"00000404", '0'); -- MISS
        
        read_cache(x"00000804", '1'); -- HIT
        read_cache(x"00001004", '1'); -- HIT
        read_cache(x"00002004", '1'); -- HIT
        read_cache(x"00004004", '1'); -- HIT

        write(my_line, string'("Iniciando teste de escrita e leitura de indexes iguais, mas tags diferentes...."));
        writeline(output, my_line);

        write_cache(x"00004004", x"12121212");
        read_cache(x"00400004", '0'); -- MISS
        read_cache(x"00004004", '1'); -- HIT

        write(my_line, string'("Iniciando teste de escrita e leitura em diferentes offsets de mesmo index e tag..."));
        writeline(output, my_line);

        write_cache(x"00000408", x"55555555"); -- Index 1, Offset 0
        write_cache(x"00000409", x"66666666"); -- Index 1, Offset 1
        write_cache(x"0000040A", x"77777777"); -- Index 1, Offset 2
        write_cache(x"0000040B", x"88888888"); -- Index 1, Offset 3

        read_cache(x"00000408", '1'); -- HIT
        read_cache(x"00000409", '1'); -- HIT
        read_cache(x"0000040A", '1'); -- HIT
        read_cache(x"0000040B", '1'); -- HIT

        write(my_line, string'("Iniciando teste de leitura de indexes e tags inexistentes..."));
        writeline(output, my_line);

        read_cache(x"00000410", '0'); -- MISS
        read_cache(x"04000004", '0'); -- MISS
        
        -- Finalização
        write(my_line, string'("Teste concluido."));
        writeline(output, my_line);
        wait for CLK_PERIOD * 2;
    end process;
end Behavioral;