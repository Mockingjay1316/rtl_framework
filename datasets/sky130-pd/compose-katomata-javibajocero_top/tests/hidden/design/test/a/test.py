# SPDX-FileCopyrightText: (c) 2026 kavsdev
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


@cocotb.test()
async def test_katomata(dut):
    """Smoke test for the Katomata 1D cellular automata VGA design.

    We just want to make sure the design comes out of reset and the VGA
    sync outputs toggle (proving the pixel/line counters inside
    `hvsync_generator` are running). Pixel-accurate verification of the
    cellular automata rules is out of scope here.
    """

    dut._log.info("Start")

    # 25.175 MHz pixel clock is what the design targets, but we use a
    # round 40 ns period (25 MHz) for simulation convenience.
    cocotb.start_soon(Clock(dut.clk, 40, unit="ns").start())

    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1

    dut._log.info("Run for a few full lines so HSYNC has to pulse")
    # H_TOTAL = 800 pixels; 3 lines is plenty.
    hsync_seen_low = False
    for _ in range(3 * 800):
        await ClockCycles(dut.clk, 1)
        # uo_out[7] is HSYNC (active low during the sync pulse).
        if int(dut.uo_out.value) & 0x80 == 0:
            hsync_seen_low = True

    assert hsync_seen_low, "HSYNC never pulsed low - VGA timing is broken"
