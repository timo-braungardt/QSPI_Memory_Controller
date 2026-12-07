/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   Octal Config Controller

    Module to store and handle the configuration of the memory controller.
    At the moment all config is hardcoded, a AXI-Lite port will be added later (issue #16).
    All time values are in ns
*/

`include "OctalConfigHeader.vh"

module OctalConfigController (
    output [`SMCP_WIDTH-1:0] CONFIGURATION_VECTOR
);

    assign CONFIGURATION_VECTOR[`SMCP_SYS_FREQUENCY]   = 32'd20;
    assign CONFIGURATION_VECTOR[`SMCP_MEM_MAX_SEL_LOW] = 32'd4000;

endmodule
