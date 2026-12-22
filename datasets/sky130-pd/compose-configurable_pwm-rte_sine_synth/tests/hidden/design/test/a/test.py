
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, Timer

CLK_PERIOD = 100
PWM_COUNTS = 256

# Register addresses
CONTROL = 0
DIVIDER = 1
DUTY_A = 2
DUTY_B = 3
DUTY_C = 4
PHASE_A = 5
PHASE_B = 6
PHASE_C = 7
DEAD_TIME = 8

# Operating modes
DISABLE = 0x00
STANDARD = 0x01
PHASE_SHIFT = 0x03
COMPLEMENTARY = 0x05
DEADTIME_MODE = 0x07


async def tick(dut, cycles=1):
    for _ in range(cycles):
        await RisingEdge(dut.clk)
        await Timer(20, unit="ns")


def output(dut):
    return int(dut.uo_out.value)


def bit(value, index):
    return (value >> index) & 1


async def write_reg(dut, addr, data):
    await FallingEdge(dut.clk)

    dut.ui_in.value = data & 0xFF
    dut.uio_in.value = 0x10 | (addr & 0x0F)

    await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)

    dut.uio_in.value = 0

    await tick(dut)


async def disable(dut):
    await write_reg(dut, CONTROL, DISABLE)
    await tick(dut, 4)


async def configure(dut, mode, divider=0,
                    duties=(128, 128, 128),
                    phases=(0, 85, 171),
                    deadtime=20):

    await disable(dut)

    await write_reg(dut, DIVIDER, divider)

    await write_reg(dut, DUTY_A, duties[0])
    await write_reg(dut, DUTY_B, duties[1])
    await write_reg(dut, DUTY_C, duties[2])

    await write_reg(dut, PHASE_A, phases[0])
    await write_reg(dut, PHASE_B, phases[1])
    await write_reg(dut, PHASE_C, phases[2])

    await write_reg(dut, DEAD_TIME, deadtime)

    await write_reg(dut, CONTROL, mode)

    # Allow the configuration and PWM outputs to settle
    await tick(dut, 256 * (divider + 1) + 4)


async def capture(dut, cycles):
    samples = []

    for _ in range(cycles):
        await tick(dut)
        samples.append(output(dut))

    return samples


def rising_edges(samples, pin):
    return [
        i for i in range(1, len(samples))
        if bit(samples[i - 1], pin) == 0
        and bit(samples[i], pin) == 1
    ]


def falling_edges(samples, pin):
    return [
        i for i in range(1, len(samples))
        if bit(samples[i - 1], pin) == 1
        and bit(samples[i], pin) == 0
    ]


def high_count(samples, pin):
    return sum(bit(value, pin) for value in samples)


