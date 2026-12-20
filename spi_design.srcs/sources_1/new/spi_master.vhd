----------------------------------------------------------------------------------
-- Company:        CSUN
-- Engineer:       Gerardo Chavez-Simon
--
-- Create Date:    12/14/2026
-- Module Name:    spi_master - Structural
-- Project Name:   ECE 520/L Design Project Part 1 (SPI Master)
-- Tool Versions:  Vivado / ModelSim (VHDL-2008)
-- Description:    Top-level structural wrapper connecting spi_clk_div,
--                 spi_shift_reg, spi_cs_ctrl, and spi_fsm.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity spi_master is
    Port (
        sys_clk   : in  STD_LOGIC;
        sys_rst_n : in  STD_LOGIC;
        spi_en    : in  STD_LOGIC;
        clk_div   : in  STD_LOGIC_VECTOR (7 downto 0);
        start     : in  STD_LOGIC;
        tx_data   : in  STD_LOGIC_VECTOR (15 downto 0);
        miso      : in  STD_LOGIC;
        cs_n      : out STD_LOGIC;
        sclk      : out STD_LOGIC;
        mosi      : out STD_LOGIC;
        rx_data   : out STD_LOGIC_VECTOR (15 downto 0);
        busy      : out STD_LOGIC;
        done      : out STD_LOGIC
    );
end spi_master;

architecture Structural of spi_master is
    signal fall_en_w     : std_logic;
    signal rise_en_w     : std_logic;
    signal clk_div_en_w  : std_logic;
    signal load_w        : std_logic;
    signal latch_rx_w    : std_logic;
    signal assert_cs_w   : std_logic;
    signal deassert_cs_w : std_logic;
begin

    u_clk_div : entity work.spi_clk_div
        port map (
            sys_clk   => sys_clk,
            sys_rst_n => sys_rst_n,
            clk_div   => clk_div,
            en        => clk_div_en_w,
            fall_en   => fall_en_w,
            rise_en   => rise_en_w
        );

    u_shift_reg : entity work.spi_shift_reg
        port map (
            sys_clk   => sys_clk,
            sys_rst_n => sys_rst_n,
            fall_en   => fall_en_w,
            rise_en   => rise_en_w,
            load      => load_w,
            tx_data   => tx_data,
            miso      => miso,
            latch_rx  => latch_rx_w,
            mosi      => mosi,
            rx_data   => rx_data
        );

    u_cs_ctrl : entity work.spi_cs_ctrl
        port map (
            sys_clk     => sys_clk,
            sys_rst_n   => sys_rst_n,
            assert_cs   => assert_cs_w,
            deassert_cs => deassert_cs_w,
            cs_n        => cs_n
        );

    u_fsm : entity work.spi_fsm
        port map (
            sys_clk     => sys_clk,
            sys_rst_n   => sys_rst_n,
            spi_en      => spi_en,
            start       => start,
            fall_en     => fall_en_w,
            rise_en     => rise_en_w,
            sclk        => sclk,
            clk_div_en  => clk_div_en_w,
            load        => load_w,
            latch_rx    => latch_rx_w,
            assert_cs   => assert_cs_w,
            deassert_cs => deassert_cs_w,
            busy        => busy,
            done        => done
        );

end Structural;