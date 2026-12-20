----------------------------------------------------------------------------------
-- Company:        CSUN
-- Engineer:       Gerardo Chavez-Simon
--
-- Create Date:    12/14/2026
-- Module Name:    tb_spi_fsm - Behavioral
-- Project Name:   ECE 520/L Design Project Part 1 (SPI Master)
-- Tool Versions:  Vivado / ModelSim (VHDL-2008)
-- Description:    Self-checking testbench for spi_fsm using testing_pkg.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library work;
use work.testing_pkg.all;

entity tb_spi_fsm is
end tb_spi_fsm;

architecture Behavioral of tb_spi_fsm is

    component spi_fsm is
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
    end component;

    signal sys_clk_tb     : STD_LOGIC := '0';
    signal sys_rst_n_tb   : STD_LOGIC := '0';
    signal spi_en_tb      : STD_LOGIC := '0';
    signal start_tb       : STD_LOGIC := '0';
    signal fall_en_tb     : STD_LOGIC := '0';
    signal rise_en_tb     : STD_LOGIC := '0';
    signal sclk_tb        : STD_LOGIC;
    signal clk_div_en_tb  : STD_LOGIC;
    signal load_tb        : STD_LOGIC;
    signal latch_rx_tb    : STD_LOGIC;
    signal assert_cs_tb   : STD_LOGIC;
    signal deassert_cs_tb : STD_LOGIC;
    signal busy_tb        : STD_LOGIC;
    signal done_tb        : STD_LOGIC;

