`timescale 1ns / 100ps
/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   AXIWriteData

    Handles the Write Data interface.
    Backpreasure from the manager will be passed to the SPI interface.
*/

module AXIWriteData #(
    // Width of data bus in bits
    parameter DATA_WIDTH = 32,
    // Width of wstrb (width of data bus in words)
    parameter STRB_WIDTH = (DATA_WIDTH / 8)
) (
    input clk,
    input reset_neg,

    input i_start_write,
    output o_write_data_valid,
    input i_write_memory_ready,
    output [DATA_WIDTH-1:0] o_write_data,
    output [STRB_WIDTH-1:0] o_write_strobe,
    output o_write_last,
    input i_write_transaction_finished,
    output o_finished_data_transfer,

    input                   i_axi_wvalid,
    output                  o_axi_wready,
    input  [DATA_WIDTH-1:0] i_axi_wdata,
    input  [STRB_WIDTH-1:0] i_axi_wstrb,   // data strobe for bitmasking
    input                   i_axi_wlast
);

    reg valid_reg;
    reg valid_nxt;
    reg [DATA_WIDTH-1:0] data_reg;
    reg [DATA_WIDTH-1:0] data_nxt;
    reg [STRB_WIDTH-1:0] strobe_reg;
    reg [STRB_WIDTH-1:0] strobe_nxt;
    reg last_reg;
    reg last_nxt;

    // FSM States
    localparam NUM_STATES = 3;
    localparam INDEX_STATES_MSB = $clog2(NUM_STATES) - 1;
    localparam [INDEX_STATES_MSB:0] STATE_IDLE = 0;
    localparam [INDEX_STATES_MSB:0] STATE_WRITE = 1;
    localparam [INDEX_STATES_MSB:0] STATE_FINISH = 2;

    reg [INDEX_STATES_MSB:0] state_reg;
    reg [INDEX_STATES_MSB:0] state_nxt;


    // module outputs
    assign o_write_data_valid = valid_reg;
    assign o_write_data = data_reg;
    assign o_write_strobe = strobe_reg;
    assign o_write_last = last_reg;

    assign o_axi_wready = (state_reg == STATE_WRITE) && (i_write_memory_ready || ~valid_reg);
    assign o_finished_data_transfer = (state_reg == STATE_FINISH);


    always @(*) begin
        state_nxt  = state_reg;

        // valid and last are reset to 0 after an transaction
        valid_nxt  = 0;
        data_nxt   = data_reg;
        strobe_nxt = strobe_reg;
        last_nxt   = 0;

        case (state_reg)
            STATE_IDLE: begin
                if (i_start_write) state_nxt = STATE_WRITE;
                else state_nxt = STATE_IDLE;
            end

            STATE_WRITE: begin
                state_nxt = STATE_WRITE;
                valid_nxt = valid_reg;
                last_nxt  = last_reg;

                if (o_axi_wready) begin
                    valid_nxt  = i_axi_wvalid;
                    data_nxt   = i_axi_wdata;
                    strobe_nxt = i_axi_wstrb;
                    last_nxt   = i_axi_wlast;
                end

                if (valid_reg && i_write_memory_ready && last_reg) state_nxt = STATE_FINISH;
            end

            STATE_FINISH: begin
                state_nxt = (i_write_transaction_finished) ? STATE_IDLE : STATE_FINISH;
            end

            default: state_nxt = STATE_IDLE;
        endcase

    end


    always @(posedge clk or negedge reset_neg) begin
        if (!reset_neg) begin
            state_reg  <= STATE_IDLE;

            valid_reg  <= 0;
            data_reg   <= 0;
            strobe_reg <= 0;
            last_reg   <= 0;
        end else begin
            state_reg  <= state_nxt;

            valid_reg  <= valid_nxt;
            data_reg   <= data_nxt;
            strobe_reg <= strobe_nxt;
            last_reg   <= last_nxt;
        end
    end

endmodule
