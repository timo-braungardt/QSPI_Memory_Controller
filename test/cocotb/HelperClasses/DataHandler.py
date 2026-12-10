# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: 2026 Timo Braungardt

# Class:    DataHandler
#
# Handles the data streams with ready/valid signals for read and write.
# Width of the datastream is selectable.

import itertools
import cocotb
from cocotb.triggers import RisingEdge
from cocotb.handle import Immediate
from HelperClasses import DummyData


class DataHandler:
    def __init__(self, interface, data, bus_width = 1):
        self._interface = interface
        self._task = None
        self._data = data
        self._bus_width = bus_width

    async def _run_write(self, byte_mask, pause_pattern=None, timeout_on=None):
        if pause_pattern == None:
            pause_pattern = itertools.cycle([1])    # no pauses

        index = 0
        sent_timeout_signal = False
        is_valid = next(pause_pattern)
        try:
            self._interface.i_write_valid.value = Immediate(is_valid)
            self._interface.i_write_data.value = Immediate(self._data.get_test_number_word(0, width=self._bus_width))
            self._interface.i_write_data_mask.value = Immediate(byte_mask)
            self._interface.i_last.value = Immediate((self._data.num_bytes <= self._bus_width))

            while index < self._data.num_bytes:
                await RisingEdge(self._interface.clk)
                if self._interface.o_write_ready.value == 1:
                    if is_valid:
                        index += self._bus_width

                    is_valid = next(pause_pattern)
                    self._interface.i_write_valid.value = is_valid
                    self._interface.i_write_data.value = self._data.get_test_number_word(
                        index, width=self._bus_width
                    )
                    if index == self._data.num_bytes - self._bus_width:
                        self._interface.i_last.value = True
                
                if timeout_on is not None and index == timeout_on and not sent_timeout_signal:
                    self._interface.timeout.value = True
                    sent_timeout_signal = True
                else:
                    self._interface.timeout.value = False
                

        finally:
            # Clean up the interface when the task is cancelled.
            # This is triggered by the CancelledError exception being raised.
            self._interface.i_write_valid.value = 0
            self._interface.i_write_data.value = 0
            self._interface.i_write_data_mask.value = 0
            self._interface.i_last.value = True
    
    async def _run_read(self, num_bytes, bus_width = 1, pause_pattern=None, timeout_on=None):
        if pause_pattern == None:
            pause_pattern = itertools.cycle([1])    # no pauses

        index = 0
        is_ready = next(pause_pattern)
        self._data._array = []
        try:
            self._interface.i_read_ready.value = is_ready
            print(num_bytes)
            print(self._bus_width)
            self._interface.i_last.value = (num_bytes <= self._bus_width)

            while True:
                await RisingEdge(self._interface.clk)

                # handshake
                if self._interface.o_read_valid.value == 1 and is_ready:
                    index += self._bus_width
                    self._data._array.extend(
                        DummyData.convert_unsigned_to_array(self._interface.o_read_data.value.to_unsigned(), bus_width))
                    if index >= num_bytes - self._bus_width:
                        self._interface.i_last.value = True
                
                is_ready = next(pause_pattern)
                self._interface.i_read_ready.value = is_ready

                if timeout_on is not None and index == timeout_on:
                        self._interface.timeout.value = True
                else:
                    self._interface.timeout.value = False
                

        finally:
            # Clean up the interface when the task is cancelled.
            # This is triggered by the CancelledError exception being raised.
            self._interface.i_read_ready.value = True
            self._interface.i_last.value = True

    def start_write(self, byte_mask=0, pause_pattern=None, timeout_on=None):
        assert self._task is None, "Driver is already running!"
        self._task = cocotb.start_soon(self._run_write(byte_mask, pause_pattern, timeout_on))

    def start_read(self, num_bytes, bus_width=1, pause_pattern=None, timeout_on=None):
        assert self._task is None, "Driver is already running!"
        self._task = cocotb.start_soon(self._run_read(num_bytes, bus_width, pause_pattern, timeout_on))

    def stop(self):
        assert self._task is not None, "Driver is not running!"
        # Cancel the task to stop the Driver's execution.
        self._task.cancel()
        self._task = None
