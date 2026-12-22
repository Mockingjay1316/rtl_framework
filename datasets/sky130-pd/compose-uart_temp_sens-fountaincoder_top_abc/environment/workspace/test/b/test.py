# SPDX-FileCopyrightText: © 2024 Jonny Edwards
# SPDX-License-Identifier: Apache-2.0

# Tests for the ABC temporal coincidence detector.
#
# ui_in[0] = X1, ui_in[1] = X2
# uo_out[0] = A  (only X2 high)
# uo_out[1] = B  (only X1 high)
# uo_out[2] = C1 (both X1 and X2 high)
# uo_out[3] = C2 (both X1 and X2 high)

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

# Output bit masks
A_MASK  = 0b0001
B_MASK  = 0b0010
C1_MASK = 0b0100
C2_MASK = 0b1000

# Input bit positions
X1 = 0b01
X2 = 0b10


async def start_and_reset(dut):
    """Start clock, assert reset for 2 cycles, then release."""
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())
    dut.ena.value   = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0          # assert reset (active low)
    await ClockCycles(dut.clk, 2)
    dut.rst_n.value = 1          # release reset
    await ClockCycles(dut.clk, 1)


def outputs(dut):
    """Return the lower 4 bits of uo_out."""
    return int(dut.uo_out.value) & 0x0F


@cocotb.test()
async def test_reset_clears_outputs(dut):
    """All outputs must be 0 while reset is asserted."""
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())
    dut.ena.value    = 1
    dut.uio_in.value = 0
    dut.ui_in.value  = X1 | X2   # both inputs high during reset
    dut.rst_n.value  = 0
    await ClockCycles(dut.clk, 3)
    assert outputs(dut) == 0, \
        f"Expected all outputs 0 during reset, got {outputs(dut):#06b}"


@cocotb.test()
async def test_no_inputs_all_outputs_low(dut):
    """When both X1 and X2 are low, all outputs stay low."""
    await start_and_reset(dut)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 2)
    assert outputs(dut) == 0, \
        f"Expected all outputs 0 for no inputs, got {outputs(dut):#06b}"


@cocotb.test()
async def test_only_x1_high_asserts_b(dut):
    """B goes high (and only B) when X1=1, X2=0."""
    await start_and_reset(dut)
    dut.ui_in.value = X1
    await ClockCycles(dut.clk, 2)
    assert outputs(dut) == B_MASK, \
        f"Expected B only ({B_MASK:#06b}), got {outputs(dut):#06b}"


@cocotb.test()
async def test_only_x2_high_asserts_a(dut):
    """A goes high (and only A) when X1=0, X2=1."""
    await start_and_reset(dut)
    dut.ui_in.value = X2
    await ClockCycles(dut.clk, 2)
    assert outputs(dut) == A_MASK, \
        f"Expected A only ({A_MASK:#06b}), got {outputs(dut):#06b}"


@cocotb.test()
async def test_both_high_asserts_c1_and_c2(dut):
    """C1 and C2 both go high when X1=1, X2=1."""
    await start_and_reset(dut)
    dut.ui_in.value = X1 | X2
    await ClockCycles(dut.clk, 2)
    assert outputs(dut) == C1_MASK | C2_MASK, \
        f"Expected C1 and C2 ({C1_MASK | C2_MASK:#06b}), got {outputs(dut):#06b}"


@cocotb.test()
async def test_enable_holds_outputs(dut):
    """When enable is deasserted, outputs hold their last value despite input changes."""
    await start_and_reset(dut)

    # Drive X2 only → A should be high
    dut.ui_in.value = X2
    await ClockCycles(dut.clk, 2)
    captured = outputs(dut)
    assert captured == A_MASK, f"Setup failed: expected A={A_MASK:#06b}, got {captured:#06b}"

    # Disable and change inputs — outputs must not change
    dut.ena.value   = 0
    dut.ui_in.value = X1          # would normally assert B and clear A
    await ClockCycles(dut.clk, 3)
    assert outputs(dut) == captured, \
        f"Output changed while disabled: expected {captured:#06b}, got {outputs(dut):#06b}"


@cocotb.test()
async def test_output_transitions(dut):
    """Outputs follow inputs correctly across a sequence of input transitions."""
    await start_and_reset(dut)

    sequence = [
        # (ui_in, expected uo_out[3:0], description)
        (0,        0,                 "both low → all off"),
        (X1,       B_MASK,            "X1 only  → B"),
        (X2,       A_MASK,            "X2 only  → A"),
        (X1 | X2,  C1_MASK | C2_MASK, "both     → C1, C2"),
        (X1,       B_MASK,            "back to X1 only → B"),
        (0,        0,                 "both low → all off again"),
    ]

    for ui, expected, desc in sequence:
        dut.ui_in.value = ui
        await ClockCycles(dut.clk, 2)
        assert outputs(dut) == expected, \
            f"{desc}: expected {expected:#06b}, got {outputs(dut):#06b}"


@cocotb.test()
async def test_upper_output_bits_always_zero(dut):
    """uo_out[7:4] must always be 0 (unused outputs tied low)."""
    await start_and_reset(dut)

    for ui in (0, X1, X2, X1 | X2):
        dut.ui_in.value = ui
        await ClockCycles(dut.clk, 2)
        upper = int(dut.uo_out.value) >> 4
        assert upper == 0, \
            f"ui_in={ui:#04b}: upper nibble of uo_out should be 0, got {upper:#04b}"

