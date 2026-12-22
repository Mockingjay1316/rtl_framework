# SPDX-FileCopyrightText: © 2024 Eren Kaçmaz
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


@cocotb.test()
async def test_project(dut):
    """Verify that the melody player generates a toggling audio output after reset."""
    dut._log.info("Start")

    # 50 MHz clock (20 ns period)
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1

    dut._log.info("Test: playing indicator should be ON after reset")
    await ClockCycles(dut.clk, 10)
    playing = (int(dut.uo_out.value) >> 1) & 1
    assert playing == 1, "Playing indicator (uo_out[1]) should be 1 after reset"

    # Wait enough cycles for the tone to toggle at least once.
    # First note B3: divider=198, prescaler=512 → toggle every 512*198 = 101376 cycles
    # We wait 250 000 cycles (~5 ms) to be safe.
    dut._log.info("Test: audio output should toggle (tone generation)")
    initial_val = int(dut.uo_out.value) & 1
    toggled = False
    for _ in range(250000):
        await ClockCycles(dut.clk, 1)
        if (int(dut.uo_out.value) & 1) != initial_val:
            toggled = True
            break

    assert toggled, "uo_out[0] should toggle — tone is being generated"
    dut._log.info("PASS: tone output is toggling")

    # Quick check: after restart button press, note address resets to 0
    dut._log.info("Test: restart button resets melody")
    # Let melody advance a bit more
    await ClockCycles(dut.clk, 200000)
    # Press restart button (rising edge on ui_in[0])
    dut.ui_in.value = 1
    await ClockCycles(dut.clk, 10)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 10)
    addr_after_restart = (int(dut.uo_out.value) >> 2) & 0x3F
    assert addr_after_restart == 0, f"Note address should be 0 after restart, got {addr_after_restart}"
    dut._log.info("PASS: restart works correctly")
