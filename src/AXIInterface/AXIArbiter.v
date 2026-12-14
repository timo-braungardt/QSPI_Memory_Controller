`timescale 1ns / 100ps
/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   AXIArbiter

    - desides if read or writes are preffered 
      (but watch the write enable in the AXIInterface, if you implement a write first)
*/

module AXIArbiter (
    input clk,
    input reset_neg,

    input i_spi_ready,

    input  i_read_pending,
    input  i_read_finish_pulse,
    output o_read_start_pulse,

    input  i_write_pending,
    input  i_write_finish_pulse,
    output o_write_start_pulse
);


    reg read_pulse_reg;
    reg read_pulse_nxt;
    reg write_pulse_reg;
    reg write_pulse_nxt;

    assign o_read_start_pulse  = read_pulse_reg;
    assign o_write_start_pulse = write_pulse_reg;

    // FSM States
    localparam NUM_STATES = 3;
    localparam INDEX_STATES_MSB = $clog2(NUM_STATES) - 1;
    localparam [INDEX_STATES_MSB:0] STATE_IDLE = 0;
    localparam [INDEX_STATES_MSB:0] STATE_READ_GRANT = 1;
    localparam [INDEX_STATES_MSB:0] STATE_WRITE_GRANT = 2;

    reg [INDEX_STATES_MSB:0] state_reg;
    reg [INDEX_STATES_MSB:0] state_nxt;


    always @(*) begin
        state_nxt = state_reg;
        read_pulse_nxt = 0;
        write_pulse_nxt = 0;

        case (state_reg)
            STATE_IDLE: begin
                if (i_read_pending && i_spi_ready) begin
                    state_nxt = STATE_READ_GRANT;
                    read_pulse_nxt = 1;
                end else if (i_write_pending && i_spi_ready) begin
                    state_nxt = STATE_WRITE_GRANT;
                    write_pulse_nxt = 1;
                end
            end

            STATE_READ_GRANT: begin
                read_pulse_nxt = 0;
                if (i_read_finish_pulse) state_nxt = STATE_IDLE;
            end

            STATE_WRITE_GRANT: begin
                write_pulse_nxt = 0;
                if (i_write_finish_pulse) state_nxt = STATE_IDLE;
            end

            default: state_nxt = STATE_IDLE;
        endcase
    end


    always @(posedge clk or negedge reset_neg) begin
        if (!reset_neg) begin
            state_reg <= 0;
            read_pulse_reg <= 0;
            write_pulse_reg <= 0;
        end else begin
            state_reg <= state_nxt;
            read_pulse_reg <= read_pulse_nxt;
            write_pulse_reg <= write_pulse_nxt;
        end
    end

endmodule
