----------------------------------------------------------------------------------
-- Company:        CSUN
-- Engineer:       Gerardo Chavez-Simon
--
-- Create Date:    12/14/2026
-- Module Name:    spi_clk_div - Behavioral
-- Project Name:   ECE 520/L Design Project Part 1 (SPI Master)
-- Tool Versions:  Vivado / ModelSim (VHDL-2008)
-- Description:    Generates single-cycle fall_en and rise_en pulses in the
--                 sys_clk domain for SPI Mode 3 edge gating.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity spi_clk_div is
    Port (
        sys_clk   : in  STD_LOGIC;
        sys_rst_n : in  STD_LOGIC;
        clk_div   : in  STD_LOGIC_VECTOR (7 downto 0);
        en        : in  STD_LOGIC;
        fall_en   : out STD_LOGIC;
        rise_en   : out STD_LOGIC
    );
end spi_clk_div;

architecture Behavioral of spi_clk_div is
    signal cnt_reg   : unsigned(7 downto 0) := (others => '0');
    signal phase_reg : std_logic := '0';
begin

    process (sys_clk)
        variable div_val : unsigned(7 downto 0);
    begin
        if rising_edge(sys_clk) then
            if sys_rst_n = '0' then
                cnt_reg   <= (others => '0');
                phase_reg <= '0';
                fall_en   <= '0';
                rise_en   <= '0';
            else
                -- Default single-cycle enable pulses low every cycle
                fall_en <= '0';
                rise_en <= '0';

                if en = '0' then
                    cnt_reg   <= (others => '0');
                    phase_reg <= '0';
                else
                    div_val := unsigned(clk_div);
                    if cnt_reg >= div_val then
                        cnt_reg   <= (others => '0');
                        phase_reg <= not phase_reg;

                        if phase_reg = '0' then
                            fall_en <= '1';
                        else
                            rise_en <= '1';
                        end if;
                    else
                        cnt_reg <= cnt_reg + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;

end Behavioral;