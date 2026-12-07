```plantuml
@startuml
skinparam componentStyle rectangle

component top
component MemoryController
component AXIInterface
component SPIController
component SPITransmitter

top <--> MemoryController : AXI

MemoryController <--> AXIInterface : AXI
MemoryController <--> AXIInterface : Data
MemoryController <--> SPIController : Data
MemoryController <--> SPIController : Control

SPIController <--> SPITransmitter : Controll
SPIController <--> SPITransmitter : Data

@enduml
```