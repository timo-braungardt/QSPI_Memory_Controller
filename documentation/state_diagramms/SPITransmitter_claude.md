```plantuml
@startuml
    [*] --> IDLE
    IDLE --> CS_LOW: start_transmission
    CS_LOW --> SEND_OPCODE
    SEND_OPCODE --> SEND_ADDRESS: cnt==0 & config_write_address
    SEND_OPCODE --> CS_HIGH: cnt==0 & !config_write_address
    SEND_ADDRESS --> WAIT_LATENCY: cnt==0
    WAIT_LATENCY --> RECEIVE_DATA: cnt==0 & config_read_data
    WAIT_LATENCY --> SEND_DATA: cnt==0 & config_write_data
    WAIT_LATENCY --> CS_HIGH: cnt==0 & neither
    RECEIVE_DATA --> CS_HIGH: last_byte & valid & ready
    SEND_DATA --> CS_HIGH: last_byte_p2 & even & cnt==0
    CS_HIGH --> FINISH
    FINISH --> IDLE
    @enduml
```