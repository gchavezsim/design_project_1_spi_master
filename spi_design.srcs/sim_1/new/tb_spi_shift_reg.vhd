----------------------------------------------------------------------------------
-- Company:        CSUN
-- Engineer:       Gerardo Chavez-Simon
--
-- Create Date:    12/14/2026
-- Module Name:    tb_spi_shift_reg - Behavioral
-- Project Name:   ECE 520/L Design Project Part 1 (SPI Master)
-- Tool Versions:  Vivado / ModelSim (VHDL-2008)
-- Description:    Self-checking testbench for spi_shift_reg using testing_pkg.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.testing_pkg.all;

entity tb_spi_shift_reg is
end tb_spi_shift_reg;

architecture Behavioral of tb_spi_shift_reg is

    component spi_shift_reg is
        Port (
            sys_clk   : in  STD_LOGIC;
            sys_rst_n : in  STD_LOGIC;
            fall_en   : in  STD_LOGIC;
            rise_en   : in  STD_LOGIC;
            load      : in  STD_LOGIC;
            tx_data   : in  STD_LOGIC_VECTOR (15 downto 0);
            miso      : in  STD_LOGIC;
            latch_rx  : in  STD_LOGIC;
            mosi      : out STD_LOGIC;
            rx_data   : out STD_LOGIC_VECTOR (15 downto 0)
        );
    end component;

    signal sys_clk_tb   : STD_LOGIC := '0';
    signal sys_rst_n_tb : STD_LOGIC := '0';
    signal fall_en_tb   : STD_LOGIC := '0';
    signal rise_en_tb   : STD_LOGIC := '0';
    signal load_tb      : STD_LOGIC := '0';
    signal tx_data_tb   : STD_LOGIC_VECTOR(15 downto 0) := (others => '0');
    signal miso_tb      : STD_LOGIC := '0';
    signal latch_rx_tb  : STD_LOGIC := '0';
    signal mosi_tb      : STD_LOGIC;
    signal rx_data_tb   : STD_LOGIC_VECTOR(15 downto 0);

    constant EXPECTED_TX : STD_LOGIC_VECTOR(15 downto 0) := x"A5C3"; -- 1010_0101_1100_0011
    constant EXPECTED_RX : STD_LOGIC_VECTOR(15 downto 0) := x"FF00"; -- eight '1's then eight '0's

begin

    DUT : spi_shift_reg
        port map (
            sys_clk   => sys_clk_tb,
            sys_rst_n => sys_rst_n_tb,
            fall_en   => fall_en_tb,
            rise_en   => rise_en_tb,
            load      => load_tb,
            tx_data   => tx_data_tb,
            miso      => miso_tb,
            latch_rx  => latch_rx_tb,
            mosi      => mosi_tb,
            rx_data   => rx_data_tb
        );

    -- 50 MHz system clock
    clk_gen(sys_clk_tb, 50.0e6);

    stim_proc : process
        -- Use clk_div = 2 -> (clk_div + 1) = 3 sys_clk cycles per half-period
        constant HALF_PERIOD_CYCLES : natural := 3;
    begin
        -- Initialize inputs
        sys_rst_n_tb <= '0';
        fall_en_tb   <= '0';
        rise_en_tb   <= '0';
        load_tb      <= '0';
        tx_data_tb   <= (others => '0');
        miso_tb      <= '0';
        latch_rx_tb  <= '0';

        simulation_start(pads("SPI SHIFT REG TB"), 20);

        -- 1. Assert reset for 5 clock cycles, then release
        for i in 1 to 5 loop
            wait until rising_edge(sys_clk_tb);
        end loop;

        sys_rst_n_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        wait for 1 ns;

        compare(
            pads("RST MOSI=0"),
            x"00000000",
            x"00000000",
            sl_to_slv32(mosi_tb)
        );

        compare(
            pads("RST RX_DATA=0"),
            x"00000000",
            x"00000000",
            slv16_to_slv32(rx_data_tb)
        );

        -- 2. Load tx_data = 0xA5C3 for one clock cycle before first fall_en
        wait until rising_edge(sys_clk_tb);
        load_tb    <= '1';
        tx_data_tb <= EXPECTED_TX;

        wait until rising_edge(sys_clk_tb);
        load_tb    <= '0';
        tx_data_tb <= (others => '0');

        -- Run 16 alternating fall_en / rise_en pairs
        for bit_idx in 15 downto 0 loop
            -- Wait to assert single-cycle fall_en
            for c in 1 to HALF_PERIOD_CYCLES loop
                wait until rising_edge(sys_clk_tb);
            end loop;
            fall_en_tb <= '1';

            -- Drive MISO for the upcoming rising edge (1 for first 8 bits, 0 for last 8)
            if bit_idx >= 8 then
                miso_tb <= '1';
            else
                miso_tb <= '0';
            end if;

            wait until rising_edge(sys_clk_tb);
            fall_en_tb <= '0';

            -- Wait to assert single-cycle rise_en
            for c in 1 to HALF_PERIOD_CYCLES loop
                wait until rising_edge(sys_clk_tb);
            end loop;
            rise_en_tb <= '1';

            wait until rising_edge(sys_clk_tb);
            rise_en_tb <= '0';
            wait for 1 ns;

            -- Verify mosi matches bit_idx of 0xA5C3 (MSB first)
            compare(
                pads("MOSI BIT " & integer'image(bit_idx)),
                sl_to_slv32(EXPECTED_TX(bit_idx)),
                sl_to_slv32(EXPECTED_TX(bit_idx)),
                sl_to_slv32(mosi_tb)
            );
        end loop;

        miso_tb <= '0';

        -- Pulse latch_rx after the 16th bit and verify rx_data = 0xFF00
        wait until rising_edge(sys_clk_tb);
        latch_rx_tb <= '1';

        wait until rising_edge(sys_clk_tb);
        latch_rx_tb <= '0';
        wait until rising_edge(sys_clk_tb);
        wait for 1 ns;

        compare(
            pads("RX_DATA=FF00"),
            slv16_to_slv32(EXPECTED_RX),
            slv16_to_slv32(EXPECTED_RX),
            slv16_to_slv32(rx_data_tb)
        );

        -- 3. Verify load priority over simultaneous fall_en
        wait until rising_edge(sys_clk_tb);
        load_tb    <= '1';
        fall_en_tb <= '1';
        tx_data_tb <= x"1234";

        wait until rising_edge(sys_clk_tb);
        load_tb    <= '0';
        fall_en_tb <= '0';
        tx_data_tb <= (others => '0');

        -- Next fall_en should shift out bit 15 of 0x1234 ('0')
        for c in 1 to HALF_PERIOD_CYCLES loop
            wait until rising_edge(sys_clk_tb);
        end loop;
        fall_en_tb <= '1';

        wait until rising_edge(sys_clk_tb);
        fall_en_tb <= '0';
        wait for 1 ns;

        compare(
            pads("LOAD PRIO B15=0"),
            x"00000000",
            x"00000000",
            sl_to_slv32(mosi_tb)
        );

        wait for 40 ns;
        simulation_done(0);
        wait;
    end process;

end Behavioral;