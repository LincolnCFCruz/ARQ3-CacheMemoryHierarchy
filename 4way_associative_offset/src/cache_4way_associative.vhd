library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity cache_4way_associative is
    generic (
        ADDR_WIDTH  : integer := 32;            -- Largura do endereço (32 bits)
        CACHE_SIZE  : integer := 256;           -- Número total de linhas (256)
        WORD_WIDTH  : integer := 32;            -- Largura da palavra (32 bits)
        REPLACEMENT_POLICY : string := "LRU"    -- "LRU" ou "RANDOM"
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
end cache_4way_associative;

architecture Behavioral of cache_4way_associative is
    -- Constantes derivadas dos parâmetros genéricos
    constant NUM_WAYS     : integer := 4;                                       -- 4 vias
    constant NUM_SETS     : integer := 64;                                      -- 256/4 = 64 conjuntos
    constant INDEX_BITS   : integer := 6;                                       -- 2^6 = 64 conjuntos
    constant OFFSET_BITS  : integer := 2;                                       -- 4 bytes por palavra (2^2 = 4)
    constant TAG_BITS     : integer := ADDR_WIDTH - INDEX_BITS - OFFSET_BITS;   -- 24 Bits de tag (32 - 6 - 2)
    
    -- Tipos para os arrays da cache
    type cache_data_type is array (0 to NUM_SETS-1, 0 to NUM_WAYS-1) of std_logic_vector(WORD_WIDTH-1 downto 0);
    type cache_tag_type is array (0 to NUM_SETS-1, 0 to NUM_WAYS-1) of std_logic_vector(TAG_BITS-1 downto 0);
    type cache_valid_type is array (0 to NUM_SETS-1, 0 to NUM_WAYS-1) of std_logic;
    
    -- Tipos para políticas de substituição
    type lru_counter_type is array (0 to NUM_SETS-1, 0 to NUM_WAYS-1) of integer range 0 to NUM_WAYS-1;
    
    -- Sinais para os arrays da cache
    signal cache_data  : cache_data_type;
    signal cache_tag   : cache_tag_type;
    signal cache_valid : cache_valid_type;
    
    -- Sinais para políticas de substituição
    signal lru_counters : lru_counter_type;
    signal random_counter : std_logic_vector(7 downto 0) := "11001100";

    signal output_lru : integer range 0 to NUM_SETS-1;
    signal output_random : integer range 0 to NUM_SETS-1;
    
    -- Sinais intermediários para divisão do endereço
    signal tag_addr    : std_logic_vector(TAG_BITS-1 downto 0);
    signal index_addr  : std_logic_vector(INDEX_BITS-1 downto 0);
    signal offset_addr : std_logic_vector(OFFSET_BITS-1 downto 0);
    
    -- Sinais para detecção de hit/miss
    signal hit_signal  : std_logic;
    signal miss_signal : std_logic;
    
    -- Sinais para controle interno
    signal set_index   : integer range 0 to NUM_SETS-1;
    signal set_offset  : integer range 0 to 4;
    signal hit_way     : integer range 0 to NUM_WAYS-1;
    signal hit_found   : std_logic;
begin
    -- Divisão do endereço em tag, índice e offset
    tag_addr    <= addr(ADDR_WIDTH-1 downto ADDR_WIDTH-TAG_BITS);
    index_addr  <= addr(INDEX_BITS+OFFSET_BITS-1 downto OFFSET_BITS);
    offset_addr <= addr(OFFSET_BITS-1 downto 0);
    
    -- Processo para gerar números pseudo-aleatórios (para política RANDOM)
    random_gen: process(clk)
    begin
        if rising_edge(clk) then
            random_counter <= random_counter(6 downto 0) & (random_counter(7) xor random_counter(5) xor random_counter(4) xor random_counter(3));
            output_random <= to_integer(unsigned(random_counter(1 downto 0)));
        end if;
    end process;
    
    -- Processo principal da cache
    process(clk, reset)
        variable replace_way : integer range 0 to NUM_WAYS-1;
        variable max_lru : integer range 0 to NUM_WAYS-1;
        variable way_hit : integer;
    begin
        if reset = '1' then
            -- Reinicialização: invalida todas as linhas
            for i in 0 to NUM_SETS-1 loop
                for j in 0 to NUM_WAYS-1 loop
                    cache_valid(i, j) <= '0';
                    lru_counters(i, j) <= j;  -- Inicializa contadores LRU
                end loop;
            end loop;

            hit_signal  <= '0';
            miss_signal <= '0';
            data_out    <= (others => '0');
            
        elsif rising_edge(clk) then
            -- Conversão do índice e offset para inteiro
            set_index <= to_integer(unsigned(index_addr));
            set_offset <= to_integer(unsigned(offset_addr));

            -- Inicialmente assumimos miss
            hit_signal  <= '0';
            miss_signal <= '0';
            hit_found <= '0';
            hit_way <= 0;
            
            -- Operação de leitura
            if rd_en = '1' then
                for way in 0 to NUM_WAYS-1 loop
                    -- Hit na leitura
                    if cache_valid(set_index, way) = '1' and cache_tag(set_index, way) = tag_addr then                
                        hit_signal <= '1';
                        miss_signal <= '0';

                        case set_offset is
                            when 0 =>
                                data_out <= x"000000" & cache_data(set_index, way)(7 downto 0);
                            when 1 =>
                                data_out <= x"000000" & cache_data(set_index, way)(15 downto 8);
                            when 2 =>
                                data_out <= x"000000" & cache_data(set_index, way)(23 downto 16);
                            when 3 =>
                                data_out <= x"000000" & cache_data(set_index, way)(31 downto 24);
                            when others =>
                                data_out <= (others => '0');
                        end case;

                        -- Atualiza política LRU (se aplicável)
                        if REPLACEMENT_POLICY = "LRU" then
                            for way_lru in 0 to NUM_WAYS-1 loop
                                if lru_counters(set_index, way_lru) < lru_counters(set_index, way) then
                                    lru_counters(set_index, way_lru) <= lru_counters(set_index, way_lru) + 1;
                                end if;
                            end loop;
                            lru_counters(set_index, way) <= 0;
                        end if;

                        exit;
                    else
                        -- Miss na leitura
                        hit_signal <= '0';
                        miss_signal <= '1';
                        data_out <= (others => '0');
                    end if;
                end loop;
            end if;
            
            -- Operação de escrita (write-through)
            if wr_en = '1' then
                -- Verificação de hit em todas as vias do conjunto
                for way in 0 to NUM_WAYS-1 loop
                    if cache_valid(set_index, way) = '1' and cache_tag(set_index, way) = tag_addr then
                        hit_found <= '1';
                        hit_way <= way;
                        exit;
                    end if;
                end loop;

                -- Caso haja hit na escrita
                if hit_found = '1' then

                    case set_offset is
                        when 0 =>
                            cache_data(set_index, hit_way)(7 downto 0) <= data_in(7 downto 0);
                            data_out <= x"000000" & data_in(7 downto 0);
                        when 1 =>
                            cache_data(set_index, hit_way)(15 downto 8) <= data_in(15 downto 8);
                            data_out <= x"000000" & data_in(15 downto 8);
                        when 2 =>
                            cache_data(set_index, hit_way)(23 downto 16) <= data_in(23 downto 16);
                            data_out <= x"000000" & data_in(23 downto 16);
                        when 3 =>
                            cache_data(set_index, hit_way)(31 downto 24) <= data_in(31 downto 24);
                            data_out <= x"000000" & data_in(31 downto 24);
                        when others =>
                            cache_data(set_index, hit_way) <= (others => '0');
                            data_out <= (others => '0');
                    end case;

                    -- Atualiza política LRU (se aplicável)
                    if REPLACEMENT_POLICY = "LRU" then
                        for way_lru in 0 to NUM_WAYS-1 loop
                            if lru_counters(set_index, way_lru) < lru_counters(set_index, hit_way) then
                                lru_counters(set_index, way_lru) <= lru_counters(set_index, way_lru) + 1;
                            end if;
                        end loop;
                        lru_counters(set_index, hit_way) <= 0;
                    end if;
                -- Caso todas as vias estejam ocupadas, procurar na LRU qual é a menos utilizada e substituir
                else
                    -- Miss na escrita - substitui uma via
                    replace_way := 0;
                    
                    -- Escolhe a via para substituição baseado na política
                    if REPLACEMENT_POLICY = "LRU" then
                        max_lru := 0;
                        for way in 0 to NUM_WAYS-1 loop
                            if lru_counters(set_index, way) >= max_lru then
                                max_lru := lru_counters(set_index, way);
                                replace_way := way;
                            end if;
                        end loop;
                    else -- RANDOM
                        replace_way := to_integer(unsigned(random_counter(1 downto 0)));
                    end if;

                    output_lru <= replace_way;
                    
                    -- Atualiza a cache
                    case set_offset is
                        when 0 =>
                            cache_data(set_index, replace_way)(7 downto 0) <= data_in(7 downto 0);
                            data_out <= x"000000" & data_in(7 downto 0);
                        when 1 =>
                            cache_data(set_index, replace_way)(15 downto 8) <= data_in(15 downto 8);
                            data_out <= x"000000" & data_in(15 downto 8);
                        when 2 =>
                            cache_data(set_index, replace_way)(23 downto 16) <= data_in(23 downto 16);
                            data_out <= x"000000" & data_in(23 downto 16);
                        when 3 =>
                            cache_data(set_index, replace_way)(31 downto 24) <= data_in(31 downto 24);
                            data_out <= x"000000" & data_in(31 downto 24);
                        when others =>
                            cache_data(set_index, replace_way) <= (others => '0');
                            data_out <= (others => '0');
                    end case;
                        
                    cache_tag(set_index, replace_way) <= tag_addr;
                    cache_valid(set_index, replace_way) <= '1';
                    
                    -- Atualiza política LRU (se aplicável)
                    if REPLACEMENT_POLICY = "LRU" then
                        for way in 0 to NUM_WAYS-1 loop
                            if way /= replace_way and lru_counters(set_index, way) < NUM_WAYS-1 then
                                lru_counters(set_index, way) <= lru_counters(set_index, way) + 1;
                            end if;
                        end loop;
                        lru_counters(set_index, replace_way) <= 0;
                    end if;
                end if;
            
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