`timescale 1ns / 100ps
/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   AXIReadData

    Handles the Read Data interface
    Backpreasure from the manager will be passed to the SPI interface
*/

module AXIReadData #(
    // Width of data bus in bits
    parameter DATA_WIDTH = 32,
    // Width of ID signal
    parameter ID_WIDTH   = 8
) (
    input clk,
    input reset_neg,

    input i_start_read,
    input [ID_WIDTH-1:0] i_id,
    input [7:0] i_read_length,
    input [DATA_WIDTH-1:0] i_read_data,
    input i_read_data_valid,
    output o_read_ready,
    output o_read_last,
    output o_finished_data_transfer,

    output                  o_axi_rvalid,
    input                   i_axi_rready,
    output [  ID_WIDTH-1:0] o_axi_rid,
    output [DATA_WIDTH-1:0] o_axi_rdata,
    output [           1:0] o_axi_rresp,
    output                  o_axi_rlast
);


    // Constants
    localparam RESPONSE_OKAY = 2'b00;  // okay
    //localparam RESPONSE_EXOKAY = 2'b01; // read or write of exclusive access is ok
    //localparam RESPONSE_SLVERR = 2'b10; // error from the subordinate
    //localparam RESPONSE_DECERR = 2'b11; // decode error

    reg                  valid_reg;
    reg                  valid_nxt;
    reg [  ID_WIDTH-1:0] id_reg;
    reg [  ID_WIDTH-1:0] id_nxt;
    reg [DATA_WIDTH-1:0] data_reg;
    reg [DATA_WIDTH-1:0] data_nxt;
    reg [           1:0] response_reg;
    reg [           1:0] response_nxt;
    reg [           7:0] count_transfer_reg;
    reg [           7:0] count_transfer_nxt;
    reg                  last_reg;
    reg                  last_nxt;
    reg                  spi_last_reg;
    reg                  spi_last_nxt;

    // FSM States
    localparam NUM_STATES = 3;
    localparam INDEX_STATES_MSB = $clog2(NUM_STATES) - 1;
    localparam [INDEX_STATES_MSB:0] STATE_IDLE = 0;
    localparam [INDEX_STATES_MSB:0] STATE_READ = 1;
    localparam [INDEX_STATES_MSB:0] STATE_FINISH = 2;

    reg [INDEX_STATES_MSB:0] state_reg;
    reg [INDEX_STATES_MSB:0] state_nxt;


    // module outputs
    assign o_axi_rvalid = valid_reg;
    assign o_axi_rid = id_reg;
    assign o_axi_rdata = data_reg;
    assign o_axi_rresp = response_reg;
    assign o_axi_rlast = last_reg;

    assign o_read_ready = (state_reg == STATE_READ) && (i_axi_rready || ~valid_reg);
    assign o_read_last = spi_last_reg;
    assign o_finished_data_transfer = (state_reg == STATE_FINISH);

    always @(*) begin
        state_nxt = state_reg;

        // valid and counter is reset to 0 after each transfer
        valid_nxt = 0;
        id_nxt = id_reg;
        data_nxt = data_reg;
        response_nxt = response_reg;
        count_transfer_nxt = 0;
        last_nxt = 0;
        spi_last_nxt = 0;

        case (state_reg)
            STATE_IDLE: begin
                if (i_start_read) begin
                    state_nxt = STATE_READ;
                    id_nxt = i_id;
                    count_transfer_nxt = i_read_length;
                    spi_last_nxt = (i_read_length == 0);
                end else state_nxt = STATE_IDLE;
            end

            STATE_READ: begin
                state_nxt = STATE_READ;
                valid_nxt = valid_reg;
                data_nxt = data_reg;
                response_nxt = response_reg;
                count_transfer_nxt = count_transfer_reg;
                last_nxt = last_reg;
                spi_last_nxt = spi_last_reg;

                // check for the handshake on spi side
                if (i_read_data_valid && o_read_ready) begin
                    count_transfer_nxt = count_transfer_reg - 1;
                    spi_last_nxt = (count_transfer_reg == 1);
                end

                // data transfer to axi output
                if (o_read_ready) begin
                    valid_nxt = i_read_data_valid;  // this sets valid to 0 when no new data is available
                    data_nxt = i_read_data;
                    response_nxt = RESPONSE_OKAY;
                    last_nxt = spi_last_reg;
                end

                if (o_axi_rvalid && o_axi_rlast && i_axi_rready) state_nxt = STATE_FINISH;
            end

            STATE_FINISH: begin
                state_nxt = STATE_IDLE;
            end

            default: state_nxt = STATE_IDLE;
        endcase
    end


    always @(posedge clk or negedge reset_neg) begin
        if (!reset_neg) begin
            state_reg <= STATE_IDLE;

            valid_reg <= 0;
            id_reg <= 0;
            data_reg <= 0;
            response_reg <= 0;
            count_transfer_reg <= 0;
            last_reg <= 0;
            spi_last_reg <= 0;
        end else begin
            state_reg <= state_nxt;

            valid_reg <= valid_nxt;
            id_reg <= id_nxt;
            data_reg <= data_nxt;
            response_reg <= response_nxt;
            count_transfer_reg <= count_transfer_nxt;
            last_reg <= last_nxt;
            spi_last_reg <= spi_last_nxt;
        end
    end

endmodule
