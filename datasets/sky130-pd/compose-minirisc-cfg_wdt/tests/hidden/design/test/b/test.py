# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles

CLK_PERIOD_NS = 16  # ~64MHz

# =========================
# UTIL
# =========================

async def reset_dut(dut):
    dut.rst_n.value = 0
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.ena.value = 1
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 10)


def get_outputs(dut):
    val = int(dut.uo_out.value)
    return {
        "WDTEN": (val >> 0) & 1,
        "OE":    (val >> 1) & 1,
        "AE":    (val >> 2) & 1,
        "OR":    (val >> 3) & 1,
    }


def build_ui(WDTEN=0, pwd_sel=0, time_sel=0, div=0):
    return (
        (WDTEN << 0) |
        (pwd_sel << 1) |
        (time_sel << 3) |
        (div << 6)
    )


def build_uio(feed=0, pwd=0):
    return (pwd << 1) | feed


async def wait_timeout(dut, max_cycles=20000000):
    for _ in range(max_cycles):
        await RisingEdge(dut.clk)
        if get_outputs(dut)["OE"] == 1:
            return True
    return False

# =========================
# TEST 1: RESET + FAST TIMEOUT
# =========================

@cocotb.test()
async def test_basic_timeout(dut):
    clock = Clock(dut.clk, CLK_PERIOD_NS, unit="ns")
    cocotb.start_soon(clock.start())

    await reset_dut(dut)

    ui = build_ui(WDTEN=1, pwd_sel=0, time_sel=0b000, div=0b00)
    dut.ui_in.value = ui
    dut.uio_in.value = 0

    timeout = await wait_timeout(dut)
    assert timeout is True, "WDT should timeout"


# =========================
# TEST 2: NO PASSWORD MODE
# =========================

@cocotb.test()
async def test_no_password_feed(dut):
    clock = Clock(dut.clk, CLK_PERIOD_NS, unit="ns")
    cocotb.start_soon(clock.start())

    await reset_dut(dut)

    dut.ui_in.value = build_ui(WDTEN=1, pwd_sel=0b00)
    dut.uio_in.value = build_uio(feed=1, pwd=0b1111011)

    await ClockCycles(dut.clk, 5)

    out = get_outputs(dut)
    assert out["AE"] == 0, "No password mode should not raise AE"


# =========================
# TEST 3: FIXED PASSWORD
# =========================

@cocotb.test()
async def test_fixed_password(dut):
    clock = Clock(dut.clk, CLK_PERIOD_NS, unit="ns")
    cocotb.start_soon(clock.start())

    await reset_dut(dut)

    dut.ui_in.value = build_ui(WDTEN=1, pwd_sel=0b01)

    # correct password
    dut.uio_in.value = build_uio(feed=1, pwd=0b1010110)
    await ClockCycles(dut.clk, 5)

    out = get_outputs(dut)
    assert out["AE"] == 0
    assert out["OE"] == 0

    # wrong password
    dut.uio_in.value = build_uio(feed=1, pwd=0b1111111)
    await ClockCycles(dut.clk, 5)

    out = get_outputs(dut)
    assert out["AE"] == 1

    expected_or = out["OE"] | out["AE"]
    assert out["OR"] == expected_or

"""
# =========================
# TEST 4: FIB PASS
# =========================

@cocotb.test()
async def test_fib_password_pass(dut):
    clock = Clock(dut.clk, CLK_PERIOD_NS, unit="ns")
    cocotb.start_soon(clock.start())

    await reset_dut(dut)

    dut.ui_in.value = build_ui(WDTEN=1, pwd_sel=0b11)

    fib_seq = [1, 1, 2, 3, 5, 8]

    for val in fib_seq:
        dut.uio_in.value = build_uio(feed=1, pwd=val)

        await RisingEdge(dut.clk)
        await RisingEdge(dut.clk)   # allow fib settle

        out = get_outputs(dut)

        assert out["AE"] == 0, f"Fib {val} should pass"
        assert out["OR"] == 0
"""

# =========================
# TEST 4: FIB FAIL
# =========================

@cocotb.test()
async def test_fib_password_fail(dut):
    clock = Clock(dut.clk, CLK_PERIOD_NS, unit="ns")
    cocotb.start_soon(clock.start())

    await reset_dut(dut)

    dut.ui_in.value = build_ui(WDTEN=1, pwd_sel=0b11)

    wrong_vals = [4, 6, 7, 9]

    for val in wrong_vals:
        dut.uio_in.value = build_uio(feed=1, pwd=val)
        await ClockCycles(dut.clk, 2)

        out = get_outputs(dut)
        assert out["AE"] == 1, f"Fib {val} should fail"
        assert out["OR"] == 1
