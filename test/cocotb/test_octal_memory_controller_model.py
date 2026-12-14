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
from cocotb.triggers import Timer, First, ClockCycles, RisingEdge, FallingEdge
from cocotb.clock import Clock
from collections import deque
from cocotbext.axi import AxiBus, AxiMaster
from cocotbext.spi import SpiBus
from HelperClasses import DummyData, MemoryModelHelper
from unittest import SkipTest

DATA_WIDTH = int(os.environ.get("PARAM_DATA_WIDTH", 32))
NUM_BYTES = DATA_WIDTH // 8

T_rwr = Timer(35, unit="ns")  # read-write recovery time from the datasheet
# to wait after one transaction this much is pesimistic, we can already issue 4 cycles of the next command


async def reset_model(dut):
    dut.test_number.value = dut.test_number.value + 1
    dut.reset_neg.value = 0
    await Timer(200, unit="ns")  # t_RP
    dut.reset_neg.value = 1
    await Timer(200, unit="ns")  # t_RH

    # reset timing violation register
    dut.Memory.top.Viol.value = 0
    dut.Memory.bottom.Viol.value = 0

    if dut.Memory.bottom.PoweredUp.value == 0:
        await dut.Memory.bottom.PoweredUp.value_change


async def wait_for_idle(dut):
    timeout = Timer(100, unit="us")
    trigger = await First(RisingEdge(dut.chip_select_neg), timeout)
    assert trigger != timeout


@cocotb.test()
@cocotb.parametrize(params=[(4, 0x0100), (16, 0x0200), (128, 0x0300), (256, 0x1000),(512, 0x1100)])
async def write_alligned_test(dut, params):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    num_bytes, addr = params
    test_data = DummyData(num_bytes)

    timeout = Timer(200, unit="us")
    write_task = cocotb.start_soon(axi_master.write(addr, test_data.get_test_array()))
    trigger = await First(write_task, timeout)
    assert trigger != timeout
    if dut.Controller.spi_busy.value == True:
        await FallingEdge(dut.Controller.spi_busy)

    await T_rwr
    
    memory_data = MemoryModelHelper.get_memory_s70kl1283(dut.Memory, addr, test_data.num_bytes)
    assert memory_data == test_data.get_test_array()
    assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


@cocotb.test(timeout_time=50, timeout_unit='us')
@cocotb.parametrize(params=[(4, 0x0108), (16, 0x0220), (128, 0x0500)])
async def read_alligned_test(dut, params):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    num_bytes, addr = params
    test_data = DummyData(num_bytes)

    MemoryModelHelper.set_memory_s70kl1283(dut.Memory, addr, test_data.get_test_array())

    read_task = cocotb.start_soon(axi_master.read(addr, test_data.num_bytes))
    await read_task

    if dut.Controller.spi_busy.value == True:
        await FallingEdge(dut.Controller.spi_busy)
        
    data = read_task.result()
    assert list(data.data) == test_data.get_test_array()
    assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


@cocotb.test(timeout_time=50, timeout_unit='us')
@cocotb.parametrize(params=[(3, 0x0180), (15, 0x0280)])
async def readwrite_unalligned_test(dut, params):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    num_bytes, addr = params
    test_data = DummyData(num_bytes)

    # step: write
    write_task = cocotb.start_soon(axi_master.write(addr, test_data.get_test_array()))
    await write_task

    if dut.Controller.spi_busy.value == True:
        await FallingEdge(dut.Controller.spi_busy)

    await T_rwr

    # step: read
    read_task = cocotb.start_soon(axi_master.read(addr, test_data.num_bytes))
    await read_task
    if dut.Controller.spi_busy.value == True:
        await FallingEdge(dut.Controller.spi_busy)

    data = read_task.result()
    assert list(data.data) == test_data.get_test_array()
    assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


@cocotb.test()
async def write_length_test(dut):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    num_bytes = 4 
    addr = 0x0008
    test_data = DummyData(num_bytes)

    # step: write
    timeout = Timer(100, unit="us")
    write_task = cocotb.start_soon(axi_master.write(addr, test_data.get_test_array()))
    trigger = await First(write_task, timeout)
    assert trigger != timeout
    if dut.Controller.spi_busy.value == True:
        await FallingEdge(dut.Controller.spi_busy)
    await T_rwr

    memory_data = MemoryModelHelper.get_memory_s70kl1283(dut.Memory, addr, test_data.num_bytes)
    assert memory_data == test_data.get_test_array()

    memory_data = MemoryModelHelper.get_memory_s70kl1283(dut.Memory, addr -2, 4)
    assert memory_data == [0xff] *4

    memory_data = MemoryModelHelper.get_memory_s70kl1283(dut.Memory, addr +2, 4)
    assert memory_data == [0xff] *4
    assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


