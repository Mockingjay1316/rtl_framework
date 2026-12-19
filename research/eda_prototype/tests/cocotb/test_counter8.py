import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, Timer

@cocotb.test()
async def counts_and_wraps(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst_n.value = 0
    dut.en.value = 0
    await Timer(12, unit="ns")
    dut.rst_n.value = 1
    await FallingEdge(dut.clk)
    dut.en.value = 1
    for _ in range(255):
        await FallingEdge(dut.clk)
    assert int(dut.count.value) == 0xFF and int(dut.tc.value) == 1
    await FallingEdge(dut.clk)
    assert int(dut.count.value) == 0
