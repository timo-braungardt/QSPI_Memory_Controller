# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: 2026 Timo Braungardt

import os
import logging
from pathlib import Path
import random
import itertools
import pytest
import cocotb
from cocotb_tools.runner import get_runner
from cocotb.triggers import Timer, First, Combine, ClockCycles, RisingEdge, FallingEdge
from cocotb.handle import Immediate
from cocotb.clock import Clock
from collections import deque
from cocotbext.axi import AxiBus, AxiMaster, AxiRam
from cocotbext.spi import SpiBus
from HelperClasses import DummyData, MemoryModelHelper
from unittest import SkipTest


async def setup_test(dut):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    dut.reset_neg.value = False
    dut.i_spi_ready.value = True
    dut.i_read_pending.value = False
    dut.i_read_finish_pulse.value = False
    dut.i_write_pending.value = False
    dut.i_write_finish_pulse.value = False

    await Timer(40, unit="ns")
    dut.reset_neg.value = True
    await Timer(30, unit="ns")


async def pulse_signal(signal, clock):
    signal.value = True
    await RisingEdge(clock)
    signal.value = False


@cocotb.test(timeout_time=100, timeout_unit='us')
async def read_test(dut):
    await setup_test(dut)
    
    assert dut.o_read_start_pulse.value == False
    assert dut.o_write_start_pulse.value == False

    await FallingEdge(dut.clk)
    dut.i_read_pending.value = True

    # check at the falling edge, what happened after the positive edge
    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == True
    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == False

    await Timer(100, unit="ns")
    dut.i_read_pending.value = False
    await pulse_signal(dut.i_read_finish_pulse, dut.clk)
    await FallingEdge(dut.clk)

    assert dut.state_reg.value == 0


@cocotb.test(timeout_time=100, timeout_unit='us')
async def write_test(dut):
    await setup_test(dut)
    
    assert dut.o_read_start_pulse.value == False
    assert dut.o_write_start_pulse.value == False

    await FallingEdge(dut.clk)
    dut.i_write_pending.value = True

    await FallingEdge(dut.clk)
    assert dut.o_write_start_pulse.value == True
    await FallingEdge(dut.clk)
    assert dut.o_write_start_pulse.value == False

    await Timer(100, unit="ns")
    dut.i_write_pending.value = False
    await pulse_signal(dut.i_write_finish_pulse, dut.clk)
    await FallingEdge(dut.clk)

    assert dut.state_reg.value == 0


@cocotb.test(timeout_time=100, timeout_unit='us')
async def read_write_test(dut):
    await setup_test(dut)
    
    assert dut.o_read_start_pulse.value == False
    assert dut.o_write_start_pulse.value == False

    await FallingEdge(dut.clk)
    dut.i_read_pending.value = True
    dut.i_write_pending.value = True

    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == True
    assert dut.o_write_start_pulse.value == False
    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == False
    assert dut.o_write_start_pulse.value == False

    await Timer(100, unit="ns")
    dut.i_read_pending.value = False
    dut.i_write_pending.value = True
    await pulse_signal(dut.i_read_finish_pulse, dut.clk)
    await FallingEdge(dut.clk)

    assert dut.state_reg.value == 0

    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == False
    assert dut.o_write_start_pulse.value == True
    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == False
    assert dut.o_write_start_pulse.value == False

    await Timer(100, unit="ns")
    dut.i_write_pending.value = False
    await pulse_signal(dut.i_write_finish_pulse, dut.clk)
    await FallingEdge(dut.clk)

    assert dut.state_reg.value == 0


@cocotb.test(timeout_time=100, timeout_unit='us')
async def busy_start_delay_test(dut):
    await setup_test(dut)
    
    assert dut.o_read_start_pulse.value == False
    assert dut.o_write_start_pulse.value == False
    dut.i_spi_ready.value = False

    await FallingEdge(dut.clk)
    dut.i_read_pending.value = True

    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == False
    dut.i_spi_ready.value = True
    
    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == True
    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == False

    # check if busy while running does not change anything
    dut.i_spi_ready.value = False
    await FallingEdge(dut.clk)
    assert dut.state_reg.value == 1
    
    await Timer(100, unit="ns")
    # start next transaction which should be delayed due to busy
    dut.i_read_pending.value = True
    await pulse_signal(dut.i_read_finish_pulse, dut.clk)

    await FallingEdge(dut.clk)
    await FallingEdge(dut.clk)
    await FallingEdge(dut.clk)

    # check still idle, since spi is busy
    assert dut.state_reg.value == 0

    # release the delay, check if it starts
    dut.i_spi_ready.value = True

    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == True
    await FallingEdge(dut.clk)
    assert dut.o_read_start_pulse.value == False


def test_axi_arbiter():
    """
    Test of the arbiter for the AXI interface
    """

    proj_path = Path(__file__).resolve().parent
    sources = [
        proj_path / "../../src/AXIInterface/AXIArbiter.v",
    ]

    sim = os.getenv("SIM", "icarus")
    runner = get_runner(sim)

    runner.build(
        sources=sources,
        hdl_toplevel="AXIArbiter",
        always=True,
        waves=True,
    )
    runner.test(
        hdl_toplevel="AXIArbiter",
        test_module="test_axi_arbiter",
        waves=True,
    )


if __name__ == "__main__":
    test_axi_arbiter()
