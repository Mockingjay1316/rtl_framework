# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0


# SPDX-FileCopyrightText: 2026
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, Timer


DEFAULT_SEED = 0xA7
UPDATED_SEED_RESET = 0x5C


def next_lfsr(state):
    """Reference model for the 8-bit Fibonacci right-shift LFSR."""
    feedback = (
        ((state >> 0) & 1)
        ^ ((state >> 2) & 1)
        ^ ((state >> 3) & 1)
        ^ ((state >> 4) & 1)
    )

    return ((feedback << 7) | (state >> 1)) & 0xFF


async def tick(dut):
    """Wait for a rising clock edge and allow signals to settle.

    1 us (10% of the 10 us clock period) leaves room for the gate delays
    in the gate-level simulation, and is still well before the next
    falling edge where set_inputs() changes the inputs.
    """
    await RisingEdge(dut.clk)
    await Timer(1, unit="us")


async def set_inputs(dut, ui=0, control=0, ena=1):
    """Set inputs away from the active clock edge."""
    await FallingEdge(dut.clk)
    dut.ui_in.value = ui
    dut.uio_in.value = control
    dut.ena.value = ena


@cocotb.test()
async def test_lfsr(dut):

    dut._log.info("Starting 8-bit LFSR verification")

    # Initialize clock and inputs
    dut.clk.value = 0
    dut.rst_n.value = 1

    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0

    # Start clock
    cocotb.start_soon(Clock(dut.clk, 10, unit="us").start())

    # Allow initial signals to settle
    await Timer(10, unit="ns")

    # Apply explicit active-low reset pulse
    # (held for 1 us so the reset can pass through buffers at gate level)
    dut.rst_n.value = 0
    await Timer(1, unit="us")

    # TEST 1: RESET
    assert int(dut.uo_out.value) == DEFAULT_SEED, \
        "Reset default seed is incorrect"

    assert int(dut.uio_out.value) == 0, \
        "Seed source should be zero after reset"

    dut._log.info("PASS: Reset and default seed")

    await set_inputs(dut)
    dut.rst_n.value = 1
    await tick(dut)

    # TEST 2: ALL 255 NON-ZERO STATES
    await set_inputs(dut, control=0x02)

    expected = DEFAULT_SEED
    seen = set()

    for cycle in range(255):
        expected = next_lfsr(expected)
        await tick(dut)

        actual = int(dut.uo_out.value)

        assert actual == expected, \
            f"LFSR mismatch at cycle {cycle + 1}: expected {expected:02X}, got {actual:02X}"

        assert actual != 0, "LFSR entered the forbidden zero state"

        seen.add(actual)

    assert len(seen) == 255, \
        f"Expected 255 distinct states, got {len(seen)}"

    assert int(dut.uo_out.value) == DEFAULT_SEED, \
        "LFSR did not return to its initial state after 255 cycles"

    dut._log.info("PASS: All 255 LFSR states")

    # TEST 3: RUN DISABLED / HOLD
    await set_inputs(dut, control=0)

    held_value = int(dut.uo_out.value)

    for _ in range(3):
        await tick(dut)

        assert int(dut.uo_out.value) == held_value, \
            "LFSR changed while RUN was disabled"

    dut._log.info("PASS: RUN disabled / HOLD")

    # TEST 4: ENA DISABLED
    await set_inputs(dut, control=0x02, ena=0)

    for _ in range(3):
        await tick(dut)

        assert int(dut.uo_out.value) == held_value, \
            "LFSR changed while ena was disabled"

    dut._log.info("PASS: ena disabled")

    # TEST 5: UPDATED SEED LOADING AND MANUAL RESEED
    await set_inputs(dut, ui=0x3C, control=0x01)
    await tick(dut)

    await set_inputs(dut, control=0x08)
    await tick(dut)

    assert int(dut.uo_out.value) == 0x3C, \
        "Manual reseed did not load 0x3C"

    assert (int(dut.uio_out.value) >> 7) == 1, \
        "Seed source flag was not set"

    dut._log.info("PASS: Updated seed and manual reseed")

    # TEST 6: ZERO SEED PROTECTION
    await set_inputs(dut, ui=0x00, control=0x01)
    await tick(dut)

    await set_inputs(dut, control=0x08)
    await tick(dut)

    assert int(dut.uo_out.value) == DEFAULT_SEED, \
        "Zero seed protection failed"

    dut._log.info("PASS: Zero seed protection")

    # TEST 7: AUTOMATIC RESEED AFTER 16 GENERATIONS
    await set_inputs(dut, ui=UPDATED_SEED_RESET, control=0x01)
    await tick(dut)

    await set_inputs(dut, control=0x08)
    await tick(dut)

    assert int(dut.uo_out.value) == UPDATED_SEED_RESET, \
        "Initial automatic reseed setup failed"

    await set_inputs(dut, control=0x06)

    expected = UPDATED_SEED_RESET

    for cycle in range(16):
        expected = next_lfsr(expected)
        await tick(dut)

        assert int(dut.uo_out.value) == expected, \
            f"Automatic reseed sequence mismatch at cycle {cycle + 1}"

    # Automatic reseed happens on the following clock
    await tick(dut)

    assert int(dut.uo_out.value) == UPDATED_SEED_RESET, \
        "Automatic reseeding after 16 generations failed"

    dut._log.info("PASS: Automatic reseeding after 16 generations")

    # TEST 8: OUTPUT ENABLE
    assert int(dut.uio_oe.value) == 0x80, \
        "Incorrect Tiny Tapeout output enable"

    dut._log.info("PASS: Tiny Tapeout output enable")

    dut._log.info("ALL LFSR TESTS PASSED")
