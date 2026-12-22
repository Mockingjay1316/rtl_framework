import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, Timer


async def pulse(dut, value):
    """Apply a control value for exactly one clock cycle."""
    await FallingEdge(dut.clk)
    dut.uio_in.value = value
    await ClockCycles(dut.clk, 1)
    await FallingEdge(dut.clk)
    dut.uio_in.value = 0
    await Timer(1, unit="ns")


async def load_operand(dut, value, select):
    """select=0 loads A; select=1 loads B."""
    dut.ui_in.value = value
    await pulse(dut, (1 << 1) | select)


async def read_output(dut, accum_select=0, byte_select=0, mode=0):
    control = (mode << 2) | (accum_select << 5) | (byte_select << 6)
    dut.uio_in.value = control
    await Timer(1, unit="ns")
    return int(dut.uo_out.value)


async def accumulate(dut, mode):
    """Accumulate one multiplication result."""
    await pulse(dut, (mode << 2) | (1 << 3))


@cocotb.test()
async def test_multiplier_mac(dut):

    dut._log.info("Starting multiplier-MAC tests")

    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0

    await ClockCycles(dut.clk, 3)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 2)

    # Load A=5 and B=6
    await load_operand(dut, 5, 0)
    await load_operand(dut, 6, 1)

    # Exact multiplication: 5 * 6 = 30
    assert await read_output(dut, 0, 0) == 30
    assert await read_output(dut, 0, 1) == 0

    # Approximate multiplication: expected result = 32
    dut.uio_in.value = 1 << 2
    await Timer(1, unit="ns")
    assert await read_output(dut, 0, 0, mode=1) == 32
    
    # Reset accumulator
    await pulse(dut, 1 << 4)

    # Exact MAC: 30 + 30 = 60
    await accumulate(dut, 0)
    await accumulate(dut, 0)

    assert await read_output(dut, 1, 0) == 60
    assert await read_output(dut, 1, 1) == 0

    # Reset accumulator again
    await pulse(dut, 1 << 4)

    # Approximate MAC: 32 + 32 = 64
    await accumulate(dut, 1)
    await accumulate(dut, 1)

    assert await read_output(dut, 1, 0) == 64
    assert await read_output(dut, 1, 1) == 0

    # Verify accumulator reset
    await pulse(dut, 1 << 4)
    assert await read_output(dut, 1, 0) == 0

    dut._log.info("All multiplier-MAC tests passed")
