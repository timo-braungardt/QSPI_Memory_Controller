`timescale 1ps / 1ps
/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   OSPI Transmitter

    Implementation of the octal spi interface.
    The bus clock is half the speed of the input clock.
    Data is shifted out at every clock cycle.
    The data is shifted out at the same time as the bus clock, therefore buffer have to be inserted on the outputs of the data line.
    The data input does not have to be buffered. It can be sampled at the system clock edges.
*/

module OctalSPITransmitter #(
    parameter ADDRESS_LENGTH = 32,  // address is always 32 bit long
    parameter BYTE = 8,
    parameter CHIP_TYPE = -1  // 1 is Infineon, 2 is APMemory
) (
    input clk,
    input reset_neg,
    input start_transmission,
    input timeout,

    input [ADDRESS_LENGTH-1:0] i_address,
    input [               7:0] i_opcode,
    input                      i_config_read_data,
    input                      i_config_write_data,
    input                      i_config_write_address,

    input i_write_last_byte,
    input i_write_valid,
    input i_write_data_byte_mask,
    input [BYTE-1:0] i_write_data,
    output o_write_ready,

    input             i_read_last_byte,
    input             i_read_ready,
    output [BYTE-1:0] o_read_data,
    output            o_read_valid,

    output o_finish,

    // OctalSPI Pins
    output     o_bus_clock,
    output     o_bus_clock_neg,
    output reg o_chip_select_neg,

    input  i_spi_data_strobe,
    output o_spi_data_strobe,
    output o_spi_data_strobe_output_enable,

    input  [BYTE-1:0] i_spi_data,
    output [BYTE-1:0] o_spi_data,
    output            o_spi_data_output_enable
);

    // constants
    localparam BUS_WIDTH = 8;

    // Pin tristate stuff
    reg en_data_out_reg;
    reg en_data_out_nxt;
    reg [BUS_WIDTH-1 : 0] data_out_reg;
    reg [BUS_WIDTH-1 : 0] data_out_nxt;

    wire en_data_strobe;
    reg data_strobe_out_reg;
    reg data_strobe_out_nxt;  // ToDo: The signal has to be driven for write (issue #15) 0 is write, 1 is mask
    (* dont_touch = "true" *)
    reg read_valid_reg;
    reg read_valid_nxt;
    reg write_valid_reg_p2;
    reg write_valid_nxt_p2;

    reg has_latency_reg;
    reg has_latency_nxt;

    // Bus Clock
    reg bus_clock_reg;
    reg bus_clock_nxt;
    reg bus_clock_p2_reg;  // the bus clock has to be shifted a bit to guarantee that the data is present on the bus
    reg bus_clock_p2_nxt;
    wire is_transfer_even = bus_clock_p2_reg;

    // states transmission FSM
    localparam NUM_STATES = 9;
    localparam INDEX_STATES_MSB = $clog2(NUM_STATES) - 1;
    localparam [INDEX_STATES_MSB:0] IDLE = 0;
    localparam [INDEX_STATES_MSB:0] CS_LOW = 8;
    localparam [INDEX_STATES_MSB:0] SEND_OPCODE = 1;
    localparam [INDEX_STATES_MSB:0] SEND_ADDRESS = 2;
    localparam [INDEX_STATES_MSB:0] WAIT_LATENCY = 3;
    localparam [INDEX_STATES_MSB:0] SEND_DATA = 4;
    localparam [INDEX_STATES_MSB:0] RECEIVE_DATA = 5;
    localparam [INDEX_STATES_MSB:0] CS_HIGH = 6;
    localparam [INDEX_STATES_MSB:0] FINISH = 7;

    // Logic stuff
    (* dont_touch = "true" *)
    reg     [INDEX_STATES_MSB:0] state_reg;
    reg     [INDEX_STATES_MSB:0] state_nxt;

    integer                      count_reg;
    integer                      count_nxt;
    integer                      latency_offset;
    reg     [          BYTE-1:0] data_read_reg;
    reg     [          BYTE-1:0] data_read_nxt;

    assign o_read_data = data_read_reg;

    // Data Bus
    reg [BUS_WIDTH-1 : 0] write_data_reg;
    reg [BUS_WIDTH-1 : 0] write_data_nxt;
    reg                   write_data_byte_mask_reg;
    reg                   write_data_byte_mask_nxt;
    reg                   write_valid_reg;
    reg                   write_valid_nxt;
    reg                   write_last_byte_reg;
    reg                   write_last_byte_nxt;
    reg                   write_last_byte_reg_p2;
    reg                   write_last_byte_nxt_p2;

    reg                   read_last_byte_reg;
    reg                   read_last_byte_nxt;

    assign o_write_ready = (state_reg == SEND_DATA && ~timeout) || !write_valid_reg;

    // constants
    localparam INFINEON_CHIP = 1;
    localparam APMEMORY_CHIP = 2;

    localparam integer ADDRESS_CYCLES = 4;
    localparam integer OPCODE_CYCLES = 2;

    localparam INFINEON_LATENCY_CYCLES = 7 * 2;
    localparam APMEMORY_LATENCY_CYCLES = 5 * 2;
    localparam INFINEON_LATENCY_OFFSET = 3;
    localparam APMEMORY_LATENCY_OFFSET = -1;
    // times two because of the two clock edges
    localparam integer LATENCY_CYCLES = (CHIP_TYPE == INFINEON_CHIP) ? INFINEON_LATENCY_CYCLES : APMEMORY_LATENCY_CYCLES;
    localparam integer LATENCY_OFFSET = (CHIP_TYPE == INFINEON_CHIP) ? INFINEON_LATENCY_OFFSET : APMEMORY_LATENCY_OFFSET;

    localparam integer NUM_SHORT_LATENCY_CYCLES = LATENCY_CYCLES + LATENCY_OFFSET;
    localparam integer NUM_LONG_LATENCY_CYCLES = 2 * LATENCY_CYCLES + LATENCY_OFFSET;
    //localparam integer READ_LATENCY_IN_CYCLE = 1; // (issue #15)
    localparam integer TEMP_OPERATION_CYCLES = 1;  // transfer 2 bytes

    // ToDo: why was this in en_data_strobe?: | state_reg == WAIT_LATENCY 
    assign en_data_strobe  = (state_reg == SEND_DATA | (~i_config_read_data & (state_reg == CS_HIGH | state_reg == FINISH)));   // FINISH is needed, because otherwise the model does not store the value

    assign o_bus_clock = bus_clock_p2_reg;
    assign o_bus_clock_neg = ~bus_clock_p2_reg;
    assign o_finish = (state_reg == FINISH);
    assign o_read_valid = read_valid_reg;
    assign o_spi_data_output_enable = en_data_out_reg;
    assign o_spi_data = data_out_reg;
    assign o_spi_data_strobe_output_enable = en_data_strobe;
    assign o_spi_data_strobe = data_strobe_out_reg;


    always @(*) begin : clock_logic
        bus_clock_nxt = 1'b0;
        bus_clock_p2_nxt = 1'b0;

        if (    state_reg == SEND_OPCODE  || 
                state_reg == SEND_ADDRESS || 
                state_reg == WAIT_LATENCY || 
               (state_reg == SEND_DATA && ((write_valid_reg_p2 || write_last_byte_reg_p2) || count_reg == 1 )) || 
               (state_reg == RECEIVE_DATA && i_read_ready)
            ) begin
            bus_clock_nxt = ~bus_clock_reg;
            bus_clock_p2_nxt = bus_clock_reg;
        end else begin
            if (state_reg == SEND_DATA || state_reg == RECEIVE_DATA) begin
                bus_clock_nxt = bus_clock_reg;
                bus_clock_p2_nxt = bus_clock_p2_reg;
            end
        end
    end


    always @(posedge clk or negedge reset_neg) begin : clock_register
        if (~reset_neg) begin
            bus_clock_reg <= 0;
            bus_clock_p2_reg <= 0;
        end else begin
            bus_clock_reg <= bus_clock_nxt;
            bus_clock_p2_reg <= bus_clock_p2_nxt;  // a delayed clock is needed so that the data is set before the clock edge goes out to the device
        end
    end


    always @(*) begin : state_machine_logic
        state_nxt = state_reg;
        count_nxt = OPCODE_CYCLES - 1;
        has_latency_nxt = has_latency_reg;
        en_data_out_nxt = en_data_out_reg;

        // the write needs to put the data on the bus two cycles early, therefore -2
        latency_offset = (i_config_write_data) ? -2 : 0;

        case (state_reg)
            IDLE: begin
                if (start_transmission) begin
                    state_nxt = CS_LOW;
                    en_data_out_nxt = 1'b1;
                end
            end

            CS_LOW: begin
                state_nxt = SEND_OPCODE;
                count_nxt = OPCODE_CYCLES - 1;
            end

            SEND_OPCODE: begin
                count_nxt = count_reg - 1;
                if (count_reg == 0) begin
                    if (i_config_write_address) begin
                        count_nxt = ADDRESS_CYCLES - 1;
                        state_nxt = SEND_ADDRESS;
                        has_latency_nxt = (CHIP_TYPE == INFINEON_CHIP) ? i_spi_data_strobe : 1'b0;
                    end else state_nxt = CS_HIGH;
                end
            end

            SEND_ADDRESS: begin
                count_nxt = count_reg - 1;

                if (count_reg == 0) begin
                    if (has_latency_reg) count_nxt = NUM_LONG_LATENCY_CYCLES + latency_offset;
                    else count_nxt = NUM_SHORT_LATENCY_CYCLES + latency_offset;

                    state_nxt = WAIT_LATENCY;
                end
            end

            WAIT_LATENCY: begin
                count_nxt = count_reg - 1;

                en_data_out_nxt = ~i_config_read_data;
                if (count_reg == 0) begin
                    count_nxt = TEMP_OPERATION_CYCLES;


                    if (i_config_read_data) state_nxt = RECEIVE_DATA;
                    else if (i_config_write_data) state_nxt = SEND_DATA;
                    else state_nxt = CS_HIGH;
                end
            end

            RECEIVE_DATA: begin
                // check for the handshake of the last byte, or finish at timeout
                if (i_read_last_byte && read_valid_reg && i_read_ready || timeout) begin
                    state_nxt = CS_HIGH;
                end
            end

            SEND_DATA: begin
                count_nxt = 0;

                // we always have to send two bytes
                // additionally we check for the count - if we only write one byte the state machine would skip the transfer
                if (write_last_byte_reg_p2 & is_transfer_even & count_reg == 0) begin
                    state_nxt = CS_HIGH;
                end
                else if (timeout) begin
                    state_nxt = CS_HIGH;
                end
            end

            CS_HIGH: state_nxt = FINISH;
            FINISH:  state_nxt = IDLE;

            default: state_nxt = IDLE;
        endcase
    end


    always @(posedge clk or negedge reset_neg) begin : state_machine_register
        if (~reset_neg) begin
            state_reg <= IDLE;
            count_reg <= 0;
            o_chip_select_neg <= 1'b1;
            has_latency_reg <= 0;
            en_data_out_reg <= 0;
        end else begin
            state_reg <= state_nxt;
            count_reg <= count_nxt;
            o_chip_select_neg <= ~(state_nxt != IDLE);  // state_nxt for perfect sync with state
            has_latency_reg <= has_latency_nxt;
            en_data_out_reg <= en_data_out_nxt;
        end
    end


    always @(*) begin : data_logic
        integer i;
        data_out_nxt = data_out_reg;
        data_strobe_out_nxt = write_data_byte_mask_reg;
        data_read_nxt = data_read_reg;
        read_valid_nxt = read_valid_reg;
        read_last_byte_nxt = 0;
        write_data_nxt = write_data_reg;
        write_data_byte_mask_nxt = write_data_byte_mask_reg;
        write_valid_nxt = write_valid_reg;
        write_last_byte_nxt = write_last_byte_reg;
        write_last_byte_nxt_p2 = write_last_byte_reg_p2;   // this signal shows if the current byte on the bus is the last
        write_valid_nxt_p2 = write_valid_reg_p2;

        case (state_reg)
            SEND_OPCODE: begin
                for (i = 0; i < BUS_WIDTH; i = i + 1) data_out_nxt[i] = i_opcode[i[2:0]];
            end

            SEND_ADDRESS: begin
                for (i = 0; i < BUS_WIDTH; i = i + 1)
                data_out_nxt[i] = i_address[{count_reg[1:0], i[2:0]}];
            end

            // the delayed valid signal has to be set prior to the SEND_DATA state, otherwise the first output is not clocked
            // because the data is output after the first clock edge in the SEND_STATE, but the clock handling also checks on
            // the first clock edge, if the output is valid and then swallows the first clock edge
            WAIT_LATENCY: begin
                write_valid_nxt_p2 = write_valid_reg;
            end

            SEND_DATA: begin
                if (~timeout) begin
                    data_out_nxt = write_data_reg;
                    write_valid_nxt_p2 = write_valid_reg;
                    // if we wrote the last byte and we wrote an odd number of bytes, we have to mask the next byte transfer
                    if (write_last_byte_reg_p2 & ~is_transfer_even & count_reg == 0)
                        data_strobe_out_nxt = 1'b1;
                end
                else
                    data_strobe_out_nxt = 1'b1;
            end

            default: ;
        endcase

        if (i_read_ready || ~read_valid_reg) begin
            // the data is not valid, if we have a timeout on an even number
            read_valid_nxt = (state_reg == RECEIVE_DATA && ~(i_read_last_byte && read_valid_reg) && ~(timeout && is_transfer_even));
            data_read_nxt = i_spi_data;  //read_next data
        end

        if (o_write_ready) begin
            write_data_nxt = i_write_data;
            write_data_byte_mask_nxt = i_write_data_byte_mask;
            write_valid_nxt = i_write_valid;
            write_last_byte_nxt = i_write_last_byte;
            write_last_byte_nxt_p2 = write_last_byte_reg;
        end
    end


    always @(posedge clk or negedge reset_neg) begin : data_register
        if (~reset_neg) begin
            data_out_reg <= 0;
            write_valid_reg_p2 <= 0;
            read_valid_reg <= 0;
            data_read_reg <= 0;
            write_data_reg <= 0;
            write_data_byte_mask_reg <= 0;
            write_valid_reg <= 0;
            write_last_byte_reg <= 0;
            write_last_byte_reg_p2 <= 0;
            data_strobe_out_reg <= 0;
        end else begin
            data_out_reg <= data_out_nxt;
            read_valid_reg <= read_valid_nxt;
            data_read_reg <= data_read_nxt;
            write_data_reg <= write_data_nxt;
            write_data_byte_mask_reg <= write_data_byte_mask_nxt;
            write_valid_reg <= write_valid_nxt;
            write_last_byte_reg <= write_last_byte_nxt;
            write_last_byte_reg_p2 <= write_last_byte_nxt_p2;
            write_valid_reg_p2 <= write_valid_nxt_p2;
            data_strobe_out_reg <= data_strobe_out_nxt;
        end
    end


    // This is only force a valid value in the CHIP_TYPE parameter
    // generated by claude
    /* verilator lint_off MODMISSING */
    generate
        if (CHIP_TYPE != INFINEON_CHIP && CHIP_TYPE != APMEMORY_CHIP) begin : g_chip_check
            CHIP_must_be_set illegal_instance ();
        end
    endgenerate
    /* verilator lint_on MODMISSING */
endmodule