@cocotb.test()
async def test_configurable_pwm(dut):

    passed = 0

    def check(condition, message):
        nonlocal passed
        assert condition, message
        passed += 1
        dut._log.info("PASS %d: %s", passed, message)

    # -----------------------------------------
    # INITIALIZATION
    # -----------------------------------------

    dut.clk.value = 0
    dut.rst_n.value = 0
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0

    cocotb.start_soon(
        Clock(dut.clk, CLK_PERIOD, unit="ns").start()
    )

    await tick(dut, 5)

    # TEST 1: Reset
    check(
        output(dut) == 0
        and int(dut.uio_out.value) == 0
        and int(dut.uio_oe.value) == 0,
        "Reset and bidirectional pin configuration"
    )

    await FallingEdge(dut.clk)
    dut.rst_n.value = 1
    await tick(dut, 5)

    # -----------------------------------------
    # STANDARD PWM MODE
    # -----------------------------------------

    await configure(
        dut,
        STANDARD,
        divider=0,
        duties=(64, 128, 192)
    )

    samples = await capture(dut, 768)

    edges = rising_edges(samples, 0)

    # TEST 2: PWM frequency
    check(
        len(edges) >= 2
        and edges[1] - edges[0] == 256,
        "PWM frequency = 39.0625 kHz"
    )

    period = samples[:256]

    # TEST 3: Channel A duty
    check(
        high_count(period, 0) == 64,
        "Channel A duty = 25 percent"
    )

    # TEST 4: Channel B duty
    check(
        high_count(period, 2) == 128,
        "Channel B duty = 50 percent"
    )

    # TEST 5: Channel C duty
    check(
        high_count(period, 4) == 192,
        "Channel C duty = 75 percent"
    )

    # -----------------------------------------
    # PHASE SHIFT MODE
    # -----------------------------------------

    await configure(
        dut,
        PHASE_SHIFT,
        duties=(128, 128, 128),
        phases=(0, 85, 171)
    )

    samples = await capture(dut, 768)

    edge_a = rising_edges(samples, 0)
    edge_b = rising_edges(samples, 2)
    edge_c = rising_edges(samples, 4)

    assert edge_a and edge_b and edge_c, \
        "Missing PWM phase edges"

    offset_b = (edge_b[0] - edge_a[0]) % 256
    offset_c = (edge_c[0] - edge_a[0]) % 256

    # TEST 6: Programmable phase shift
    check(
        offset_b == 85 and offset_c == 171,
        "Phase offsets = 85 and 171 cycles"
    )

    # -----------------------------------------
    # COMPLEMENTARY PWM MODE
    # -----------------------------------------

    await configure(
        dut,
        COMPLEMENTARY,
        duties=(128, 128, 128)
    )

    samples = await capture(dut, 512)

    # TEST 7: Complementary outputs
    check(
        all(
            bit(v, 0) != bit(v, 1)
            and bit(v, 2) != bit(v, 3)
            and bit(v, 4) != bit(v, 5)
            for v in samples
        ),
        "Complementary PWM outputs"
    )

    # -----------------------------------------
    # DEAD-TIME MODE
    # -----------------------------------------

    await configure(
        dut,
        DEADTIME_MODE,
        duties=(128, 128, 128),
        deadtime=20
    )

    samples = await capture(dut, 768)

    falls_a = falling_edges(samples, 0)
    rises_an = rising_edges(samples, 1)

    delays = [
        r - f
        for f in falls_a
        for r in rises_an
        if 0 < r - f < 128
    ]

    # TEST 8: Dead time
    check(
        len(delays) > 0
        and all(delay == 20 for delay in delays),
        "Dead time = 20 cycles = 2000 ns"
    )

    # Save samples for non-overlap test
    deadtime_samples = samples.copy()

    # -----------------------------------------
    # FREQUENCY DIVIDER
    # -----------------------------------------

    await configure(
        dut,
        STANDARD,
        divider=3,
        duties=(128, 128, 128)
    )

    samples = await capture(dut, 3072)

    edges = rising_edges(samples, 0)

    # TEST 9: Divided frequency
    check(
        len(edges) >= 2
        and edges[1] - edges[0] == 1024,
        "Divided PWM frequency = 9.765625 kHz"
    )

    # -----------------------------------------
    # ZERO DUTY CYCLE
    # -----------------------------------------

    await configure(
        dut,
        STANDARD,
        duties=(0, 0, 0)
    )

    samples = await capture(dut, 256)

    # TEST 10: Zero duty
    check(
        all((v & 0x3F) == 0 for v in samples),
        "Zero duty cycle"
    )

    # -----------------------------------------
    # MAXIMUM DUTY CYCLE
    # -----------------------------------------

    await configure(
        dut,
        STANDARD,
        duties=(255, 255, 255)
    )

    samples = await capture(dut, 256)

    # TEST 11: Maximum duty
    check(
        high_count(samples, 0) == 255
        and high_count(samples, 2) == 255
        and high_count(samples, 4) == 255,
        "Maximum duty = 255/256"
    )

    # -----------------------------------------
    # REGISTER WRITE PROTECTION
    # -----------------------------------------

    await configure(
        dut,
        STANDARD,
        duties=(64, 128, 192)
    )

    # Attempt to modify registers while enabled
    await write_reg(dut, DUTY_A, 200)
    await write_reg(dut, DIVIDER, 3)

    samples = await capture(dut, 768)

    edges = rising_edges(samples, 0)

    # TEST 12: Write protection
    check(
        high_count(samples[:256], 0) == 64
        and len(edges) >= 2
        and edges[1] - edges[0] == 256,
        "Register write protection"
    )

    # -----------------------------------------
    # DEAD-TIME NON-OVERLAP
    # -----------------------------------------

    # TEST 13: No simultaneous HIGH outputs
    check(
        all(
            not (bit(v, 0) and bit(v, 1))
            and not (bit(v, 2) and bit(v, 3))
            and not (bit(v, 4) and bit(v, 5))
            for v in deadtime_samples
        ),
        "Dead-time non-overlap on all channels"
    )

    # -----------------------------------------
    # GENERATOR DISABLE
    # -----------------------------------------

    await disable(dut)

    samples = await capture(dut, 16)

    # TEST 14: Generator disable
    check(
        all(v == 0 for v in samples),
        "Generator disable"
    )

    # -----------------------------------------
    # TINY TAPEOUT PROJECT DISABLE
    # -----------------------------------------

    await configure(dut, COMPLEMENTARY)

    await FallingEdge(dut.clk)
    dut.ena.value = 0

    await tick(dut, 4)

    # TEST 15: Project disable
    check(
        output(dut) == 0,
        "Tiny Tapeout project disable"
    )

    # -----------------------------------------
    # RESET DURING OPERATION
    # -----------------------------------------

    await FallingEdge(dut.clk)
    dut.ena.value = 1

    await configure(dut, DEADTIME_MODE)

    await FallingEdge(dut.clk)
    dut.rst_n.value = 0

    await tick(dut, 4)

    # TEST 16: Reset during operation
    check(
        output(dut) == 0,
        "Reset during operation"
    )

    # -----------------------------------------
    # FINAL REPORT
    # -----------------------------------------

    dut._log.info("--------------------------------")
    dut._log.info("TOTAL TESTS PASSED = %d", passed)
    dut._log.info("ALL PWM VERIFICATION CHECKS PASSED")
    dut._log.info("--------------------------------")

    assert passed == 16
