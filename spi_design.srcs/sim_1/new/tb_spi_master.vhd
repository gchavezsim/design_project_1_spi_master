----------------------------------------------------------------------------------
-- Company:        CSUN
-- Engineer:       Gerardo Chavez-Simon
--
-- Create Date:    12/14/2026
-- Module Name:    tb_spi_master - Behavioral
-- Project Name:   ECE 520/L Design Project Part 1 (SPI Master)
-- Tool Versions:  Vivado / ModelSim (VHDL-2008)
-- Description:    Self-checking integration testbench for spi_master using
--                 testing_pkg.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.testing_pkg.all;

entity tb_spi_master is
end tb_spi_master;

architecture Behavioral of tb_spi_master is

    signal sys_clk_tb   : STD_LOGIC := '0';
    signal sys_rst_n_tb : STD_LOGIC := '0';
    signal spi_en_tb    : STD_LOGIC := '0';
    signal clk_div_tb   : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal start_tb     : STD_LOGIC := '0';
    signal tx_data_tb   : STD_LOGIC_VECTOR(15 downto 0) := (others => '0');
    signal miso_tb      : STD_LOGIC := '0';
    signal cs_n_tb      : STD_LOGIC;
    signal sclk_tb      : STD_LOGIC;
    signal mosi_tb      : STD_LOGIC;
    signal rx_data_tb   : STD_LOGIC_VECTOR(15 downto 0);
    signal busy_tb      : STD_LOGIC;
    signal done_tb      : STD_LOGIC;

    constant TX_FRAME_1 : STD_LOGIC_VECTOR(15 downto 0) := x"A5C3"; -- 1010_1100_0101_0011
    constant RX_FRAME_2 : STD_LOGIC_VECTOR(15 downto 0) := x"1940"; -- 0001_1001_0100_0000

