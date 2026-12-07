```plantuml
@startuml

[*] --> IDLE

IDLE         --> READ
IDLE         --> WRITE_ENABLE
READ         --> IDLE
WRITE_ENABLE --> WAIT
WAIT         --> WRITE
WAIT         --> WRITE_CONFIG
WRITE        --> IDLE
WRITE_CONFIG --> IDLE

@enduml
```