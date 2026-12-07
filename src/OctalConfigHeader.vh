/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   Octal Config Header

    Index of the config bits inside the config vector.
*/


`ifndef _spi_memory_controller_parameters_
`define _spi_memory_controller_parameters_

`define SMCP_WIDTH 64

`define SMCP_SYS_FREQUENCY 31: 0
`define SMCP_MEM_MAX_SEL_LOW 63:32

`endif