begin

    DUT : entity work.spi_master
        port map (
            sys_clk   => sys_clk_tb,
            sys_rst_n => sys_rst_n_tb,
            spi_en    => spi_en_tb,
            clk_div   => clk_div_tb,
            start     => start_tb,
            tx_data   => tx_data_tb,
            miso      => miso_tb,
            cs_n      => cs_n_tb,
            sclk      => sclk_tb,
            mosi      => mosi_tb,
            rx_data   => rx_data_tb,
            busy      => busy_tb,
            done      => done_tb
        );

    -- 50 MHz system clock
    clk_gen(sys_clk_tb, 50.0e6);

    stim_proc : process
        variable prev_sclk    : std_logic := '1';
        variable fall_edges   : natural   := 0;
        variable rise_edges   : natural   := 0;
        variable cs_before_f1 : std_logic := '1';
        variable cs_after_r16 : std_logic := '0';
        variable checked_cs_f1: boolean   := false;
        variable checked_cs_r : boolean   := false;
    begin
        sys_rst_n_tb <= '0';
        spi_en_tb    <= '0';
        clk_div_tb   <= std_logic_vector(to_unsigned(2, 8));
        start_tb     <= '0';
        tx_data_tb   <= (others => '0');
        miso_tb      <= '0';

        simulation_start(pads("SPI MASTER TB"), 31);

        -- 1. Assert reset for 5 clock cycles, then release
        for i in 1 to 5 loop
            wait until rising_edge(sys_clk_tb);
        end loop;

        sys_rst_n_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        wait for 1 ns;

        compare(pads("RST CS_N=1"), x"00000001", x"00000001", sl_to_slv32(cs_n_tb));
        compare(pads("RST SCLK=1"), x"00000001", x"00000001", sl_to_slv32(sclk_tb));
        compare(pads("RST BUSY=0"), x"00000000", x"00000000", sl_to_slv32(busy_tb));
        compare(pads("RST MOSI=0"), x"00000000", x"00000000", sl_to_slv32(mosi_tb));

        -- 2. clk_div = 2, spi_en = 1, tx_data = 0xA5C3, single-cycle start
        clk_div_tb <= std_logic_vector(to_unsigned(2, 8));
        spi_en_tb  <= '1';
        tx_data_tb <= TX_FRAME_1;

        wait until rising_edge(sys_clk_tb);
        start_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        start_tb <= '0';
        -- Hold tx_data_tb until after spi_shift_reg captures load on the next rising edge
        wait until rising_edge(sys_clk_tb);
        tx_data_tb <= (others => '0');

        prev_sclk     := sclk_tb;
        fall_edges    := 0;
        rise_edges    := 0;
        checked_cs_f1 := false;
        checked_cs_r  := false;

        while done_tb /= '1' loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;

            -- Detect SCLK falling edge (1 -> 0)
            if (prev_sclk = '1') and (sclk_tb = '0') then
                fall_edges := fall_edges + 1;
                if fall_edges = 1 and not checked_cs_f1 then
                    cs_before_f1  := cs_n_tb;
                    checked_cs_f1 := true;
                end if;
            end if;

            -- Detect SCLK rising edge (0 -> 1)
            if (prev_sclk = '0') and (sclk_tb = '1') then
                rise_edges := rise_edges + 1;
                if rise_edges <= 16 then
                    compare(
                        pads("T1 MOSI B" & integer'image(16 - rise_edges)),
                        sl_to_slv32(TX_FRAME_1(16 - rise_edges)),
                        sl_to_slv32(TX_FRAME_1(16 - rise_edges)),
                        sl_to_slv32(mosi_tb)
                    );
                end if;
            end if;

            prev_sclk := sclk_tb;
        end loop;

        -- Cycle after done_tb asserts, cs_n has deasserted after 16th rising edge
        wait until rising_edge(sys_clk_tb);
        wait for 1 ns;
        cs_after_r16 := cs_n_tb;
        checked_cs_r := true;

        if checked_cs_f1 then
            compare(pads("CS_N LOW PRE-F1"), x"00000000", x"00000000", sl_to_slv32(cs_before_f1));
        else
            compare(pads("CS_N LOW PRE-F1"), x"00000000", x"00000000", x"00000001");
        end if;

        if checked_cs_r then
            compare(pads("CS_N HIGH POST-R16"), x"00000001", x"00000001", sl_to_slv32(cs_after_r16));
        else
            compare(pads("CS_N HIGH POST-R16"), x"00000001", x"00000001", x"00000000");
        end if;

        -- 3. Transfer with MISO = 16'h1940 MSB-first, changing MISO on each SCLK falling edge
        -- Bit 15 is presented initially; each falling edge transitions to the next bit
        -- so rising edge k (1..16) samples RX_FRAME_2(16 - k).
        wait until rising_edge(sys_clk_tb);
        tx_data_tb <= x"0000";
        start_tb   <= '1';
        miso_tb    <= RX_FRAME_2(15);
        wait until rising_edge(sys_clk_tb);
        start_tb   <= '0';

        prev_sclk  := sclk_tb;
        fall_edges := 0;

        while done_tb /= '1' loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;

            if (prev_sclk = '1') and (sclk_tb = '0') then
                fall_edges := fall_edges + 1;
                if fall_edges = 1 then
                    miso_tb <= RX_FRAME_2(15);
                elsif fall_edges <= 16 then
                    miso_tb <= RX_FRAME_2(16 - fall_edges);
                else
                    miso_tb <= '0';
                end if;
            end if;

            prev_sclk := sclk_tb;
        end loop;

        -- Allow latch_rx to capture rx_shreg into rx_data on the following clock edge
        wait until rising_edge(sys_clk_tb);
        wait for 1 ns;

        compare(
            pads("T2 RX_DATA=1940"),
            slv16_to_slv32(RX_FRAME_2),
            slv16_to_slv32(RX_FRAME_2),
            slv16_to_slv32(rx_data_tb)
        );

        -- Wait for IDLE
        while busy_tb = '1' loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end loop;

        -- 4. Assert start while busy is high; transfer finishes once, no second transfer starts
        wait until rising_edge(sys_clk_tb);
        start_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        start_tb <= '0';

        -- Wait until busy goes high, then pulse start mid-transfer
        while busy_tb /= '1' loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end loop;

        for k in 1 to 4 loop
            wait until rising_edge(sys_clk_tb);
        end loop;
        start_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        start_tb <= '0';

        -- Wait for transfer completion and verify idle afterward
        while done_tb /= '1' loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end loop;

        for k in 1 to 10 loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end loop;

        compare(pads("BUSY PULSE BUSY=0"), x"00000000", x"00000000", sl_to_slv32(busy_tb));
        compare(pads("BUSY PULSE CS_N=1"), x"00000001", x"00000001", sl_to_slv32(cs_n_tb));

        -- 5. Two back-to-back transfers with >= 5 idle cycles between them
        wait until rising_edge(sys_clk_tb);
        start_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        start_tb <= '0';

        while done_tb /= '1' loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end loop;

        -- Idle gap of 6 cycles (>= 5)
        for k in 1 to 6 loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end loop;

        compare(pads("GAP SCLK=1"), x"00000001", x"00000001", sl_to_slv32(sclk_tb));
        compare(pads("GAP CS_N=1"), x"00000001", x"00000001", sl_to_slv32(cs_n_tb));

        -- Second transfer in back-to-back pair
        wait until rising_edge(sys_clk_tb);
        start_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        start_tb <= '0';

        while done_tb /= '1' loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end loop;

        while busy_tb = '1' loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end loop;

        compare(pads("B2B2 DONE IDLE"), x"00000000", x"00000000", sl_to_slv32(busy_tb));
        compare(pads("B2B2 CS_N=1"), x"00000001", x"00000001", sl_to_slv32(cs_n_tb));

        -- 6. Deassert spi_en = 0 and pulse start -> no transfer begins
        wait until rising_edge(sys_clk_tb);
        spi_en_tb <= '0';
        start_tb  <= '1';
        wait until rising_edge(sys_clk_tb);
        start_tb  <= '0';

        for k in 1 to 5 loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end loop;

        compare(pads("EN=0 NO BUSY"), x"00000000", x"00000000", sl_to_slv32(busy_tb));
        compare(pads("EN=0 NO CS_N"), x"00000001", x"00000001", sl_to_slv32(cs_n_tb));

        wait for 40 ns;
        simulation_done(0);
        wait;
    end process;

end Behavioral;