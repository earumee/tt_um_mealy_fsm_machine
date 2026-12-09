# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge

NORMAL_INT = 78
HOT_INT = 39

def uo_bit(dut, i):
    """Return bit i of uo_out as '0', '1', 'x' or 'z' without crashing on X."""
    return str(dut.uo_out.value)[-1 - i]


async def next_refresh(dut, limit=200):
    """Wait for the next pre_cmd pulse; return the number of cycles it took."""
    for n in range(1, limit + 1):
        await FallingEdge(dut.clk)
        if uo_bit(dut, 0) == "1":
            return n
    raise AssertionError("no refresh seen")


@cocotb.test()
async def test_refresh_intervals(dut):
    clock = Clock(dut.clk, 100, units="ns")  # 10 MHz
    cocotb.start_soon(clock.start())

    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1

    # Normal temperature
    await next_refresh(dut)
    for _ in range(3):
        n = await next_refresh(dut)
        dut._log.info(f"normal: interval = {n}")
        assert n == NORMAL_INT

    # Hot: skip the interval that was already loaded, then expect half
    dut.ui_in.value = 0b01
    await next_refresh(dut)
    for _ in range(3):
        n = await next_refresh(dut)
        dut._log.info(f"hot: interval = {n}")
        assert n == HOT_INT

    # ref_cmd follows pre_cmd one cycle later
    await next_refresh(dut)
    await FallingEdge(dut.clk)
    assert int(dut.uo_out.value) & 0x2, "ref_cmd did not follow pre_cmd"

    # Busy at expiry: refresh is delayed, not skipped
    await ClockCycles(dut.clk, HOT_INT - 5)
    dut.ui_in.value = 0b11
    await ClockCycles(dut.clk, 10)
    assert not (int(dut.uo_out.value) & 0x1), "refresh issued while busy"
    dut.ui_in.value = 0b01
    n = await next_refresh(dut, limit=5)
    dut._log.info(f"busy released: refresh after {n} cycle(s)")

    # Cooled down: back to the normal interval
    dut.ui_in.value = 0
    await next_refresh(dut)
    n = await next_refresh(dut)
    dut._log.info(f"cooled: interval = {n}")
    assert n == NORMAL_INT

