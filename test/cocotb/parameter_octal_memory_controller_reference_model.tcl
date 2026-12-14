log -r /*;
add wave sim:/Octal_Memory_Controller_reference_wrapper/clk;
add wave sim:/Octal_Memory_Controller_reference_wrapper/reset_neg;
add wave sim:/Octal_Memory_Controller_reference_wrapper/test_number
add wave sim:/Octal_Memory_Controller_reference_wrapper/data_strobe;
add wave sim:/Octal_Memory_Controller_reference_wrapper/data;
add wave sim:/Octal_Memory_Controller_reference_wrapper/chip_select_neg;
add wave sim:/Octal_Memory_Controller_reference_wrapper/bus_clock;
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/SPI_Controller/SPI_Transmitter/state_reg;
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/SPI_Controller/SPI_Transmitter/count_reg;
add wave sim:/Octal_Memory_Controller_reference_wrapper/Memory/bottom/Dout;
add wave sim:/Octal_Memory_Controller_reference_wrapper/Memory/bottom/PoweredUp;
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/SPI_Controller/o_read_data;
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/SPI_Controller/i_write_data;
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/SPI_Controller/SPI_Transmitter/o_write_ready
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/spi_recieved_next_word
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/s_axi_wready
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/s_axi_rvalid
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/AXI_Interface/s_axi_wdata
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/SPI_Controller/data_in_muxed_reg
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/SPI_Controller/byte_pointer
add wave sim:/Octal_Memory_Controller_reference_wrapper/Controller/SPI_Controller/SPI_Transmitter/data_out_reg

add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/Controller/AXI_Interface/s_axi_wvalid
add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/Controller/AXI_Interface/s_axi_wready
add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/Controller/AXI_Interface/s_axi_awvalid
add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/Controller/AXI_Interface/s_axi_awready

add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/s_axi_rlast
add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/s_axi_rdata
add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/s_axi_rvalid
add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/s_axi_rready
add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/s_axi_arvalid
add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/s_axi_arready
add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/Controller/AXI_Interface/AXIReadDataInstance/count_transfer_reg

add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/Controller/SPI_Controller/SPI_Transmitter/write_valid_reg
add wave -position end  sim:/Octal_Memory_Controller_reference_wrapper/Controller/SPI_Controller/SPI_Transmitter/write_valid_reg_p2
run -all;
wave zoom full
