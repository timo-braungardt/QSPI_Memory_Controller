/*
    SPDX-License-Identifier: MIT
    SPDX-FileCopyrightText: 2026 Timo Braungardt

    --------------------------------------------------------------------------------------
    Language: Verilog 2005
*/

`timescale 1ps / 1ps

module Octal_Memory_Controller_reference_wrapper #(
    // Width of data bus in bits
    parameter DATA_WIDTH = 32,
    // Width of address bus in bits
    parameter ADDR_WIDTH = 32,
    // Width of wstrb (width of data bus in words)
    parameter STRB_WIDTH = (DATA_WIDTH / 8),
    // Width of ID signal
    parameter ID_WIDTH = 8,
    // Extra pipeline register on output
    parameter PIPELINE_OUTPUT = 1'b0
) (
    input clk,
    input reset_neg,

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
    input  wire                  s_axi_rready,


    // Reference AXI Pins
    input  wire [  ID_WIDTH-1:0] ref_axi_awid,     // write address channel
    input  wire [ADDR_WIDTH-1:0] ref_axi_awaddr,
    input  wire [           7:0] ref_axi_awlen,
    input  wire [           2:0] ref_axi_awsize,
    input  wire [           1:0] ref_axi_awburst,
    input  wire                  ref_axi_awlock,
    input  wire [           3:0] ref_axi_awcache,
    input  wire [           2:0] ref_axi_awprot,
    input  wire                  ref_axi_awvalid,
    output wire                  ref_axi_awready,

    input  wire [DATA_WIDTH-1:0] ref_axi_wdata,   // write data channel
    input  wire [STRB_WIDTH-1:0] ref_axi_wstrb,
    input  wire                  ref_axi_wlast,
    input  wire                  ref_axi_wvalid,
    output wire                  ref_axi_wready,

    output wire [ID_WIDTH-1:0] ref_axi_bid,     // write response channel
    output wire [         1:0] ref_axi_bresp,
    output wire                ref_axi_bvalid,
    input  wire                ref_axi_bready,

    input  wire [  ID_WIDTH-1:0] ref_axi_arid,     // read address channel
    input  wire [ADDR_WIDTH-1:0] ref_axi_araddr,
    input  wire [           7:0] ref_axi_arlen,
    input  wire [           2:0] ref_axi_arsize,
    input  wire [           1:0] ref_axi_arburst,
    input  wire                  ref_axi_arlock,
    input  wire [           3:0] ref_axi_arcache,
    input  wire [           2:0] ref_axi_arprot,
    input  wire                  ref_axi_arvalid,
    output wire                  ref_axi_arready,

    output wire [  ID_WIDTH-1:0] ref_axi_rid,     // read data channel
    output wire [DATA_WIDTH-1:0] ref_axi_rdata,
    output wire [           1:0] ref_axi_rresp,
    output wire                  ref_axi_rlast,
    output wire                  ref_axi_rvalid,
    input  wire                  ref_axi_rready
);
    localparam MAX_NUM_BYTES = $clog2(1024);

    wire [7:0] data;
    wire data_strobe;
    wire [7:0] spi_i_data, spi_o_data;
    wire spi_i_data_strobe, spi_o_data_strobe;
    wire spi_data_output_enable, spi_data_strobe_output_enable;
    wire bus_clock, bus_clock_neg, chip_select_neg;
    integer test_number = 0;

    localparam INFINEON_CHIP = 1;
    localparam APMEMORY_CHIP = 2;

    // the delay is necessary for simulation, so that the data changes after the clock edge.
    // in hardware this has to be done with the timing constraints
    assign #5000 data = (spi_data_output_enable) ? spi_o_data : 8'bz;
    assign spi_i_data = data;

    assign #5000 data_strobe = (spi_data_strobe_output_enable) ? spi_o_data_strobe : 1'bz;
    assign spi_i_data_strobe = data_strobe;

    wire sync_reset_neg;
    ResetSynchronizer ResetInstance(
        .clk(clk),
        .async_reset_neg(reset_neg),
        .o_reset_neg(sync_reset_neg)
    );

    OctalMemoryController #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .CHIP_TYPE (INFINEON_CHIP)
    ) Controller (
        .clk  (clk),
        .reset_neg(sync_reset_neg),

        // SPI Pins
        .o_spi_bus_clock(bus_clock),
        .o_spi_bus_clock_neg(bus_clock_neg),
        .o_spi_chip_select_neg(chip_select_neg),

        .i_spi_data_strobe(spi_i_data_strobe),
        .o_spi_data_strobe(spi_o_data_strobe),
        .o_spi_data_strobe_output_enable(spi_data_strobe_output_enable),

        .i_spi_data(spi_i_data),
        .o_spi_data(spi_o_data),
        .o_spi_data_output_enable(spi_data_output_enable),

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


    s70kl1283 Memory (
        .DQ7 (data[7]),
        .DQ6 (data[6]),
        .DQ5 (data[5]),
        .DQ4 (data[4]),
        .DQ3 (data[3]),
        .DQ2 (data[2]),
        .DQ1 (data[1]),
        .DQ0 (data[0]),
        .RWDS(data_strobe),

        .CSNeg(chip_select_neg),
        .CK(bus_clock),
        .CKn(bus_clock_neg),
        .RESETNeg(sync_reset_neg)
    );


endmodule