begin

    DUT : spi_fsm
        port map (
            sys_clk     => sys_clk_tb,
            sys_rst_n   => sys_rst_n_tb,
            spi_en      => spi_en_tb,
            start       => start_tb,
            fall_en     => fall_en_tb,
            rise_en     => rise_en_tb,
            sclk        => sclk_tb,
            clk_div_en  => clk_div_en_tb,
            load        => load_tb,
            latch_rx    => latch_rx_tb,
            assert_cs   => assert_cs_tb,
            deassert_cs => deassert_cs_tb,
            busy        => busy_tb,
            done        => done_tb
        );

    -- 50 MHz system clock
    clk_gen(sys_clk_tb, 50.0e6);

    stim_proc : process
        -- Simple counter to generate alternating fall_en and rise_en when clk_div_en = '1'
        -- Half-period = 2 sys_clk cycles (cnt = 1 -> pulse)
        constant HALF_PERIOD : natural := 2;
        variable edge_cnt    : natural := 0;
        variable next_is_fall: boolean := true;
        variable rise_seen   : natural := 0;
        variable latch_seen  : natural := 0;
        variable deass_seen  : natural := 0;
        variable done_seen   : natural := 0;

        procedure step_clk_with_div is
        begin
            fall_en_tb <= '0';
            rise_en_tb <= '0';

            if clk_div_en_tb = '1' then
                edge_cnt := edge_cnt + 1;
                if edge_cnt = HALF_PERIOD then
                    edge_cnt := 0;
                    if next_is_fall then
                        fall_en_tb <= '1';
                    else
                        rise_en_tb <= '1';
                    end if;
                    next_is_fall := not next_is_fall;
                end if;
            else
                edge_cnt     := 0;
                next_is_fall := true;
            end if;

            wait until rising_edge(sys_clk_tb);
            wait for 1 ns;
        end procedure;

    begin
        sys_rst_n_tb <= '0';
        spi_en_tb    <= '0';
        start_tb     <= '0';
        fall_en_tb   <= '0';
        rise_en_tb   <= '0';

        simulation_start(pads("SPI FSM TB"), 15);

        -- 1. Assert reset for 5 clock cycles, then release
        for i in 1 to 5 loop
            wait until rising_edge(sys_clk_tb);
        end loop;

        sys_rst_n_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        wait for 1 ns;

        compare(pads("RST SCLK=1"), x"00000001", x"00000001", sl_to_slv32(sclk_tb));
        compare(pads("RST BUSY=0"), x"00000000", x"00000000", sl_to_slv32(busy_tb));
        compare(pads("RST DONE=0"), x"00000000", x"00000000", sl_to_slv32(done_tb));

        -- 2. Assert spi_en = 1 and pulse start for 1 cycle
        spi_en_tb <= '1';
        wait until rising_edge(sys_clk_tb);
        start_tb  <= '1';

        -- Advance into first cycle of TRANSFER
        fall_en_tb <= '0';
        rise_en_tb <= '0';
        wait until rising_edge(sys_clk_tb);
        wait for 1 ns;
        start_tb <= '0';

        compare(pads("XFER BUSY=1"), x"00000001", x"00000001", sl_to_slv32(busy_tb));
        compare(pads("XFER ASSERT_CS"), x"00000001", x"00000001", sl_to_slv32(assert_cs_tb));
        compare(pads("XFER LOAD=1"), x"00000001", x"00000001", sl_to_slv32(load_tb));

        -- Step until first fall_en asserts -> sclk goes '0' on following edge
        while fall_en_tb /= '1' loop
            step_clk_with_div;
        end loop;
        step_clk_with_div; -- sclk updates to '0'
        compare(pads("SCLK LOW ON FALL"), x"00000000", x"00000000", sl_to_slv32(sclk_tb));

        -- Step until first rise_en asserts -> sclk goes '1' on following edge
        while rise_en_tb /= '1' loop
            step_clk_with_div;
        end loop;
        step_clk_with_div; -- sclk updates to '1'
        compare(pads("SCLK HIGH ON RISE"), x"00000001", x"00000001", sl_to_slv32(sclk_tb));

        -- 3. Complete remaining 15 rise_en pulses (16 total) and check DONE pulses
        rise_seen  := 1;
        latch_seen := 0;
        deass_seen := 0;
        done_seen  := 0;

        while rise_seen < 16 loop
            step_clk_with_div;
            if rise_en_tb = '1' then
                rise_seen := rise_seen + 1;
            end if;
            if latch_rx_tb = '1' then
                latch_seen := latch_seen + 1;
            end if;
            if deassert_cs_tb = '1' then
                deass_seen := deass_seen + 1;
            end if;
            if done_tb = '1' then
                done_seen := done_seen + 1;
            end if;
        end loop;

        -- Step one more cycle so the 16th rise_en updates outputs into DONE
        step_clk_with_div;
        if latch_rx_tb = '1' then latch_seen := latch_seen + 1; end if;
        if deassert_cs_tb = '1' then deass_seen := deass_seen + 1; end if;
        if done_tb = '1' then done_seen := done_seen + 1; end if;

        compare(pads("LATCH_RX 1 PULSE"), x"00000001", x"00000001", std_logic_vector(to_unsigned(latch_seen, 32)));
        compare(pads("DEASS_CS 1 PULSE"), x"00000001", x"00000001", std_logic_vector(to_unsigned(deass_seen, 32)));
        compare(pads("DONE 1 PULSE"), x"00000001", x"00000001", std_logic_vector(to_unsigned(done_seen, 32)));
        compare(pads("DONE SCLK=1"), x"00000001", x"00000001", sl_to_slv32(sclk_tb));

        -- Next cycle returns to IDLE with busy = '0'
        step_clk_with_div;
        compare(pads("IDLE BUSY=0"), x"00000000", x"00000000", sl_to_slv32(busy_tb));

        -- 4. Start second transfer and pulse start while busy = '1'
        start_tb <= '1';
        step_clk_with_div;
        start_tb <= '0';

        -- Pulse start mid-transfer while busy = '1'
        for c in 1 to 4 loop
            step_clk_with_div;
        end loop;
        start_tb <= '1';
        step_clk_with_div;
        start_tb <= '0';

        -- Wait until transfer completes (busy returns to '0')
        while busy_tb = '1' loop
            step_clk_with_div;
        end loop;

        -- Check a few idle cycles that no second transfer starts
        for c in 1 to 4 loop
            step_clk_with_div;
        end loop;

        compare(pads("NO RETRIGGER BUSY0"), x"00000000", x"00000000", sl_to_slv32(busy_tb));
        compare(pads("NO RETRIGGER SCLK1"), x"00000001", x"00000001", sl_to_slv32(sclk_tb));

        wait for 40 ns;
        simulation_done(0);
        wait;
    end process;

end Behavioral;