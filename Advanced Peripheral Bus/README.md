# APB Protocol
This README file first provides a brief explanation about the APB Protocol and then explains the project structure. Please go through the project structure before implementing the project. Thank You.

## Introduction to APB Protocol
The Advanced Peripheral Bus (APB) is a data transfer protocol from the Advanced Microcontroller Bus Architecture (AMBA) family. This protocol is primarily favoured
for low bandwidth peripheral devices.  The APB interface is not pipelined and is a simple, synchronous protocol. Every transfer takes at least two cycles to 
complete. The APB interface is designed for accessing the programmable control registers of peripheral devices. APB peripherals are typically connected to the main 
memory system using an APB bridge. For example, a bridge from AXI to APB could be used to connect a number of APB peripherals to an AXI memory system.
APB transfers are initiated by an APB bridge. APB bridges can also be referred to as a Requester. A peripheral interface responds to requests. APB peripherals 
can also be referred to as a Completer. This specification will use Requester and Completer. 

## Ports/Signal List
The APB protocol uses a 32-bit Address and 32-bit Data bus. In addition, the protocol also has other signals which indicate the state of the peripheral devices, and the status of the transaction. The entire list of signals can be found in the [official documentation](https://support.arm.com/documentation/ihi0024/e/?lang=en). One can download the documentation as a pdf file. _It is advisable to go through the port list before proceeding to the next section._

## Transfers
The APB protocol has two phases of operation - the Address Phase and the Data Phase. The distinction between the two phases is characterized by the status of the PENABLE signal. If the PENABLE signal is low, the controller is in Address Phase, whereas if the PENABLE is high, the controller is in Data Phase. During the Write Operation, when the Master writes onto the Slave, the data is available in the PWDATA bus in the Address Phase. However, during Read Operation, the data is only available in the PRDATA bus in the Data Phase. 
**Write Transfer** and **Read Transfer** are the two types of transfer that are available with the APB Protocol. Both these transfers can occur eithe with or without the Wait State. The Wait State is the state when the APB Slave is NOT READY to accept or transmit data. It is actually helpful to learn about the transfers with the Wait state, since we can see the effect of the PREADY signal in the transaction. 

### Write Transfer with Wait State
The following figure is the timing diagram of the Write Transfer with the Wait State.
<img width="647" height="281" alt="image" src="https://github.com/user-attachments/assets/26c1ef4f-f0d4-49ab-a282-be96007573dd" />

Here, the phase T1 to T2 is the Address Phase. Notice that the PENABE signal is low, so the present phase is the Address Phase. After T2, the PENABLE signal goes high, which indicates that this phase is the Data Phase. However, it is to be noted that, during the time interval T2 to T4, the PREADY signal is low. This signals the master that the APB Slave is not ready for data transaction. Hence the Master "extends" the Data Phase, until the PREADY signal goes high. This is called the Wait State. Once the PREADY signal goes high (at T4), the data is sampled by the APB Slave. Thus, one can say that, the data is available in the PWDATA line from T1 to T5 interval,but is only sampled by the APB Slave in the T4 to T5 interval. 
The following signals remain unchanged while PREADY remains LOW:
* Address signal, PADDR
* Direction signal, PWRITE
* Select signal, PSELx
* Enable signal, PENABLE
* Write data signal, PWDATA
* Write strobe signal, PSTRB
* Protection type signal, PPROT
* User request attribute, PAUSER
* User write data attribute, PWUSER

### Read Transfer with Wait State
The timing diagram for the Read Transfer with the Wait State is shown below.
<img width="650" height="371" alt="image" src="https://github.com/user-attachments/assets/ad5a4b7c-da40-480a-bc4e-3ca1d662c4a9" />

A similar description to the Write Phase will follow. 
During T1 to T2, the PENABLE signal is low. This indicates that the controller is in Address Phase, i.e. the slave is selected by the master (PSEL is high). One should also make a note that the PWRITE signal is low, indicating that a read operation is being performed. From T2 to T5, the PENABLE is high, which indicates that this is the data phase. During this same phase, the PREADY signal is low from T2 to T4. This informs the master that the slave is not ready for any transaction, hence the master goes into a "wait" state, waiting for the PREADY to go high. When the PREADY goes high at T4, the data from the slave is finally made available in the PRDATA line, and the master receives the data. 

## Error Handling in APB Protocol
The Slave Error is signalled when the APB Slave cannot complete the transaction as expected. There could be many reasons for this such as :
* Accessing an invalid address
* An unsupported operation (attempting to write a read only register)
* Internal Slave faults (timeout, hardware failure)

In APB3 and APB4, the slave error is indicated using the PSLVERR signal. If PSLVERR is high, some error has occurred during the transaction, else the transaction is successful. This signal is driven by the slave and becomes valid only when PREADY is high. The Master checks the PSLVERR signal to verify whether the transaction is successful or not. In this project, we have not used the PSLVERR signal. PSLVERR is only considered valid during the last cycle of an APB transfer, when PSEL, PENABLE, and PREADY are all HIGH. It is recommended, but not required, that PSLVERR is driven LOW when PSEL, PENABLE, or PREADY are 
LOW.
The following figures show the Write Transfer with Slave Error and Read Transfer with Slave Error respectively. 

<img width="561" height="316" alt="image" src="https://github.com/user-attachments/assets/dd6586b4-aaab-4849-a567-4a19ba6337d4" />

<img width="652" height="325" alt="image" src="https://github.com/user-attachments/assets/a18b8e8d-3afd-49c5-ad48-01011ea1c536" />

## Operating States of the Protocol
The APB Protocol operates in three states - the IDLE State, SETUP State and ACCESS State. 
* IDLE State: This is the default state, where the bus is inactive. Here, no slave is selected. Transition to the next phase is determined by whether a transfer is required or not. 
* SETUP State: When a transfer is required, the bus enters into the Setup State. In this state, the PSEL is asserted (the slave is chosen), the address-data are asserted, and read/write operation is decided by asserting the PWRITE signal. This state lasts for one clock cycle and goes to the ACCESS phase unconditionally. 
* ACCESS State: The bus enters the ACCESS state once PENABLE is asserted. During this state, the address, write, and data signals must remain stable.
Exit from the ACCESS Phase is controlled by the PREADY signal, from slave.

The following figure shows the FSM diagram of the APB Protocol.

<img width="552" height="505" alt="image" src="https://github.com/user-attachments/assets/5bc358e9-3277-4561-80c2-986433dcacab" />

## Project Overview

This project presents the RTL design and functional verification of a simple AMBA APB (Advanced Peripheral Bus) Master–Slave system using Verilog HDL. The primary objective is to develop an APB Master capable of initiating read and write transactions, communicating with a memory-mapped Slave, and managing the transaction flow through a Finite State Machine (FSM).

Rather than implementing the APB protocol as a complete commercial-grade IP, this project focuses on understanding and implementing the interaction between an independently designed Master and Slave, including the generation and handling of APB control and data signals. The design is intended to demonstrate the practical application of RTL design concepts, sequential and combinational logic, FSM-based control, memory interfacing, and simulation-based functional verification.

### Design Architecture
The project consists of three primary RTL modules: an APB Master, an APB Slave, and a top-level module that integrates both components.

### 1. APB Master (master.v)

The Master is responsible for initiating and controlling the bus transactions. It accepts transaction requests through its upstream interface, including the address, write data, operation type, and transfer control signal.

The Master uses a three-state Finite State Machine consisting of:

- **IDLE:** The Master waits for a new transaction request.
- **SETUP:** The Master selects the Slave and presents the transaction information, including the address, write data, and operation type.
- **ACCESS:** The Master asserts the enable signal and waits for the Slave to indicate transaction completion through the `PREADY` signal.

The FSM manages the transitions between these states and ensures that the APB control signals are generated in accordance with the transaction sequence. The Master also captures read data from the Slave and makes it available through its upstream read-data interface.

An important aspect of the implementation is its handling of the Slave's readiness response. The Master remains in the ACCESS state until `PREADY` is asserted, allowing the transaction to accommodate wait cycles.

### 2. APB Slave (slave.v)

The Slave is implemented as a simple memory-mapped peripheral containing 256 locations, with each location storing 32 bits of data.

It responds to transactions initiated by the Master using the APB interface signals. Based on the operation type:

- **Write operation:** The Slave stores the incoming PWDATA at the memory location specified by PADDR.
- **Read operation:** The Slave places the contents of the addressed memory location onto PRDATA.

The Slave generates the PREADY response to indicate the completion of a transaction. The implementation also includes reset handling for its control and read-data output registers.The current Slave implementation does not include the APB error-response signal PSLVERR. It is intentionally kept simple to concentrate on the fundamental Master–Slave transaction mechanism.

### 3. Top-Level Module (`topmod.v`)

The top-level module integrates the APB Master and Slave into a single design. It establishes the connections between their respective interfaces, allowing the Master to communicate directly with the memory-based Slave. It also exposes the relevant upstream transaction signals and APB interface signals, making the design suitable for simulation, debugging, and waveform analysis.

## Project Directory Structure

The project is organized into four Verilog source files:

| File | Description |
|---|---|
| master.v | RTL implementation of the APB Master and its FSM-based transaction control. |
| slave.v | RTL implementation of the memory-mapped APB Slave. |
| topmod.v | Top-level module connecting the Master and Slave. |
| tb_topmod.v | Testbench used for functional verification of the integrated design. |
The individual modules are kept separate to maintain a modular design structure and make the implementation easier to understand, modify, and verify.

## Functional Verification (tb_topmod.v)

The integrated Master–Slave design is verified using a dedicated Verilog testbench. The testbench generates the clock and reset signals, applies transaction requests, monitors the APB interface, and checks the expected results.

A collection of directed testcases has been developed to verify the fundamental functionality and transaction-handling capabilities of the design:

1. **Reset Test:** Verifies the initialization of the Master and Slave control signals and confirms that the Master enters the IDLE state.
2. **Single Write and Read:** Verifies individual write and read transactions and checks the correctness of the transferred data.
3. **Multiple Write and Read:** Verifies transactions involving multiple memory addresses and checks the integrity of the stored and retrieved data.
4. **Overwrite Test:** Writes new data to an address that already contains a value and verifies that the previous contents are replaced.
5. **Read from Unwritten Address:** Checks the behaviour of a read operation when the addressed memory location has not previously been initialized.
6. **Back-to-Back Transfers:** Verifies the handling of consecutive transactions without resetting the design between operations.
7. **Alternate Read/Write:** Tests successive write and read operations to different memory locations.
8. **Wait-State Handling:** Verifies that the Master remains in the ACCESS state while PREADY is LOW and completes the transaction only after PREADY becomes HIGH. The delayed readiness response is simulated using testbench control without modifying the original Slave RTL.
9. **Reset During an Active Transaction:** Asserts reset while the Master is in the ACCESS state and verifies that the Master asynchronously returns to IDLE and clears the APB control signals.
The testbench also monitors the internal FSM state and relevant APB signals, providing visibility into the transaction sequence during simulation.
All the above directed testcases have been executed successfully using the AMD Vivado simulation environment.

## Simulation Results and Verification

The APB Master–Slave design was simulated and verified using the AMD Vivado Simulator. The following waveforms illustrate the behaviour of the integrated design under different transaction scenarios.

The simulations cover reset behaviour, read and write operations, memory access, consecutive transactions, and the handling of interrupted transactions.

### 1. Elaborated Design

The following figure shows the elaborated RTL design in Vivado, illustrating the interconnection between the APB Master and the memory-based APB Slave through the APB interface signals.

<img width="1872" height="907" alt="Elaborated Design" src="https://github.com/user-attachments/assets/cb4dd707-69e6-42fa-979f-26c3ca74bde3" />

### 2. Reset Test

Verifies the initialisation of the Master and Slave control signals following the assertion of the active-low reset signal. The Master transitions to the IDLE state, with the APB control signals deasserted.

<img width="1358" height="557" alt="APB_RESET" src="https://github.com/user-attachments/assets/960a10d8-bd2a-4fa2-b628-8a4024c80c25" />

### 3. Single Write and Single Read Test

Demonstrates a basic write transaction followed by a read transaction. The waveform illustrates the progression through the SETUP and ACCESS phases, the generation of the APB control signals, and the successful retrieval of the previously written data.

<img width="1547" height="567" alt="APB_SW_SR" src="https://github.com/user-attachments/assets/d6d1257d-16f6-4974-93f2-734330752e76" />

### 4. Multiple Write and Multiple Read Test

Verifies data transfers involving multiple memory locations. The waveform demonstrates the Master addressing different locations, writing data into the Slave memory, and subsequently retrieving the stored values.

<img width="1892" height="580" alt="APB_MW_MR" src="https://github.com/user-attachments/assets/f2169bdf-3626-4a2e-b9f8-433b0e87d9b0" />

### 5. Overwrite Test

Verifies the behaviour of writing new data to a memory location that already contains previously stored data. A subsequent read operation confirms that the updated value is retrieved.

<img width="1893" height="567" alt="APB_OVW" src="https://github.com/user-attachments/assets/ec6faff7-b4b8-4442-aafb-8ae4e115dd6b" />

### 6. Read from Unwritten Address

Examines the behaviour of a read transaction targeting an uninitialized memory location. Since the memory location has not previously been written to, the simulation displays an unknown (`X`) value, as expected for an uninitialized Verilog memory element.

<img width="1892" height="550" alt="APB_RD_XX" src="https://github.com/user-attachments/assets/b110c22a-fdd5-4b1b-b645-9ddc4941db7a" />

### 7. Back-to-Back Transfer Test

Demonstrates the execution of consecutive APB transactions without resetting the design between operations. The waveform illustrates successive transitions between IDLE, SETUP, and ACCESS while preserving the correct transaction information.

<img width="1452" height="587" alt="APB_BTB" src="https://github.com/user-attachments/assets/3d8aae77-c394-46c0-8dc6-d0f8d57ff28c" />

### 8. Alternate Read/Write Test

Verifies the handling of alternating write and read transactions. The waveform demonstrates changes in the operation type, address, and data signals across successive transactions.

<img width="1915" height="562" alt="APB_ALT_WR" src="https://github.com/user-attachments/assets/2d9900fa-b1dd-4179-b715-5cd0fd4a8668" />

### 9. Wait-State Test

Verifies the Master's response to a delayed Slave readiness indication. The `PREADY` signal is held LOW for multiple clock cycles using testbench control, simulating wait states. The Master is expected to remain in the ACCESS state, keeping the relevant APB control and transaction signals asserted until `PREADY` becomes HIGH.
*Note: The wait-state response is simulated through testbench control using Verilog `force` and `release` constructs. The original Slave RTL is not modified.*

<img width="1585" height="577" alt="APB_WAIT" src="https://github.com/user-attachments/assets/0e25c9fc-78d4-4602-8c44-5605ae0b99f5" />

### 10. Reset During an Active Transaction

Verifies the asynchronous reset behaviour when a transaction is interrupted during the ACCESS phase. The waveform demonstrates that asserting the active-low reset immediately returns the Master to IDLE and clears the APB control signals.

<img width="1887" height="578" alt="APB_RESET_TXN" src="https://github.com/user-attachments/assets/6079b8bf-5de2-4950-8d9d-3dd62ce92026" />

## Scope and Future Development

This project establishes a basic APB Master–Slave implementation and its directed functional verification environment. The current implementation focuses on fundamental read/write transactions and does not include features such as Slave error reporting through `PSLVERR` or a configurable wait-state mechanism within the Slave RTL.

Further development can include:

- Extending the Slave to support configurable wait states.
- Adding APB error-response handling.
- Developing a SystemVerilog-based verification environment using Transaction, Generator, Driver, Monitor, Scoreboard, and Environment components.
- Introducing constrained-random stimulus and additional functional coverage.
- Expanding the design to support more complex peripheral configurations.

Overall, the project provides practical experience in Verilog RTL development, FSM-based design, memory interfacing, bus transaction management, and functional verification using simulation.
This project is free to be used as a reference. Good Ideas should have No Borders.