@cocotb.test()
async def write_byte_masking(dut):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    addr = 0x0010
    
    MemoryModelHelper.set_memory_s70kl1283(dut.Memory, addr, [0]*4)

    await axi_master.write(addr+1, b'\xAA\xBB')   # WSTRB = 0b0110
    if dut.Controller.spi_busy.value == True:
        await FallingEdge(dut.Controller.spi_busy)
    await T_rwr
    
    await axi_master.write(addr+3, b'\xCC')       # WSTRB = 0b1000
    if dut.Controller.spi_busy.value == True:
        await FallingEdge(dut.Controller.spi_busy)
    await T_rwr
    
    memory_data = MemoryModelHelper.get_memory_s70kl1283(dut.Memory, addr, 8)
    assert memory_data[0] == 0
    assert memory_data[1] == 0xAA
    assert memory_data[2] == 0xBB
    assert memory_data[3] == 0xCC
    assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


@cocotb.test()
@cocotb.parametrize(params=[(128, 0x0300)])
async def write_idle_cycles_test(dut, params):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    num_bytes, addr = params
    test_data = DummyData(num_bytes)
    pause_pattern = itertools.cycle([1, 1, 1, 1, 0])

    axi_master.write_if.w_channel.set_pause_generator(pause_pattern)

    timeout = Timer(200, unit="us")
    write_task = cocotb.start_soon(axi_master.write(addr, test_data.get_test_array()))
    trigger = await First(write_task, timeout)
    assert trigger != timeout
    if dut.Controller.spi_busy.value == True:
        await FallingEdge(dut.Controller.spi_busy)

    await T_rwr

    test_array = test_data.get_test_array()
    
    memory_data = MemoryModelHelper.get_memory_s70kl1283(dut.Memory, addr, num_bytes)
    assert memory_data == test_array
    assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


@cocotb.test(timeout_time=50, timeout_unit='us')
@cocotb.parametrize(params=[(128, 0x0500)])
async def read_idle_cycles_test(dut, params):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    num_bytes, addr = params
    test_data = DummyData(num_bytes)
    pause_pattern = itertools.cycle([1, 1, 1, 1, 0])

    axi_master.read_if.r_channel.set_pause_generator(pause_pattern)

    MemoryModelHelper.reset_memory_s70kl1283(dut.Memory, addr-2, num_bytes+4)
    MemoryModelHelper.set_memory_s70kl1283(dut.Memory, addr, test_data.get_test_array())

    read_task = cocotb.start_soon(axi_master.read(addr, num_bytes))
    await read_task

    if dut.Controller.spi_busy.value == True:
        await FallingEdge(dut.Controller.spi_busy)

    data = read_task.result()
    assert list(data.data) == test_data.get_test_array()
    assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


@cocotb.test()
@cocotb.parametrize(params=[(4, 0x0100), (16, 0x0200)])
async def write_multiple_test(dut, params):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    num_bytes, addr = params
    for i in range(5):
        test_data = DummyData(num_bytes)

        timeout = Timer(200, unit="us")
        write_task = cocotb.start_soon(axi_master.write(addr, test_data.get_test_array()))
        trigger = await First(write_task, timeout)
        assert trigger != timeout
        if dut.Controller.spi_busy.value == True:
            await FallingEdge(dut.Controller.spi_busy)

        await T_rwr
        
        memory_data = MemoryModelHelper.get_memory_s70kl1283(dut.Memory, addr, test_data.num_bytes)
        assert memory_data == test_data.get_test_array()
        assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


@cocotb.test(timeout_time=50, timeout_unit='us')
@cocotb.parametrize(params=[(4, 0x0108), (16, 0x0220)])
async def read_multiple_test(dut, params):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    num_bytes, addr = params
    for i in range(5):
        test_data = DummyData(num_bytes)

        MemoryModelHelper.set_memory_s70kl1283(dut.Memory, addr, test_data.get_test_array())

        read_task = cocotb.start_soon(axi_master.read(addr, test_data.num_bytes))
        await read_task

        if dut.Controller.spi_busy.value == True:
            await FallingEdge(dut.Controller.spi_busy)
            
        data = read_task.result()
        assert list(data.data) == test_data.get_test_array()
        assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


