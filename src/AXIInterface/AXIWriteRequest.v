`timescale 1ns / 100ps
/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   AXIWriteRequest

    Handles the Write Data Request interface
    Will always accept a write request, unless currently a write is in progress.
*/

module AXIWriteRequest #(
    // Width of address bus in bits
    parameter ADDR_WIDTH = 32,
    // Width of ID signal
    parameter ID_WIDTH   = 8
) (
    input clk,
    input reset_neg,

    output                  o_write_request_valid,
    input                   i_write_transaction_finished,
    output [  ID_WIDTH-1:0] o_write_id,
    output [ADDR_WIDTH-1:0] o_write_address,
    output [           7:0] o_write_length,
    output [           2:0] o_write_size,

    input                   i_axi_awvalid,
    output                  o_axi_awready,
    input  [  ID_WIDTH-1:0] i_axi_awid,
    input  [ADDR_WIDTH-1:0] i_axi_awaddr,
    input  [           7:0] i_axi_awlen,  // length of the transaction in words
    input  [           2:0] i_axi_awsize,  // number of bytes per transfer (1, 2, 4, 8, 16, 32, 64, 128)
    input  [           1:0] i_axi_awburst,
    input                   i_axi_awlock,
    input  [           3:0] i_axi_awcache,
    input  [           2:0] i_axi_awprot
);

    reg [  ID_WIDTH-1:0] id_reg;
    reg [  ID_WIDTH-1:0] id_nxt;
    reg [ADDR_WIDTH-1:0] address_reg;
    reg [ADDR_WIDTH-1:0] address_nxt;
    reg [           7:0] length_reg;
    reg [           7:0] length_nxt;
    reg [           2:0] size_reg;
    reg [           2:0] size_nxt;

    // FSM States
    localparam NUM_STATES = 2;
    localparam INDEX_STATES_MSB = $clog2(NUM_STATES) - 1;
    localparam [INDEX_STATES_MSB:0] STATE_READY = 0;
    localparam [INDEX_STATES_MSB:0] STATE_WAIT_FOR_END = 1;

    reg [INDEX_STATES_MSB:0] state_reg;
    reg [INDEX_STATES_MSB:0] state_nxt;


    // module outputs
    assign o_write_id = id_reg;
    assign o_write_address = address_reg;
    assign o_write_length = length_reg;
    assign o_write_size = size_reg;

    assign o_axi_awready = (state_reg == STATE_READY);
    assign o_write_request_valid = (state_reg == STATE_WAIT_FOR_END);




    always @(*) begin
        state_nxt = state_reg;

        id_nxt = id_reg;
        address_nxt = address_reg;
        length_nxt = length_reg;
        size_nxt = size_reg;

        case (state_reg)
            STATE_READY: begin
                if (i_axi_awvalid) begin
                    state_nxt = STATE_WAIT_FOR_END;

                    id_nxt = i_axi_awid;
                    address_nxt = i_axi_awaddr;
                    length_nxt = i_axi_awlen;
                    size_nxt = i_axi_awsize;
                end
            end

            STATE_WAIT_FOR_END: begin
                if (i_write_transaction_finished) state_nxt = STATE_READY;
            end

            default: state_nxt = STATE_READY;
        endcase
    end


    always @(posedge clk or negedge reset_neg) begin
        if (!reset_neg) begin
            state_reg   <= STATE_READY;

            id_reg      <= 0;
            address_reg <= 0;
            length_reg  <= 0;
            size_reg    <= 0;
        end else begin
            state_reg   <= state_nxt;

            id_reg      <= id_nxt;
            address_reg <= address_nxt;
            length_reg  <= length_nxt;
            size_reg    <= size_nxt;
        end
    end

endmodule
