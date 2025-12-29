library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity cache_direct_mapped is
    generic (
        ADDR_WIDTH  : integer := 32;    -- Largura do endereço (32 bits)
        CACHE_SIZE  : integer := 256;   -- Número de linhas na cache (256 bits)
        WORD_WIDTH  : integer := 32     -- Largura da palavra (32 bits)
    );
    port (
        clk      : in  std_logic;
        reset    : in  std_logic;

        addr     : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
        data_in  : in  std_logic_vector(WORD_WIDTH-1 downto 0);
        rd_en    : in  std_logic;
        wr_en    : in  std_logic;
        
        data_out : out std_logic_vector(WORD_WIDTH-1 downto 0);
        hit      : out std_logic;
        miss     : out std_logic
    );
end cache_direct_mapped;

architecture Behavioral of cache_direct_mapped is
    -- Constantes derivadas dos parâmetros genéricos
    constant INDEX_BITS   : integer := 8;    -- 2^8 = 256 linhas
    constant OFFSET_BITS  : integer := 2;    -- 4 bytes por palavra (2^2 = 4)
    constant TAG_BITS     : integer := ADDR_WIDTH - INDEX_BITS - OFFSET_BITS;
    
    -- Tipos para os arrays da cache
    type cache_data_type is array (0 to CACHE_SIZE-1) of std_logic_vector(WORD_WIDTH-1 downto 0);
    type cache_tag_type is array (0 to CACHE_SIZE-1) of std_logic_vector(TAG_BITS-1 downto 0);
    type cache_valid_type is array (0 to CACHE_SIZE-1) of std_logic;
    
    -- Sinais para os arrays da cache
    signal cache_data  : cache_data_type;
    signal cache_tag   : cache_tag_type;
    signal cache_valid : cache_valid_type := (others => '0');
    
    -- Sinais intermediários para divisão do endereço
    signal tag_addr    : std_logic_vector(TAG_BITS-1 downto 0);
    signal index_addr  : std_logic_vector(INDEX_BITS-1 downto 0);
    signal offset_addr : std_logic_vector(OFFSET_BITS-1 downto 0);
    
    -- Sinais para detecção de hit/miss
    signal hit_signal  : std_logic;
    signal miss_signal : std_logic;
    
begin
    -- Divisão do endereço em tag, índice e offset
    tag_addr    <= addr(ADDR_WIDTH-1 downto ADDR_WIDTH-TAG_BITS);
    index_addr  <= addr(INDEX_BITS+OFFSET_BITS-1 downto OFFSET_BITS);
    offset_addr <= addr(OFFSET_BITS-1 downto 0);
    
    -- Processo principal da cache
    process(clk, reset)
        variable index : integer range 0 to CACHE_SIZE-1;
        variable offset: integer range 0 to 4;
    begin
        if reset = '1' then
            -- Reinicialização: invalida todas as linhas
            for i in 0 to CACHE_SIZE-1 loop
                cache_valid(i) <= '0';
            end loop;
            hit_signal  <= '0';
            miss_signal <= '0';
            data_out    <= (others => '0');
            
        elsif rising_edge(clk) then
            -- Conversão do índice e offset para inteiro
            index := to_integer(unsigned(index_addr));
            offset := to_integer(unsigned(offset_addr));
            
            -- Inicialmente assumimos miss
            hit_signal  <= '0';
            miss_signal <= '0';
            
            -- Operação de leitura
            if rd_en = '1' then
                if cache_valid(index) = '1' and cache_tag(index) = tag_addr then
                    -- Hit na leitura
                    hit_signal <= '1';
                    miss_signal <= '0';
                    
                    case offset is
                        when 0 =>
                            data_out <= x"000000" & cache_data(index)(7 downto 0);
                        when 1 =>
                            data_out <= x"000000" & cache_data(index)(15 downto 8);
                        when 2 =>
                            data_out <= x"000000" & cache_data(index)(23 downto 16);
                        when 3 =>
                            data_out <= x"000000" & cache_data(index)(31 downto 24);
                        when others =>
                            data_out <= (others => '0');
                    end case;
                else
                    -- Miss na leitura
                    hit_signal <= '0';
                    miss_signal <= '1';
                    data_out <= (others => '0');
                end if;
            end if;
            
            -- Operação de escrita (write-through)
            if wr_en = '1' then
                -- Atualiza a cache

                cache_tag(index) <= tag_addr;
                cache_valid(index) <= '1';

                case offset is
                    when 0 =>
                        cache_data(index)(7 downto 0) <= data_in(7 downto 0);
                        data_out <= x"000000" & data_in(7 downto 0);
                    when 1 =>
                        cache_data(index)(15 downto 8) <= data_in(15 downto 8);
                        data_out <= x"000000" & data_in(15 downto 8);
                    when 2 =>
                        cache_data(index)(23 downto 16) <= data_in(23 downto 16);
                        data_out <= x"000000" & data_in(23 downto 16);
                    when 3 =>
                        cache_data(index)(31 downto 24) <= data_in(31 downto 24);
                        data_out <= x"000000" & data_in(31 downto 24);
                    when others =>
                        cache_data(index) <= (others => '0');
                end case;

                -- Consideramos como hit na escrita
                hit_signal <= '1';
                miss_signal <= '0';
            end if;
        end if;
    end process;
    
    -- Atribuição das saídas
    hit <= hit_signal;
    miss <= miss_signal;
    
end Behavioral;