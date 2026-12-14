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
    input clk,
    input reset_neg,
    output [`SMCP_WIDTH-1:0] CONFIGURATION_VECTOR
);

    reg [31:0] system_clock_frequency;
    reg [31:0] memory_max_select_low;

    assign CONFIGURATION_VECTOR[`SMCP_SYS_FREQUENCY]   = system_clock_frequency;
    assign CONFIGURATION_VECTOR[`SMCP_MEM_MAX_SEL_LOW] = memory_max_select_low;

    always @(posedge clk or negedge reset_neg) begin : control_register
        if (!reset_neg) begin
            system_clock_frequency <= 32'd20;
            memory_max_select_low <= 32'd4000;
        end
    end

endmodule
