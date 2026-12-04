`timescale 1ns / 100ps
/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   AXIInterface

    - wrapper for all memory modules
*/

module AXIInterface #(
    // Width of data bus in bits
    parameter DATA_WIDTH = 32,
    // Width of address bus in bits
    parameter ADDR_WIDTH = 32,
    // Width of wstrb (width of data bus in words)
    parameter STRB_WIDTH = (DATA_WIDTH / 8),
    // Width of ID signal
    parameter ID_WIDTH   = 8
) (
    input clk,
    input reset_neg,

    // Control Interface Pins
    output                  o_start_transaction,
    output [ADDR_WIDTH-1:0] o_address,
    output                  o_write_enable,

    output                  o_write_last_word,
    output                  o_write_valid,
    output [DATA_WIDTH-1:0] o_write_data,
    output [STRB_WIDTH-1:0] o_write_data_word_mask,
    input                   i_write_word_ready,

    output                  o_read_last_word,
    output                  o_read_ready,
    input  [DATA_WIDTH-1:0] i_read_data,
    input                   i_read_valid,

    input i_busy,

    /* verilator lint_off UNUSEDSIGNAL */
    // AXI Pins
    // write request channel
    input                   s_axi_awvalid,
    output                  s_axi_awready,
    input [   ID_WIDTH-1:0] s_axi_awid,
    input [ ADDR_WIDTH-1:0] s_axi_awaddr,
    input [            7:0] s_axi_awlen,  // length of the transaction in words
    input [            2:0] s_axi_awsize,  // number of bytes per transfer (1, 2, 4, 8, 16, 32, 64, 128)
    input [            1:0] s_axi_awburst,
    input                   s_axi_awlock,
    input [            3:0] s_axi_awcache,
    input [            2:0] s_axi_awprot,

    // write data channel
    input                   s_axi_wvalid,
    output                  s_axi_wready,
    input  [DATA_WIDTH-1:0] s_axi_wdata,
    input  [STRB_WIDTH-1:0] s_axi_wstrb,   // data strobe for bitmasking
    input                   s_axi_wlast,

    // write response channel
    output                s_axi_bvalid,
    input                 s_axi_bready,
    output [ID_WIDTH-1:0] s_axi_bid,
    output [         1:0] s_axi_bresp,

    // read request channel
    input                   s_axi_arvalid,
    output                  s_axi_arready,
    input  [  ID_WIDTH-1:0] s_axi_arid,
    input  [ADDR_WIDTH-1:0] s_axi_araddr,
    input  [           7:0] s_axi_arlen,
    input  [           2:0] s_axi_arsize,
    input  [           1:0] s_axi_arburst,
    input                   s_axi_arlock,
    input  [           3:0] s_axi_arcache,
    input  [           2:0] s_axi_arprot,

    // read data channel
    output                  s_axi_rvalid,
    input                   s_axi_rready,
    output [  ID_WIDTH-1:0] s_axi_rid,
    output [DATA_WIDTH-1:0] s_axi_rdata,
    output [           1:0] s_axi_rresp,
    output                  s_axi_rlast
    /* verilator lint_on UNUSEDSIGNAL */
);


    wire write_request_pending;
    wire write_data_transfer_finnished;
    wire write_transaction_finnished;

    wire [   ID_WIDTH-1:0] write_id;
    wire [ ADDR_WIDTH-1:0] write_address;
    wire [            7:0] write_length;
    wire [            2:0] write_size;


    wire read_request_pending;
    wire read_transaction_finnished;

    wire [   ID_WIDTH-1:0] read_id;
    wire [ ADDR_WIDTH-1:0] read_address;
    wire [            7:0] read_length;
    wire [            2:0] read_size;

    wire read_data_ready;
    wire write_data_ready;

    wire write_send_response;
    assign write_send_response = (write_request_pending && write_data_transfer_finnished);


    // outputs
    // read before write if both arrive at the same time
    assign o_write_enable = ~read_request_pending;
    assign o_address = (read_request_pending) ? read_address : write_address;

    assign o_start_transaction = (write_data_ready || read_data_ready);


    AXIArbiter AXIArbiterInstance (
        .clk(clk),
        .reset_neg(reset_neg),

        .i_spi_ready(~i_busy),

        .i_read_pending(read_request_pending),
        .i_read_finish_pulse(read_transaction_finnished),
        .o_read_start_pulse(read_data_ready),

        .i_write_pending(write_request_pending),
        .i_write_finish_pulse(write_transaction_finnished),
        .o_write_start_pulse(write_data_ready)
    );


    AXIWriteRequest #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .ID_WIDTH  (ID_WIDTH)
    ) AXIWriteRequestInstance (
        .clk(clk),
        .reset_neg(reset_neg),

        .o_write_request_valid(write_request_pending),
        .i_write_transaction_finished(write_transaction_finnished),

        .o_write_id(write_id),
        .o_write_address(write_address),
        .o_write_length(write_length),
        .o_write_size(write_size),

        .i_axi_awvalid(s_axi_awvalid),
        .o_axi_awready(s_axi_awready),
        .i_axi_awid(s_axi_awid),
        .i_axi_awaddr(s_axi_awaddr),
        .i_axi_awlen(s_axi_awlen),
        .i_axi_awsize(s_axi_awsize),
        .i_axi_awburst(s_axi_awburst),
        .i_axi_awlock(s_axi_awlock),
        .i_axi_awcache(s_axi_awcache),
        .i_axi_awprot(s_axi_awprot)
    );


    AXIWriteData #(
        .DATA_WIDTH(DATA_WIDTH),
        .STRB_WIDTH(STRB_WIDTH)
    ) AXIWriteDataInstance (
        .clk(clk),
        .reset_neg(reset_neg),

        .o_finished_data_transfer(write_data_transfer_finnished),
        .i_write_transaction_finished(write_transaction_finnished),
        .i_start_write(write_data_ready),

        .o_write_data_valid(o_write_valid),
        .i_write_memory_ready(i_write_word_ready),
        .o_write_data(o_write_data),
        .o_write_strobe(o_write_data_word_mask),
        .o_write_last(o_write_last_word),

        .i_axi_wvalid(s_axi_wvalid),
        .o_axi_wready(s_axi_wready),
        .i_axi_wdata (s_axi_wdata),
        .i_axi_wstrb (s_axi_wstrb),
        .i_axi_wlast (s_axi_wlast)
    );


    AXIWriteResponse #(
        .ID_WIDTH(ID_WIDTH)
    ) AXIWriteResponseInstance (
        .clk(clk),
        .reset_neg(reset_neg),

        .i_send_response(write_send_response),
        .o_transaction_finished(write_transaction_finnished),

        .i_id(write_id),

        .o_axi_bvalid(s_axi_bvalid),
        .i_axi_bready(s_axi_bready),
        .o_axi_bid(s_axi_bid),
        .o_axi_bresp(s_axi_bresp)
    );


    AXIReadRequest #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .ID_WIDTH  (ID_WIDTH)
    ) AXIReadRequestInstance (
        .clk(clk),
        .reset_neg(reset_neg),

        .o_read_request_valid(read_request_pending),
        .i_read_transaction_finished(read_transaction_finnished),
        .o_read_id(read_id),
        .o_read_address(read_address),
        .o_read_length(read_length),
        .o_read_size(read_size),

        .i_axi_arvalid(s_axi_arvalid),
        .o_axi_arready(s_axi_arready),
        .i_axi_arid(s_axi_arid),
        .i_axi_araddr(s_axi_araddr),
        .i_axi_arlen(s_axi_arlen),
        .i_axi_arsize(s_axi_arsize),
        .i_axi_arburst(s_axi_arburst),
        .i_axi_arlock(s_axi_arlock),
        .i_axi_arcache(s_axi_arcache),
        .i_axi_arprot(s_axi_arprot)
    );


    AXIReadData #(
        .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH  (ID_WIDTH)
    ) AXIReadDataInstance (
        .clk(clk),
        .reset_neg(reset_neg),

        .i_start_read(read_request_pending),
        .i_id(read_id),
        .i_read_length(read_length),
        .i_read_data(i_read_data),
        .i_read_data_valid(i_read_valid),
        .o_read_ready(o_read_ready),
        .o_read_last(o_read_last_word),
        .o_finished_data_transfer(read_transaction_finnished),

        .o_axi_rvalid(s_axi_rvalid),
        .i_axi_rready(s_axi_rready),
        .o_axi_rid(s_axi_rid),
        .o_axi_rdata(s_axi_rdata),
        .o_axi_rresp(s_axi_rresp),
        .o_axi_rlast(s_axi_rlast)
    );


endmodule
