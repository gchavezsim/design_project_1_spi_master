----------------------------------------------------------------------------------
-- Company:        CSUN
-- Engineer:       Gerardo Chavez-Simon
--
-- Create Date:    12/14/2026
-- Module Name:    tb_spi_clk_div - Behavioral
-- Project Name:   ECE 520/L Design Project Part 1 (SPI Master)
-- Tool Versions:  Vivado / ModelSim (VHDL-2008)
-- Description:    Self-checking testbench for spi_clk_div using testing_pkg.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.testing_pkg.all;

entity tb_spi_clk_div is
end tb_spi_clk_div;

architecture Behavioral of tb_spi_clk_div is

    component spi_clk_div is
        Port (
            sys_clk   : in  STD_LOGIC;
            sys_rst_n : in  STD_LOGIC;
            clk_div   : in  STD_LOGIC_VECTOR (7 downto 0);
            en        : in  STD_LOGIC;
            fall_en   : out STD_LOGIC;
            rise_en   : out STD_LOGIC
        );
    end component;

    signal sys_clk_tb   : STD_LOGIC := '0';
    signal sys_rst_n_tb : STD_LOGIC := '0';
    signal clk_div_tb   : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal en_tb        : STD_LOGIC := '0';
    signal fall_en_tb   : STD_LOGIC;
    signal rise_en_tb   : STD_LOGIC;

begin

    DUT : spi_clk_div
        port map (
            sys_clk   => sys_clk_tb,
            sys_rst_n => sys_rst_n_tb,
            clk_div   => clk_div_tb,
            en        => en_tb,
            fall_en   => fall_en_tb,
            rise_en   => rise_en_tb
        );

    -- 50 MHz system clock
    clk_gen(sys_clk_tb, 50.0e6);

    stim_proc : process
        variable edge_cnt : integer;
        variable spacing  : integer;
    begin
        sys_rst_n_tb <= '0';
        clk_div_tb   <= (others => '0');
        en_tb        <= '0';

        simulation_start(pads("SPI CLK DIV TB"), 17);

        -- 1. Assert sys_rst_n = 0 for 5 clock cycles, then release
        for i in 1 to 5 loop
            wait until rising_edge(sys_clk_tb);
        end loop;

        sys_rst_n_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        wait for 1 ns;

        compare(
            pads("RST FALL_EN=0"),
            x"00000000",
            x"00000000",
            sl_to_slv32(fall_en_tb)
        );

        compare(
            pads("RST RISE_EN=0"),
            x"00000000",
            x"00000000",
            sl_to_slv32(rise_en_tb)
        );

        -- 2. Set clk_div = 2 (half-period = 3 sys_clk cycles), assert en = 1
        clk_div_tb <= std_logic_vector(to_unsigned(2, 8));
        en_tb      <= '1';

        -- Wait for first fall_en pulse (sampled 1 ns after rising edge)
        loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
            exit when fall_en_tb = '1';
        end loop;

        compare(
            pads("DIV2 1ST FALL"),
            x"00000001",
            x"00000001",
            sl_to_slv32(fall_en_tb)
        );

        -- Count rising edges until rise_en asserts; spacing should be (clk_div + 1) = 3
        edge_cnt := 0;
        loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
            edge_cnt := edge_cnt + 1;
            exit when rise_en_tb = '1' or fall_en_tb = '1';
        end loop;
        spacing := edge_cnt;

        compare(
            pads("DIV2 1ST RISE"),
            x"00000001",
            x"00000001",
            sl_to_slv32(rise_en_tb)
        );
        compare(
            pads("DIV2 F->R SPACING"),
            nat_to_slv32(3),
            nat_to_slv32(3),
            nat_to_slv32(spacing)
        );

        -- Next pulse should be 2nd fall_en after 3 cycles
        edge_cnt := 0;
        loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
            edge_cnt := edge_cnt + 1;
            exit when fall_en_tb = '1' or rise_en_tb = '1';
        end loop;
        spacing := edge_cnt;

        compare(
            pads("DIV2 2ND FALL"),
            x"00000001",
            x"00000001",
            sl_to_slv32(fall_en_tb)
        );
        compare(
            pads("DIV2 R->F SPACING"),
            nat_to_slv32(3),
            nat_to_slv32(3),
            nat_to_slv32(spacing)
        );

        -- Next pulse should be 2nd rise_en after 3 cycles
        edge_cnt := 0;
        loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
            edge_cnt := edge_cnt + 1;
            exit when rise_en_tb = '1' or fall_en_tb = '1';
        end loop;
        spacing := edge_cnt;

        compare(
            pads("DIV2 2ND RISE"),
            x"00000001",
            x"00000001",
            sl_to_slv32(rise_en_tb)
        );
        compare(
            pads("DIV2 F2->R2 SP"),
            nat_to_slv32(3),
            nat_to_slv32(3),
            nat_to_slv32(spacing)
        );

        -- 3. Transition en from 1 to 0 and verify pulses are suppressed
        wait until rising_edge(sys_clk_tb);
        en_tb <= '0';

        for i in 1 to 3 loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end loop;

        compare(
            pads("EN=0 NO FALL_EN"),
            x"00000000",
            x"00000000",
            sl_to_slv32(fall_en_tb)
        );
        compare(
            pads("EN=0 NO RISE_EN"),
            x"00000000",
            x"00000000",
            sl_to_slv32(rise_en_tb)
        );

        -- 4. Repeat with clk_div = 0 -> alternating pulse every sys_clk cycle
        clk_div_tb <= std_logic_vector(to_unsigned(0, 8));
        en_tb      <= '1';

        loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
            exit when fall_en_tb = '1';
        end loop;

        compare(
            pads("DIV0 CYC0 FALL"),
            x"00000001",
            x"00000001",
            sl_to_slv32(fall_en_tb)
        );

        -- Next 5 cycles must alternate rise_en, fall_en, rise_en, fall_en, rise_en
        for k in 1 to 5 loop
            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
            if (k mod 2) = 1 then
                compare(
                    pads("DIV0 ALT RISE " & integer'image(k)),
                    x"00000001",
                    x"00000001",
                    sl_to_slv32(rise_en_tb)
                );
            else
                compare(
                    pads("DIV0 ALT FALL " & integer'image(k)),
                    x"00000001",
                    x"00000001",
                    sl_to_slv32(fall_en_tb)
                );
            end if;
        end loop;

        en_tb <= '0';
        wait for 40 ns;
        simulation_done(0);
        wait;
    end process;

end Behavioral;