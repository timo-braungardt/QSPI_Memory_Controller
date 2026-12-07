log -r /*;
add wave sim:/Octal_Memory_Controller_wrapper/clk;
add wave sim:/Octal_Memory_Controller_wrapper/reset_neg;
add wave sim:/Octal_Memory_Controller_wrapper/test_number
add wave sim:/Octal_Memory_Controller_wrapper/data_strobe;
add wave sim:/Octal_Memory_Controller_wrapper/data;
add wave sim:/Octal_Memory_Controller_wrapper/chip_select_neg;
add wave sim:/Octal_Memory_Controller_wrapper/bus_clock;
add wave sim:/Octal_Memory_Controller_wrapper/Controller/SPI_Controller/SPI_Transmitter/state_reg;

add wave -position end  sim:/Octal_Memory_Controller_wrapper/Memory/bottom/Viol
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/SPI_Controller/timeout_counter_reg

add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/AXIReadDataInstance/o_axi_rlast
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/AXIReadDataInstance/i_axi_rready
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/AXIReadDataInstance/o_axi_rdata
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/AXIReadDataInstance/o_axi_rvalid
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/AXIReadDataInstance/o_read_last
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/AXIReadDataInstance/i_read_data_valid
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/AXIReadDataInstance/i_read_data
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/AXIReadDataInstance/o_read_ready

add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/SPI_Controller/SPI_Transmitter/write_valid_reg_p2
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/SPI_Controller/SPI_Transmitter/write_valid_reg
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/SPI_Controller/SPI_Transmitter/write_data_reg
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/SPI_Controller/SPI_Transmitter/data_out_reg

run -all;
wave zoom full
