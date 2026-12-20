----------------------------------------------------------------------------------
-- Company:        CSUN
-- Engineer:       Gerardo Chavez-Simon
--
-- Create Date:    12/14/2026
-- Module Name:    tb_spi_cs_ctrl - Behavioral
-- Project Name:   ECE 520/L Design Project Part 1 (SPI Master)
-- Tool Versions:  Vivado / ModelSim (VHDL-2008)
-- Description:    Self-checking testbench for spi_cs_ctrl using testing_pkg.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.testing_pkg.all;

entity tb_spi_cs_ctrl is
end tb_spi_cs_ctrl;

architecture Behavioral of tb_spi_cs_ctrl is

    component spi_cs_ctrl is
        Port (
            sys_clk     : in  STD_LOGIC;
            sys_rst_n   : in  STD_LOGIC;
            assert_cs   : in  STD_LOGIC;
            deassert_cs : in  STD_LOGIC;
            cs_n        : out STD_LOGIC
        );
    end component;

    signal sys_clk_tb     : STD_LOGIC := '0';
    signal sys_rst_n_tb   : STD_LOGIC := '0';
    signal assert_cs_tb   : STD_LOGIC := '0';
    signal deassert_cs_tb : STD_LOGIC := '0';
    signal cs_n_tb        : STD_LOGIC;

begin

    DUT : spi_cs_ctrl
        port map (
            sys_clk     => sys_clk_tb,
            sys_rst_n   => sys_rst_n_tb,
            assert_cs   => assert_cs_tb,
            deassert_cs => deassert_cs_tb,
            cs_n        => cs_n_tb
        );

    -- 50 MHz system clock
    clk_gen(sys_clk_tb, 50.0e6);

    stim_proc : process
    begin
        sys_rst_n_tb   <= '0';
        assert_cs_tb   <= '0';
        deassert_cs_tb <= '0';

        simulation_start(pads("SPI CS CTRL TB"), 7);

        -- 1. Assert reset for 5 clock cycles, then release
        for i in 1 to 5 loop
            wait until rising_edge(sys_clk_tb);
        end loop;

        sys_rst_n_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        wait for 1 ns;

        compare(
            pads("RST CS_N=1"),
            x"00000001",
            x"00000001",
            sl_to_slv32(cs_n_tb)
        );

        -- 2. Pulse assert_cs for one clock cycle -> cs_n=0 next cycle and holds low
        wait until rising_edge(sys_clk_tb);
        assert_cs_tb <= '1';

        wait until rising_edge(sys_clk_tb);
        assert_cs_tb <= '0';
        wait for 1 ns;

        compare(
            pads("ASSERT_CS -> CS_N=0"),
            x"00000000",
            x"00000000",
            sl_to_slv32(cs_n_tb)
        );

        for k in 1 to 2 loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
            compare(
                pads("HOLD CS_N=0 C" & integer'image(k)),
                x"00000000",
                x"00000000",
                sl_to_slv32(cs_n_tb)
            );
        end loop;

        -- 3. Pulse deassert_cs for one clock cycle -> cs_n=1 next cycle and holds high
        wait until rising_edge(sys_clk_tb);
        deassert_cs_tb <= '1';

        wait until rising_edge(sys_clk_tb);
        deassert_cs_tb <= '0';
        wait for 1 ns;

        compare(
            pads("DEASSERT -> CS_N=1"),
            x"00000001",
            x"00000001",
            sl_to_slv32(cs_n_tb)
        );

        wait until rising_edge(sys_clk_tb);
        wait for 1 ns;

        compare(
            pads("HOLD CS_N=1"),
            x"00000001",
            x"00000001",
            sl_to_slv32(cs_n_tb)
        );

        -- 4. Simultaneous assert_cs and deassert_cs -> deassert_cs takes priority
        wait until rising_edge(sys_clk_tb);
        assert_cs_tb   <= '1';
        deassert_cs_tb <= '1';

        wait until rising_edge(sys_clk_tb);
        assert_cs_tb   <= '0';
        deassert_cs_tb <= '0';
        wait for 1 ns;

        compare(
            pads("SIMUL DEASSERT PRIO"),
            x"00000001",
            x"00000001",
            sl_to_slv32(cs_n_tb)
        );

        wait for 40 ns;
        simulation_done(0);
        wait;
    end process;

end Behavioral;