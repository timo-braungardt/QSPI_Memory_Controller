`timescale 1ns / 100ps
/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   Basic SPI

    Module to test the single spi protocoll.
*/

module BasicSPI (
    input clk,
    input reset,
    input go,

    // SPI Pins
    output o_bus_clock,
    output reg o_chip_select_neg,
    output o_reset,
    inout io_manager_serial_in,
    inout io_manager_serial_out
);

    localparam BUFFER_SIZE = 16;
    localparam BYTE_SEL_WIDTH = $clog2(BUFFER_SIZE);
    localparam BYTE_SEL_LSB = $clog2(8);
    localparam BYTE_SEL_MSB = BYTE_SEL_LSB + BYTE_SEL_WIDTH - 1;

    // Pin tristate stuff
    wire en_bus_clock;
    wire en_serial_out;
    reg  serial_out_reg;
    reg  serial_out_nxt;
    wire serial_in;

    assign io_manager_serial_out = (en_serial_out) ? serial_out_reg : 1'bZ;
    assign serial_in             = io_manager_serial_in;

    // Bus Clock
    reg            clk_bus_nxt;
    integer        clock_count_nxt;

    reg            clk_bus_reg;
    integer        clock_count_reg;

    // Logic stuff
    reg     [ 7:0] opcode;
    reg     [23:0] address;
    reg            write_address;
    reg            write_data;
    reg            read_data;
    integer        num_bits;
    integer        num_dummy_cycles;
    integer        state_reg;
    integer        state_nxt;

    integer        count_reg;
    integer        count_nxt;
    wire           clock_tick_pos;
    wire           clock_tick_neg;
    integer        buffer_count_reg;
    integer        buffer_count_nxt;
    reg            transmission_finished_nxt;
    reg            transmission_finished_reg;

    reg     [ 7:0] buffer                    [0:BUFFER_SIZE -1];

    // states
    localparam integer IDLE = 0;
    localparam integer SEND_OPCODE = 1;
    localparam integer SEND_ADDRESS = 2;
    localparam integer DUMMY_CYCLES = 6;
    localparam integer SEND_DATA = 3;
    localparam integer RECEIVE_DATA = 4;

    // constants
    localparam integer TIMER_COUNT = 2;
    localparam integer OPCODE_LENGTH = 8;
    localparam integer ADDRESS_LENGTH = 24;  // can also be 32


    assign en_bus_clock   = (state_reg != IDLE);
    assign clock_tick_pos = (clock_count_reg == 0 && ~clk_bus_reg);
    assign clock_tick_neg = (clock_count_reg == 0 && clk_bus_reg);
    assign en_serial_out  = (state_reg != IDLE && state_reg != RECEIVE_DATA);

    assign o_bus_clock    = (en_bus_clock) ? clk_bus_reg : 1'b0;
    assign o_reset        = 1'b0;


    always @(*) begin : clock_handler_logic
        clk_bus_nxt = clk_bus_reg;
        clock_count_nxt = clock_count_reg;

        if (state_reg == IDLE) begin
            clk_bus_nxt = 1'b0;
            clock_count_nxt = TIMER_COUNT;
        end else begin
            if (clock_count_reg == 0) begin
                clk_bus_nxt = ~clk_bus_reg;
                clock_count_nxt = TIMER_COUNT;
            end else begin
                clk_bus_nxt = clk_bus_reg;
                clock_count_nxt = clock_count_reg - 1;
            end
        end
    end


    always @(posedge clk) begin : clock_handler_register
        if (reset) begin
            clk_bus_reg <= 0;
            clock_count_reg <= 0;
        end else begin
            clk_bus_reg <= clk_bus_nxt;
            clock_count_reg <= clock_count_nxt;
        end
    end


    always @(*) begin : state_machine_logic
        serial_out_nxt = serial_out_reg;
        state_nxt = state_reg;
        count_nxt = count_reg;
        buffer_count_nxt = buffer_count_reg;
        transmission_finished_nxt = 0;

        case (state_reg)
            IDLE: begin
                if (go) begin
                    state_nxt = SEND_OPCODE;
                    count_nxt = OPCODE_LENGTH - 1;
                end
            end

            SEND_OPCODE: begin
                serial_out_nxt = opcode[count_reg];

                if (clock_tick_neg) begin
                    count_nxt = count_reg - 1;
                    if (count_reg == 0) begin
                        if (write_address) begin
                            count_nxt = ADDRESS_LENGTH - 1;
                            state_nxt = SEND_ADDRESS;
                        end else if (num_dummy_cycles != 0) begin
                            count_nxt = num_dummy_cycles - 1;
                            state_nxt = DUMMY_CYCLES;
                        end else if (write_data) begin
                            count_nxt = num_bits - 1;
                            state_nxt = SEND_DATA;
                        end else if (read_data) begin
                            count_nxt = num_bits - 1;
                            buffer_count_nxt = 0;
                            state_nxt = RECEIVE_DATA;
                        end else state_nxt = IDLE;
                    end
                end
            end

            SEND_ADDRESS: begin
                serial_out_nxt = address[count_reg];

                if (clock_tick_neg) count_nxt = count_reg - 1;

                if (count_reg == 0 && clock_tick_neg) begin
                    count_nxt = num_bits - 1;
                    buffer_count_nxt = 0;
                    if (num_dummy_cycles != 0) begin
                        count_nxt = num_dummy_cycles - 1;
                        state_nxt = DUMMY_CYCLES;
                    end else if (write_data) state_nxt = SEND_DATA;
                    else if (read_data) state_nxt = RECEIVE_DATA;
                    else state_nxt = IDLE;
                end
            end

            DUMMY_CYCLES: begin
                if (clock_tick_neg) count_nxt = count_reg - 1;

                if (count_reg == 0 && clock_tick_neg) begin
                    count_nxt = num_bits - 1;
                    buffer_count_nxt = 0;
                    if (write_data) state_nxt = SEND_DATA;
                    else if (read_data) state_nxt = RECEIVE_DATA;
                    else
                        state_nxt = IDLE;    // note: this path to finish should not be possible, it does not require dummy cycles
                end
            end

            RECEIVE_DATA: begin
                if (clock_tick_pos) begin
                    count_nxt = count_reg - 1;
                    buffer_count_nxt = buffer_count_reg + 1;
                end

                transmission_finished_nxt = (count_reg == 0 & clock_tick_neg) || transmission_finished_reg;
                if (transmission_finished_reg & clock_tick_neg) begin
                    state_nxt = IDLE;
                end
            end

            SEND_DATA: begin
                serial_out_nxt = buffer[buffer_count_reg[BYTE_SEL_MSB:BYTE_SEL_LSB]][count_reg[BYTE_SEL_LSB-1:0]];
                if (clock_tick_neg) begin
                    count_nxt = count_reg - 1;
                    buffer_count_nxt = buffer_count_reg + 1;
                end

                transmission_finished_nxt = (count_reg == 0 & clock_tick_pos) || transmission_finished_reg;
                if (transmission_finished_reg & clock_tick_neg) begin
                    state_nxt = IDLE;
                end
            end

            default: state_nxt = IDLE;
        endcase
    end


    always @(posedge clk) begin : state_machine_register
        if (reset) begin
            state_reg <= IDLE;
            count_reg <= 0;
            buffer_count_reg <= 0;
            o_chip_select_neg <= 1'b1;
            serial_out_reg <= 0;
            transmission_finished_reg <= 0;
        end else begin
            state_reg <= state_nxt;
            count_reg <= count_nxt;
            buffer_count_reg <= buffer_count_nxt;
            o_chip_select_neg <= ~(state_reg != IDLE);  // state_nxt possible for perfect sync with state
            serial_out_reg <= serial_out_nxt;
            transmission_finished_reg <= transmission_finished_nxt;

            if (state_reg == RECEIVE_DATA && clock_tick_pos) begin
                buffer[buffer_count_reg[BYTE_SEL_MSB:BYTE_SEL_LSB]][count_reg[BYTE_SEL_LSB-1:0]] <= serial_in;
            end
        end
    end


    always @(posedge clk) begin : configuration_register
        if (reset) begin
            opcode <= 0;
            address <= 0;
            write_address <= 1'b1;
            write_data <= 1'b0;
            read_data <= 1'b1;
            num_bits <= 32;
            num_dummy_cycles <= 0;
        end
    end

endmodule
