----------------------------------------------------------------------------------
-- Company:        CSUN
-- Engineer:       Gerardo Chavez-Simon
--
-- Create Date:    12/14/2026
-- Module Name:    spi_cs_ctrl - Behavioral
-- Project Name:   ECE 520/L Design Project Part 1 (SPI Master)
-- Tool Versions:  Vivado / ModelSim (VHDL-2008)
-- Description:    Registered active-low chip select (cs_n) controller for
--                 SPI Mode 3 transfers.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity spi_cs_ctrl is
    Port (
        sys_clk     : in  STD_LOGIC;
        sys_rst_n   : in  STD_LOGIC;
        assert_cs   : in  STD_LOGIC;
        deassert_cs : in  STD_LOGIC;
        cs_n        : out STD_LOGIC
    );
end spi_cs_ctrl;

architecture Behavioral of spi_cs_ctrl is
    signal cs_n_reg : std_logic := '1';
begin

    cs_n <= cs_n_reg;

    process (sys_clk)
    begin
        if rising_edge(sys_clk) then
            if sys_rst_n = '0' then
                cs_n_reg <= '1';
            elsif deassert_cs = '1' then
                cs_n_reg <= '1';
            elsif assert_cs = '1' then
                cs_n_reg <= '0';
            end if;
        end if;
    end process;

end Behavioral;