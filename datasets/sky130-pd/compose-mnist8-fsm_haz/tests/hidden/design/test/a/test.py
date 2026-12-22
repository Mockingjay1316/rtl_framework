# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0
# Test for tt_um_mnist8: sends 8x8 MNIST test images (1 bit/pixel) and checks the predicted digit.
# Expected digits come from the integer model in Python (same integer weights as the hardware).

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

SEG = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F]

# (64-bit image with pixel 0 as the MSB, expected prediction)
VECTORS = [
    (0x00003e0404081810, 7),
    (0x1828081030203f00, 2),
    (0x0004080808101000, 1),
    (0x00183c26262c3800, 0),
    (0x00002224243c0400, 4),
    (0x0004080808101010, 1),
    (0x0022227c0c080808, 4),
    (0x001038283c040202, 9),
    (0x000f2040781c1c00, 4),
    (0x00003e263c181030, 9),
    (0x003e222242423c10, 0),
    (0x1020262e323e3c00, 2)
]


async def pulse(dut, bit):
    ui = int(dut.ui_in.value) & ~0x7
    dut.ui_in.value = ui | bit
    await ClockCycles(dut.clk, 3)
    dut.ui_in.value = ui | bit | 0x2      # STROBE high
    await ClockCycles(dut.clk, 3)
    dut.ui_in.value = ui | bit            # STROBE low
    await ClockCycles(dut.clk, 3)


@cocotb.test()
async def test_project(dut):
    clock = Clock(dut.clk, 100, unit="ns")   # 10 MHz
    cocotb.start_soon(clock.start())

    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 5)

    for n, (img, expected) in enumerate(VECTORS):
        for k in range(63, -1, -1):
            await pulse(dut, (img >> k) & 1)
        dut.ui_in.value = 0x4                  # GO
        await ClockCycles(dut.clk, 4)
        dut.ui_in.value = 0
        for _ in range(2000):
            await ClockCycles(dut.clk, 1)
            if int(dut.uio_out.value) & 0x20:  # done
                break
        uio = int(dut.uio_out.value)
        uo = int(dut.uo_out.value)
        assert uio & 0x20, f"image {n}: done never went high"
        digit = uio & 0xF
        dut._log.info(f"image {n}: predicted {digit}, expected {expected}")
        assert digit == expected, f"image {n}: got {digit}, expected {expected}"
        assert uo == (0x80 | SEG[digit]), f"image {n}: 7-segment output {uo:#04x} wrong"
