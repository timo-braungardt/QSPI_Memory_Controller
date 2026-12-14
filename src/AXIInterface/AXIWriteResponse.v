`timescale 1ns / 100ps
/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   AXIWriteResponse

    Handles the Write Response interface.
    At the moment only respondes with RESPONSE_OKAY
*/

module AXIWriteResponse #(
    // Width of ID signal
    parameter ID_WIDTH = 8
) (
    input clk,
    input reset_neg,

    input i_send_response,
    input [ID_WIDTH-1:0] i_id,
    output o_transaction_finished,

    output                o_axi_bvalid,
    input                 i_axi_bready,
    output [ID_WIDTH-1:0] o_axi_bid,
    output [         1:0] o_axi_bresp
);

    // Constants
    localparam RESPONSE_OKAY = 2'b00;  // okay
    //localparam RESPONSE_EXOKAY = 2'b01; // read or write of exclusive access is ok
    //localparam RESPONSE_SLVERR = 2'b10; // error from the subordinate
    //localparam RESPONSE_DECERR = 2'b11; // decode error


    reg [ID_WIDTH-1:0] id_reg;
    reg [ID_WIDTH-1:0] id_nxt;
    reg [         1:0] response_reg;
    reg [         1:0] response_nxt;

    // FSM States
    localparam NUM_STATES = 3;
    localparam INDEX_STATES_MSB = $clog2(NUM_STATES) - 1;
    localparam [INDEX_STATES_MSB:0] STATE_IDLE = 0;
    localparam [INDEX_STATES_MSB:0] STATE_VALID = 1;
    localparam [INDEX_STATES_MSB:0] STATE_FINISH_TRANSACTION = 2;

    reg [INDEX_STATES_MSB:0] state_reg;
    reg [INDEX_STATES_MSB:0] state_nxt;


    // module outputs
    assign o_axi_bvalid = (state_reg == STATE_VALID);
    assign o_axi_bid = id_reg;
    assign o_axi_bresp = response_reg;
    assign o_transaction_finished = (state_reg == STATE_FINISH_TRANSACTION);



    always @(*) begin
        state_nxt = state_reg;

        id_nxt = id_reg;
        response_nxt = response_reg;

        case (state_reg)
            STATE_IDLE: begin
                if (i_send_response) state_nxt = STATE_VALID;

                id_nxt = i_id;
                response_nxt = RESPONSE_OKAY;
            end

            STATE_VALID: begin
                if (i_axi_bready && o_axi_bvalid) begin
                    state_nxt = STATE_FINISH_TRANSACTION;
                end
            end

            STATE_FINISH_TRANSACTION: begin
                state_nxt = STATE_IDLE;
            end

            default: state_nxt = STATE_IDLE;
        endcase
    end


    always @(posedge clk or negedge reset_neg) begin
        if (!reset_neg) begin
            state_reg <= STATE_IDLE;

            id_reg <= 0;
            response_reg <= 0;
        end else begin
            state_reg <= state_nxt;

            id_reg <= id_nxt;
            response_reg <= response_nxt;
        end
    end

endmodule
