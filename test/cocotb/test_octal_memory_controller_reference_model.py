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
from cocotb.clock import Clock
from collections import deque
from cocotbext.axi import AxiBus, AxiMaster, AxiRam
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

    if dut.Memory.bottom.PoweredUp.value == 0:
        await dut.Memory.bottom.PoweredUp.value_change


class ReferenceHelper():
    def __init__(self, dut, ref_size):
        self.axi_master    = AxiMaster(AxiBus.from_prefix(dut, "s_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
        self.axi_reference = AxiMaster(AxiBus.from_prefix(dut, "ref_axi"), dut.clk, dut.reset_neg, reset_active_level=False)
        self.axi_ram       = AxiRam(AxiBus.from_prefix(dut, "ref_axi"), dut.clk, dut.reset_neg, size=ref_size, reset_active_level=False)
    

    def write(self, address, data):
        write_task      = cocotb.start_soon(self.axi_master.write(address, data))
        write_reference = cocotb.start_soon(self.axi_reference.write(address, data))
        return Combine(write_task, write_reference)


    def read(self, address, length):
        read_task = cocotb.start_soon(self.axi_master.read(address, length))
        read_reference = cocotb.start_soon(self.axi_reference.read(address, length))
        return [Combine(read_task, read_reference), read_task, read_reference]


@cocotb.test(timeout_time=200, timeout_unit='us')
async def startup_chip_test(dut):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())
    await reset_model(dut)


@cocotb.test(timeout_time=100, timeout_unit='us')
async def read_write_test(dut):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    memory_model = ReferenceHelper(dut, 2**10)
    await reset_model(dut)

    num_bytes = 128
    addr = 0
    test_data = DummyData(num_bytes)

    # step: write
    write_task = memory_model.write(addr, test_data.get_test_array())
    await write_task

    # step: read
    [read_task, read_dut, read_ref] = memory_model.read(addr, test_data.num_bytes)
    await read_task

    # check
    data_dut = read_dut.result()
    data_ref = read_ref.result()
    assert list(data_dut.data) == test_data.get_test_array()
    assert list(data_dut.data) == list(data_ref.data)


@cocotb.test(timeout_time=100, timeout_unit='us')
async def read_write_multiple_test(dut):
    c = Clock(dut.clk, 20, "ns")
    cocotb.start_soon(c.start())

    await Timer(50, unit="ns")
    memory_model = ReferenceHelper(dut, 2**10)
    await reset_model(dut)

    for i in range(5):
        num_bytes = 4
        addr = 0
        test_data = DummyData(num_bytes)

        # step: write
        write_task = memory_model.write(addr, test_data.get_test_array())
        await write_task

        # step: read
        [read_task, read_dut, read_ref] = memory_model.read(addr, test_data.num_bytes)
        await read_task

        # check
        data_dut = read_dut.result()
        data_ref = read_ref.result()
        assert list(data_dut.data) == test_data.get_test_array(), "check spi against test data"
        assert list(data_dut.data) == list(data_ref.data), "check spi against reference"


def test_octal_memory_controller_reference_model(wave=False):
    """
    Test against a reference model of the full AXI to OSPI memory controller.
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
        proj_path / "../../src/AXIInterface/AXIArbiter.v",
        proj_path / "../../src/AXIInterface/AXIInterface.v",
        proj_path / "../../src/AXIInterface/AXIWriteRequest.v",
        proj_path / "../../src/AXIInterface/AXIWriteData.v",
        proj_path / "../../src/AXIInterface/AXIWriteResponse.v",
        proj_path / "../../src/AXIInterface/AXIReadRequest.v",
        proj_path / "../../src/AXIInterface/AXIReadData.v",
        proj_path / "../../src/ResetSynchronizer.v",
        proj_path / "../../test/cocotb_wrapper/Octal_Memory_Controller_reference_wrapper.v",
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
        hdl_toplevel="Octal_Memory_Controller_reference_wrapper",
        always=True,
        waves=True,
        parameters=parameters,
    )
    runner.test(
        hdl_toplevel="Octal_Memory_Controller_reference_wrapper",
        test_module="test_octal_memory_controller_reference_model",
        parameters=parameters,
        gui=wave,
        pre_cmd=["source ../parameter_octal_memory_controller_reference_model.tcl"],
        extra_env=extra_env,
    )


if __name__ == "__main__":
    test_octal_memory_controller_reference_model(True)
