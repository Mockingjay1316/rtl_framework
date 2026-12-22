# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


@cocotb.test()
async def test_project(dut):
    clock = Clock(dut.clk, 10, unit="us")
    cocotb.start_soon(clock.start())

    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 2)

    # After reset: seed 0xAC -> code 0x4
    assert (dut.uo_out.value.to_unsigned() & 0xF) == 0x4

    # One step: LFSR 0x59 -> code 0xE
    dut.ui_in.value = 0b10  # NEXT_CODE
    await ClockCycles(dut.clk, 1)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 2)
    assert (dut.uo_out.value.to_unsigned() & 0xF) == 0xE

    # Load seed 0x01 -> code 0x5
    dut.uio_in.value = 0x01
    dut.ui_in.value = 0b01  # LOAD_SEED
    await ClockCycles(dut.clk, 1)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 2)
    assert (dut.uo_out.value.to_unsigned() & 0xF) == 0x5
