----------------------------------------------------------------------------------
-- Company:        CSUN
-- Engineer:       Gerardo Chavez-Simon
--
-- Create Date:    12/14/2026
-- Module Name:    spi_shift_reg - Behavioral
-- Project Name:   ECE 520/L Design Project Part 1 (SPI Master)
-- Tool Versions:  Vivado / ModelSim (VHDL-2008)
-- Description:    Generates shift registers for the transmiter path and for the receiver path
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity spi_shift_reg is
    Port ( sys_clk : in STD_LOGIC;
           sys_rst_n : in STD_LOGIC;
           fall_en : in STD_LOGIC;
           rise_en : in STD_LOGIC;
           load : in STD_LOGIC;
           tx_data : in STD_LOGIC_VECTOR (15 downto 0);
           miso : in STD_LOGIC;
           latch_rx : in STD_LOGIC;
           mosi : out STD_LOGIC;
           rx_data : out STD_LOGIC_VECTOR (15 downto 0));
end spi_shift_reg;

architecture Behavioral of spi_shift_reg is
    signal tx_shreg : STD_LOGIC_VECTOR(15 downto 0);
    signal rx_shreg : STD_LOGIC_VECTOR(15 downto 0);
begin
    process (sys_clk)
    begin
        if (rising_edge(sys_clk)) then
            if (not sys_rst_n) then
                tx_shreg <= (others => '0');
                rx_shreg <= (others => '0');
                rx_data  <= (others => '0');
                mosi     <= '0';
            else
                -- Transmit Path (load has priority over fall_en)
                if (load) then
                    tx_shreg <= tx_data;
                elsif (fall_en) then
                    mosi <= tx_shreg(15); -- MSB First
                    tx_shreg <= tx_shreg(14 downto 0) & '0';
                end if;
                
                -- Receive Path
                if (rise_en) then
                    rx_shreg <= rx_shreg(14 downto 0) & miso;
                end if;
                
                if (latch_rx) then
                    rx_data <= rx_shreg;
                end if;
            end if;
        end if;
    end process;
end Behavioral;
