`timescale 1ns / 100ps
/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
    Module:   Octal Memory Controller

    Module to wrap all components together and connect the AXI to the Octal SPI Controller.
*/

`include "OctalConfigHeader.vh"

module OctalMemoryController #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32,
    parameter STRB_WIDTH = (DATA_WIDTH / 8),
    parameter ID_WIDTH = 8,
    parameter CHIP_TYPE = -1  // 1 is Infineon, 2 is APMemory
) (
    input clk,
    input reset_neg,

    // SPI Pins
    output o_spi_bus_clock,
    output o_spi_bus_clock_neg,
    output o_spi_chip_select_neg,
    output o_spi_reset_neg,

    input  i_spi_data_strobe,
    output o_spi_data_strobe,
    output o_spi_data_strobe_output_enable,

    input [7:0] i_spi_data,
    output [7:0] o_spi_data,
    output o_spi_data_output_enable,

    // AXI Pins
    input  wire [  ID_WIDTH-1:0] s_axi_awid,     // write address channel
    input  wire [ADDR_WIDTH-1:0] s_axi_awaddr,
    input  wire [           7:0] s_axi_awlen,
    input  wire [           2:0] s_axi_awsize,
    input  wire [           1:0] s_axi_awburst,
    input  wire                  s_axi_awlock,
    input  wire [           3:0] s_axi_awcache,
    input  wire [           2:0] s_axi_awprot,
    input  wire                  s_axi_awvalid,
    output wire                  s_axi_awready,

    input  wire [DATA_WIDTH-1:0] s_axi_wdata,   // write data channel
    input  wire [STRB_WIDTH-1:0] s_axi_wstrb,
    input  wire                  s_axi_wlast,
    input  wire                  s_axi_wvalid,
    output wire                  s_axi_wready,

    output wire [ID_WIDTH-1:0] s_axi_bid,     // write response channel
    output wire [         1:0] s_axi_bresp,
    output wire                s_axi_bvalid,
    input  wire                s_axi_bready,

    input  wire [  ID_WIDTH-1:0] s_axi_arid,     // read address channel
    input  wire [ADDR_WIDTH-1:0] s_axi_araddr,
    input  wire [           7:0] s_axi_arlen,
    input  wire [           2:0] s_axi_arsize,
    input  wire [           1:0] s_axi_arburst,
    input  wire                  s_axi_arlock,
    input  wire [           3:0] s_axi_arcache,
    input  wire [           2:0] s_axi_arprot,
    input  wire                  s_axi_arvalid,
    output wire                  s_axi_arready,

    output wire [  ID_WIDTH-1:0] s_axi_rid,     // read data channel
    output wire [DATA_WIDTH-1:0] s_axi_rdata,
    output wire [           1:0] s_axi_rresp,
    output wire                  s_axi_rlast,
    output wire                  s_axi_rvalid,
    input  wire                  s_axi_rready
);

    wire                  spi_busy;
    wire                  spi_next_word;
    wire                  spi_recieved_next_word;
    wire [ADDR_WIDTH-1:0] axi_address;
    wire [DATA_WIDTH-1:0] spi_read_data;
    wire [DATA_WIDTH-1:0] axi_write_data;
    wire                  axi_write_enable;
    wire                  axi_write_last_word;
    wire                  axi_read_last_word;
    wire                  axi_read_ready;
    wire                  axi_start_transaction;
    wire [STRB_WIDTH-1:0] axi_wstrb;
    wire                  axi_write_vaild;

    wire [`SMCP_WIDTH-1:0] CONFIGURATION_VECTOR;

    OctalConfigController ConfigInstance(
        .clk(clk),
        .reset_neg(reset_neg),
        .CONFIGURATION_VECTOR(CONFIGURATION_VECTOR)
    );


    OctalSPIController #(
        .ADDRESS_LENGTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .CHIP_TYPE(CHIP_TYPE)
    ) SPI_Controller (
        .clk(clk),
        .reset_neg(reset_neg),
        .go(axi_start_transaction),
        .CONFIGURATION_VECTOR(CONFIGURATION_VECTOR),

        .i_address(axi_address),
        .i_write_enable(axi_write_enable),
        .i_write_last_word(axi_write_last_word),
        .i_write_valid(axi_write_vaild),
        .i_write_data(axi_write_data),
        .i_write_data_word_mask(~axi_wstrb), // the axi write strobe signals are inverted to the octal-spi signals
        .o_write_ready(spi_next_word),

        .i_read_last_word(axi_read_last_word),
        .i_read_ready(axi_read_ready),
        .o_read_data(spi_read_data),
        .o_read_valid(spi_recieved_next_word),

        .o_busy(spi_busy),

        // SPI Pins
        .o_bus_clock(o_spi_bus_clock),
        .o_bus_clock_neg(o_spi_bus_clock_neg),
        .o_chip_select_neg(o_spi_chip_select_neg),
        .o_reset_neg(o_spi_reset_neg),

        .i_spi_data_strobe(i_spi_data_strobe),
        .o_spi_data_strobe(o_spi_data_strobe),
        .o_spi_data_strobe_output_enable(o_spi_data_strobe_output_enable),

        .i_spi_data(i_spi_data),
        .o_spi_data(o_spi_data),
        .o_spi_data_output_enable(o_spi_data_output_enable)
    );


    AXIInterface #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .ID_WIDTH  (ID_WIDTH),
        .STRB_WIDTH(STRB_WIDTH)
    ) AXI_Interface (
        .clk(clk),
        .reset_neg(reset_neg),

        // Control Interface Pins
        .o_start_transaction(axi_start_transaction),
        .o_address(axi_address),
        .o_write_enable(axi_write_enable),

        .o_write_last_word(axi_write_last_word),
        .o_write_valid(axi_write_vaild),
        .o_write_data(axi_write_data),
        .o_write_data_word_mask(axi_wstrb),
        .i_write_word_ready(spi_next_word),

        .o_read_last_word(axi_read_last_word),
        .o_read_ready(axi_read_ready),
        .i_read_data(spi_read_data),
        .i_read_valid(spi_recieved_next_word),

        .i_busy(spi_busy),

        // AXI Pins
        .s_axi_awid(s_axi_awid),
        .s_axi_awaddr(s_axi_awaddr),
        .s_axi_awlen(s_axi_awlen),
        .s_axi_awsize(s_axi_awsize),
        .s_axi_awburst(s_axi_awburst),
        .s_axi_awlock(s_axi_awlock),
        .s_axi_awcache(s_axi_awcache),
        .s_axi_awprot(s_axi_awprot),
        .s_axi_awvalid(s_axi_awvalid),
        .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata),
        .s_axi_wstrb(s_axi_wstrb),
        .s_axi_wlast(s_axi_wlast),
        .s_axi_wvalid(s_axi_wvalid),
        .s_axi_wready(s_axi_wready),
        .s_axi_bid(s_axi_bid),
        .s_axi_bresp(s_axi_bresp),
        .s_axi_bvalid(s_axi_bvalid),
        .s_axi_bready(s_axi_bready),
        .s_axi_arid(s_axi_arid),
        .s_axi_araddr(s_axi_araddr),
        .s_axi_arlen(s_axi_arlen),
        .s_axi_arsize(s_axi_arsize),
        .s_axi_arburst(s_axi_arburst),
        .s_axi_arlock(s_axi_arlock),
        .s_axi_arcache(s_axi_arcache),
        .s_axi_arprot(s_axi_arprot),
        .s_axi_arvalid(s_axi_arvalid),
        .s_axi_arready(s_axi_arready),
        .s_axi_rid(s_axi_rid),
        .s_axi_rdata(s_axi_rdata),
        .s_axi_rresp(s_axi_rresp),
        .s_axi_rlast(s_axi_rlast),
        .s_axi_rvalid(s_axi_rvalid),
        .s_axi_rready(s_axi_rready)
    );


endmodule
