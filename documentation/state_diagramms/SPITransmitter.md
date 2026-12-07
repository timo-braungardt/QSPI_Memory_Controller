```plantuml
@startuml

[*] --> IDLE



IDLE            --> CS_LOW       : [start_transmission]
CS_LOW          --> SEND_OPCODE
SEND_OPCODE     --> CS_HIGH      : [count_reg == 0 && ~i_config_write_address]
SEND_OPCODE     --> SEND_ADDRESS : [count_reg == 0 && i_config_write_address]
SEND_ADDRESS    --> WAIT_LATENCY : [count_reg == 0]
WAIT_LATENCY    --> SEND_DATA    : [count_reg == 0 && i_config_read_data]
WAIT_LATENCY    --> RECEIVE_DATA : [count_reg == 0 && ~i_config_read_data && i_config_write_data]
WAIT_LATENCY    --> CS_HIGH      : [count_reg == 0 && ~i_config_read_data && ~i_config_write_data]
SEND_DATA       --> CS_HIGH      : [write_last_byte_reg_p2 & is_transfer_even & count_reg == 0]
RECEIVE_DATA    --> CS_HIGH      : [i_read_last_byte && read_valid_reg && i_read_ready]
CS_HIGH         --> FINISH
FINISH          --> IDLE



@enduml
```