----------------------------------------------------------------------------------
-- Company:        CSUN
-- Engineer:       Gerardo Chavez-Simon
--
-- Create Date:    12/14/2026
-- Module Name:    spi_fsm - Behavioral
-- Project Name:   ECE 520/L Design Project Part 1 (SPI Master)
-- Tool Versions:  Vivado / ModelSim (VHDL-2008)
-- Description:    FSM controller for 16-bit SPI Mode 3 transfers.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity spi_fsm is
    Port (
        sys_clk     : in  STD_LOGIC;
        sys_rst_n   : in  STD_LOGIC;
        spi_en      : in  STD_LOGIC;
        start       : in  STD_LOGIC;
        fall_en     : in  STD_LOGIC;
        rise_en     : in  STD_LOGIC;
        sclk        : out STD_LOGIC;
        clk_div_en  : out STD_LOGIC;
        load        : out STD_LOGIC;
        latch_rx    : out STD_LOGIC;
        assert_cs   : out STD_LOGIC;
        deassert_cs : out STD_LOGIC;
        busy        : out STD_LOGIC;
        done        : out STD_LOGIC
    );
end spi_fsm;

architecture Behavioral of spi_fsm is

    type state_type is (STATE_IDLE, STATE_TRANSFER, STATE_DONE);
    signal state_reg   : state_type := STATE_IDLE;
    signal bit_cnt_reg : unsigned(4 downto 0) := (others => '0');

    signal sclk_reg        : std_logic := '1';
    signal clk_div_en_reg  : std_logic := '0';
    signal load_reg        : std_logic := '0';
    signal latch_rx_reg    : std_logic := '0';
    signal assert_cs_reg   : std_logic := '0';
    signal deassert_cs_reg : std_logic := '0';
    signal busy_reg        : std_logic := '0';
    signal done_reg        : std_logic := '0';

begin

    sclk        <= sclk_reg;
    clk_div_en  <= clk_div_en_reg;
    load        <= load_reg;
    latch_rx    <= latch_rx_reg;
    assert_cs   <= assert_cs_reg;
    deassert_cs <= deassert_cs_reg;
    busy        <= busy_reg;
    done        <= done_reg;

    process (sys_clk)
        variable next_bit_cnt : unsigned(4 downto 0);
    begin
        if rising_edge(sys_clk) then
            if sys_rst_n = '0' then
                state_reg       <= STATE_IDLE;
                bit_cnt_reg     <= (others => '0');
                sclk_reg        <= '1';
                clk_div_en_reg  <= '0';
                load_reg        <= '0';
                latch_rx_reg    <= '0';
                assert_cs_reg   <= '0';
                deassert_cs_reg <= '0';
                busy_reg        <= '0';
                done_reg        <= '0';
            else
                -- Single-cycle pulses default to '0' every clock cycle
                load_reg        <= '0';
                latch_rx_reg    <= '0';
                assert_cs_reg   <= '0';
                deassert_cs_reg <= '0';
                done_reg        <= '0';

                case state_reg is
                    when STATE_IDLE =>
                        sclk_reg       <= '1';
                        busy_reg       <= '0';
                        clk_div_en_reg <= '0';
                        bit_cnt_reg    <= (others => '0');

                        if (start = '1') and (spi_en = '1') then
                            state_reg      <= STATE_TRANSFER;
                            busy_reg       <= '1';
                            clk_div_en_reg <= '1';
                            load_reg       <= '1';
                            assert_cs_reg  <= '1';
                            bit_cnt_reg    <= (others => '0');
                        end if;

                    when STATE_TRANSFER =>
                        busy_reg       <= '1';
                        clk_div_en_reg <= '1';

                        if fall_en = '1' then
                            sclk_reg <= '0';
                        end if;

                        if rise_en = '1' then
                            sclk_reg     <= '1';
                            next_bit_cnt := bit_cnt_reg + 1;
                            bit_cnt_reg  <= next_bit_cnt;

                            if next_bit_cnt = to_unsigned(16, 5) then
                                latch_rx_reg   <= '1';
                                deassert_cs_reg <= '1';
                                done_reg       <= '1';
                                clk_div_en_reg <= '0';
                                state_reg      <= STATE_DONE;
                            end if;
                        end if;

                    when STATE_DONE =>
                        sclk_reg       <= '1';
                        busy_reg       <= '0';
                        clk_div_en_reg <= '0';
                        state_reg      <= STATE_IDLE;

                end case;
            end if;
        end if;
    end process;

end Behavioral;