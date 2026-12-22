# CSUN ECE 520/L - Design Project Part 1: SPI Master

## Overview
In this assignment, I designed and verified a general-purpose, 16-bit full-duplex SPI master operating in **SPI Mode 3** ($CPOL = 1$, $CPHA = 1$) with configurable clock division. The design is partitioned into four independently testable submodules (a clock divider, shift register, chip select controller, and finite state machine) integrated under a purely structural top-level wrapper (`spi_master`). All modules and self-checking testbenches were implemented in VHDL-2008 using `testing_pkg` and verified in a standalone simulation environment at a 50 MHz system clock (`sys_clk`).

---

## Design Summary

The architecture uses a single-clock-domain design in which all registers are positive-edge triggered with active-low synchronous reset (`sys_rst_n`). Rather than creating a separate divided clock domain, SCLK transitions and serial data shifting are gated by single-cycle `fall_en` and `rise_en` pulses in the `sys_clk` domain.

* **`spi_clk_div` (`spi_clk_div.vhd`)**: Maintains an 8-bit counter (`cnt_reg`) and a 1-bit `phase_reg` while `en = '1'`. Each time `cnt_reg >= unsigned(clk_div)`, the counter wraps to zero, `phase_reg` toggles, and a single-cycle pulse is emitted on `fall_en` (`phase_reg = '0'`) or `rise_en` (`phase_reg = '1'`). This ensures the first pulse after enable is always `fall_en`, with consecutive pulses spaced `(clk_div + 1)` cycles apart, yielding:
  $$\text{SCLK Frequency} = \frac{f_{\text{sys\_clk}}}{2 \times (\text{clk\_div} + 1)}$$
* **`spi_shift_reg` (`spi_shift_reg.vhd`)**: Manages two 16-bit shift registers (`tx_shreg` and `rx_shreg`). On `load = '1'`, `tx_data` is captured into `tx_shreg` with priority over `fall_en`. On each `fall_en`, bit 15 (MSB) of `tx_shreg` is registered onto `mosi` and `tx_shreg` shifts left. On each `rise_en`, `miso` is shifted into the LSB of `rx_shreg`. When `latch_rx = '1'`, `rx_shreg` is captured into `rx_data`.
* **`spi_cs_ctrl` (`spi_cs_ctrl.vhd`)**: Manages the registered active-low chip select output (`cs_n_reg`). Resets to `'1'` (deasserted), drives `'0'` on `assert_cs`, drives `'1'` on `deassert_cs`, and holds state otherwise. If both are asserted simultaneously, `deassert_cs` takes priority.
* **`spi_fsm` (`spi_fsm.vhd`)**: Implements a three-state FSM (`STATE_IDLE`, `STATE_TRANSFER`, `STATE_DONE`) with a 5-bit bit counter (`bit_cnt_reg`). In `STATE_IDLE`, `sclk` is held high (`'1'`); asserting `start` while `spi_en = '1'` transitions to `STATE_TRANSFER` and pulses `load` and `assert_cs` for one cycle. During `STATE_TRANSFER`, `sclk` toggles low on `fall_en` and high on `rise_en`, while `bit_cnt_reg` increments on each `rise_en`. On the 16th `rise_en`, the FSM pulses `latch_rx`, `deassert_cs`, and `done`, drops `clk_div_en`, and enters `STATE_DONE`, returning to `STATE_IDLE` on the next cycle.
* **`spi_master` (`spi_master.vhd`)**: Purely structural top-level wrapper containing only internal wire declarations (`fall_en_w`, `rise_en_w`, `clk_div_en_w`, `load_w`, `latch_rx_w`, `assert_cs_w`, `deassert_cs_w`) and instantiations of the four submodules.

---

## Verification and Results

Verification was performed via simulation using five self-checking VHDL testbenches built on `testing_pkg`.

* **`tb_spi_clk_div` (17 checks)**: Verified `fall_en = 0` and `rise_en = 0` after a 5-cycle reset; confirmed alternating pulses starting with `fall_en` spaced 3 cycles apart at `clk_div = 2`; verified pulse deassrted when `en = 0`; and confirmed alternating single-cycle pulses at `clk_div = 0`.
* **`tb_spi_shift_reg` (20 checks)**: Verified `mosi = 0` and `rx_data = 0x0000` after reset; loaded `0xA5C3` and shifted out all 16 bits MSB-first across alternating `fall_en`/`rise_en` pairs; drove `miso` with eight `'1'`s followed by eight `'0'`s and verified `rx_data = 0xFF00` after `latch_rx`; and confirmed `load` takes priority over simultaneous `fall_en` using `0x1234`.
* **`tb_spi_cs_ctrl` (7 checks)**: Verified `cs_n = 1` after reset; confirmed single-cycle `assert_cs` drives `cs_n = 0` and holds; confirmed single-cycle `deassert_cs` drives `cs_n = 1` and holds; and verified `deassert_cs` priority on simultaneous assertion.
* **`tb_spi_fsm` (15 checks)**: Verified reset state (`sclk = 1`, `busy = 0`, `done = 0`); confirmed `start` with `spi_en = 1` asserts `busy`, `assert_cs`, and `load` and toggles `sclk` on `fall_en`/`rise_en`; verified single-cycle `latch_rx`, `deassert_cs`, and `done` pulses after 16 `rise_en` pulses; and confirmed `start` asserted while `busy = 1` is ignored without retriggering.[cite: 45]
* **`tb_spi_master` (31 checks)**: Verified full integration across six scenarios: reset outputs (`cs_n = 1`, `sclk = 1`, `busy = 0`, `mosi = 0`); 16-bit transmit of `0xA5C3` at `clk_div = 2` with `cs_n` framing; full-duplex receive of `0x1940` (`0xCA` in bits `[12:5]`); ignoring `start` while `busy = 1`; back-to-back transfers separated by a 6-cycle idle gap (`sclk = 1`, `cs_n = 1`); and blocking transfer start when `spi_en = 0`.



---

## References

1. Digilent Inc., *Zybo Z7 Product Page* and *Zybo Z7 Reference Manual*
3. Digilent Inc., *PMOD ALS Reference Manual*
4. Texas Instruments, *ADC081S021 8-Bit, 50-kSPS to 200-kSPS ADC Datasheet*
5. Vishay Semiconductor, *TEMT6000X01 Ambient Light Sensor*
6. Analog Devices, *Introduction to SPI Interface*
7. AMD/Xilinx, *Creating and Packaging Custom IP User Guide*