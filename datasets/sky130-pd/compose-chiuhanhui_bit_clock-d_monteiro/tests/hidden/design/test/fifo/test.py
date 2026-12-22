# CDC FIFO test for the composition generator. SPDX-License-Identifier: Apache-2.0
import random
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, with_timeout


async def run(dut, pa, pb, n=96):
    cocotb.start_soon(Clock(dut.clk_a, pa, units="ns").start())
    cocotb.start_soon(Clock(dut.clk_b, pb, units="ns").start())
    dut.push.value = 0; dut.pop.value = 0; dut.wdata.value = 0
    dut.rst_a_n.value = 0; dut.rst_b_n.value = 0
    await ClockCycles(dut.clk_a, 4); await ClockCycles(dut.clk_b, 4)
    dut.rst_a_n.value = 1; dut.rst_b_n.value = 1
    data = [random.randrange(256) for _ in range(n)]
    got = []

    async def writer():
        for x in data:
            while True:
                await FallingEdge(dut.clk_a)
                if int(dut.full.value) == 0:
                    break
            dut.wdata.value = x; dut.push.value = 1
            await FallingEdge(dut.clk_a)
            dut.push.value = 0
            for _ in range(random.randrange(3)):
                await FallingEdge(dut.clk_a)

    async def reader():
        while len(got) < n:
            await FallingEdge(dut.clk_b)
            if int(dut.empty.value) == 0:
                got.append(int(dut.rdata.value)); dut.pop.value = 1
                await FallingEdge(dut.clk_b)
                dut.pop.value = 0
                for _ in range(random.randrange(3)):
                    await FallingEdge(dut.clk_b)

    w = cocotb.start_soon(writer())
    await with_timeout(reader(), 200 * n * max(pa, pb), "ns")
    await w
    assert got == data, f"FIFO order/data mismatch: first diff at {next(i for i,(g,d) in enumerate(zip(got,data)) if g!=d)}"


@cocotb.test()
async def test_fifo_b_slower(dut):
    await run(dut, 10, 17)


@cocotb.test()
async def test_fifo_b_faster(dut):
    await run(dut, 23, 7)