@cocotb.test(timeout_time=50, timeout_unit='us')
@cocotb.parametrize(params=[(4, 0x0500)])
async def read_long_idle_test(dut, params):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    num_bytes, addr = params
    test_data = DummyData(num_bytes)

    pause = [1] * 60
    pause.extend([0, 0, 0, 0])

    axi_master.read_if.r_channel.set_pause_generator(itertools.cycle(pause))

    MemoryModelHelper.reset_memory_s70kl1283(dut.Memory, addr-2, num_bytes+4)
    MemoryModelHelper.set_memory_s70kl1283(dut.Memory, addr, test_data.get_test_array())

    read_task = cocotb.start_soon(axi_master.read(addr, num_bytes))
    await read_task

    data = read_task.result()
    assert list(data.data) == test_data.get_test_array()
    
    await ClockCycles(dut.clk, 3)
    assert dut.Controller.AXI_Interface.AXIArbiterInstance.state_reg.value == 0
    assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


@cocotb.test(timeout_time=50, timeout_unit='us')
@cocotb.parametrize(params=[(4, 0x0500), (16, 0x0500)])
async def write_long_idle_test(dut, params):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    axi_master = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
    await reset_model(dut)

    num_bytes, addr = params
    test_data = DummyData(num_bytes)

    MemoryModelHelper.reset_memory_s70kl1283(dut.Memory, addr-2, num_bytes+4)

    pause = [1] * 60
    pause.extend([0] * 10)

    axi_master.write_if.w_channel.set_pause_generator(pause)

    write_task = cocotb.start_soon(axi_master.write(addr, test_data.get_test_array()))
    await write_task

    await T_rwr

    await ClockCycles(dut.clk, 10)

    test_array = test_data.get_test_array()
    
    memory_data = MemoryModelHelper.get_memory_s70kl1283(dut.Memory, addr, num_bytes)
    assert memory_data == test_array
    assert not MemoryModelHelper.get_violation_s70kl1283(dut.Memory)


def test_octal_memory_controller_model(wave=False):
    """
    Integration test of all modules in memory controller.
    """

    required_file = Path(
        "../../test/memory_models/infineon-verilog-model-for-octal-spi-interface-simulationmodels-en-09018a90808f2609/002-30135/s70kl1283_00.v"
    )
    if not required_file.exists():
        raise SkipTest(f"Simulation Model for S70KL1283 not found!")

    proj_path = Path(__file__).resolve().parent
    sources = [
        proj_path / "../../src/OctalSPIController.v",
        proj_path / "../../src/OctalSPITransmitter.v",
        proj_path / "../../src/OctalMemoryController.v",
        proj_path / "../../src/OctalConfigController.v",
        proj_path / "../../src/AXIInterface/AXIArbiter.v",
        proj_path / "../../src/AXIInterface/AXIInterface.v",
        proj_path / "../../src/AXIInterface/AXIWriteRequest.v",
        proj_path / "../../src/AXIInterface/AXIWriteData.v",
        proj_path / "../../src/AXIInterface/AXIWriteResponse.v",
        proj_path / "../../src/AXIInterface/AXIReadRequest.v",
        proj_path / "../../src/AXIInterface/AXIReadData.v",
        proj_path / "../../src/ResetSynchronizer.v",
        proj_path / "../../test/cocotb_wrapper/Octal_Memory_Controller_wrapper.v",
        proj_path / required_file,
    ]

    parameters = {}
    parameters["DATA_WIDTH"] = 32
    parameters["ADDR_WIDTH"] = 32
    extra_env = {f"PARAM_{k}": str(v) for k, v in parameters.items()}

    sim = os.getenv("SIM", "questa")
    try:
        runner = get_runner(sim)
    except SystemExit:
        raise SkipTest(f"Simulator {sim} not found!")

    runner.build(
        sources=sources,
        hdl_toplevel="Octal_Memory_Controller_wrapper",
        always=True,
        waves=True,
        parameters=parameters,
    )
    runner.test(
        hdl_toplevel="Octal_Memory_Controller_wrapper",
        test_module="test_octal_memory_controller_model",
        parameters=parameters,
        gui=wave,
        pre_cmd=["source ../parameter_octal_memory_controller_model.tcl"],
        extra_env=extra_env,
    )


if __name__ == "__main__":
    test_octal_memory_controller_model(True)
