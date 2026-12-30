
`include "topmod.v"
`timescale 1ns / 1ps

module tb_topmod();

    //TestBench Signals
    reg PCLK;
    reg PRESET_n;
    reg [31:0] wdata;
    reg [7:0] addr;
    reg write;
    reg transfer;
    wire [31:0] rdata;
    
    //APB Signals
    wire PSELx;
    wire PENABLE;
    wire PWRITE;
    wire [7:0] PADDR;
    wire [31:0] PWDATA;
    wire [31:0] PRDATA;
    wire PREADY;
    
    // FSM State Monitoring
    wire [1:0] master_state;
    assign master_state = DUT.APB_Master.present_state;
    reg [8*8:1] state_name;
    always @(*) begin
        case(master_state)
            2'b00: state_name = "IDLE";
            2'b01: state_name = "SETUP";
            2'b10: state_name = "ACCESS";
            default: state_name = "UNKNOWN";
        endcase
    end
    
    //DUT
    topmod DUT (
        .PCLK(PCLK),
        .PRESET_n(PRESET_n),
        .wdata(wdata),
        .addr(addr),
        .write(write),
        .transfer(transfer),
        .rdata(rdata),
        //APB Signals for monitoring
        .PSELx(PSELx),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PRDATA(PRDATA),
        .PREADY(PREADY)
    );   
    
    //Clock
    initial PCLK = 1'b0;
    always #5 PCLK = ~PCLK;
    
    //Reset Logic
    task reset;
        begin
            $display("RESET TEST");
            PRESET_n = 1'b0;    //Assert Reset
            //Initialize signals
            transfer = 1'b0;
            write = 1'b0;
            wdata = 32'h0;
            addr = 8'b0;
            //Deassert Reset
            #20;
            PRESET_n = 1'b1;
            #10;
        end
    endtask
    
    //Single Write
    task single_write(input [7:0] t_addr, input [31:0] t_data);
        begin
            $display("SINGLE WRITE TEST");
            @(negedge PCLK);
            addr = t_addr;
            wdata = t_data;
            write = 1'b1;   //Write Operation
            transfer = 1'b1;    //at this stage, the write operation is completed
            //We now deassert the transfer
            @(negedge PCLK);
            transfer = 1'b0;    //No more transfer since this is single write
            //wait for the successful transfer by checking PSEL, PENABLE and PREADY)
            wait(PSELx && PENABLE && PREADY);   
            @(posedge PCLK);
            #1; $display("Address = %0h | Data = %0h", t_addr, t_data);   
            //Check
            if(DUT.APB_Slave.mem[t_addr] === t_data)
                $display("WRITE TEST PASSED");
            else
                $display("WRITE TEST FAILED | Actual Memory = %h",DUT.APB_Slave.mem[t_addr]);         
        end
    endtask
    
    // Single Read
    task single_read(input [7:0] t_addr, input [31:0] t_expected);
        begin
            $display("SINGLE READ TEST");
            @(negedge PCLK);
            addr = t_addr;
            write = 1'b0;   // Read Operation
            transfer = 1'b1;
            // Transfer is over, deassert transfer
            @(negedge PCLK);
            transfer = 1'b0;
            // Wait for successful transfer
            wait(PSELx && PENABLE && PREADY);
            @(posedge PCLK);
            #1;
            $display("Address = %0h | Read Data = %0h", t_addr, rdata);
            // Check
            if(rdata === t_expected)
                $display("READ TEST PASSED");
            else
                $display("READ TEST FAILED | Expected = %0h | Actual = %0h",t_expected, rdata);
        end
    endtask
    
    //Multiple Write
    task multi_write();
        begin
            $display("MULTIPLE WRITE TEST");
            single_write(8'h10, 32'h12345678);  //write1
            single_write(8'h20, 32'hdeadcafe);  //write2
            single_write(8'h30, 32'hcafebead);  //write3
            single_write(8'h40, 32'hFAFABABA);  //write4
        end
    endtask
    
    //Multiple Read
    task multi_read();
        begin
            $display("MULTIPLE READ TEST");
            single_read(8'h10, 32'h12345678);  //read1
            single_read(8'h20, 32'hdeadcafe);  //read2
            single_read(8'h30, 32'hcafebead);  //read3
            single_read(8'h40, 32'hFAFABABA);  //read4
        end
    endtask
    
    //OverWrite the same location
    task overwrite_test();
        begin
            $display("OVERWRITE TEST");
            //first write
            single_write(8'h10,32'h12345678);
            //overwrite
            single_write(8'h10,32'hDEADCAFE);
            //read back over-written location
            single_read(8'h10,32'hDEADCAFE);
        end
    endtask
    
    //Read from Unwritten Address
    task read_unwritten();
        begin
            $display("READ FROM UNWRITTEN ADDRESS TEST");
            reset();    //Call the reset task to reset the memory
            single_read(8'h10, 32'hxxxx_xxxx);  //expect X
        end
    endtask
    
    //Back-to-Back Transactions
    task back_to_back();
        begin
            $display("BACK TO BACK TEST");
            reset();
            //back to back write
            single_write(8'h10, 32'h12345678);
            single_write(8'h30, 32'hCADECAFE);
            //back to back read
            single_read(8'h10, 32'h12345678);
            single_read(8'h30, 32'hCADECAFE);
        end
    endtask
    
    //Alternate Read Write
    task alternate_read_write();
        begin
            $display("ALTERNATE WRITE READ TEST");
            reset();
            //write once read once
            single_write(8'h10, 32'h12345678);
            single_read(8'h10, 32'h12345678);
            //write again read again
            single_write(8'h30, 32'hCADECAFE);
            single_read(8'h30, 32'hCADECAFE);
        end
    endtask
    
    //Wait State
    task wait_state_test();
        begin
            $display("WAIT STATE TEST");
            reset();
            // Force PREADY low to simulate wait states
            force DUT.APB_Slave.PREADY = 1'b0;
            // Initiate a write transaction
            @(negedge PCLK);
            addr = 8'h10;
            wdata = 32'h12345678;
            write = 1'b1;
            transfer = 1'b1;
            @(negedge PCLK);
            transfer = 1'b0;
            // Wait until Master enters ACCESS
            wait(PSELx && PENABLE);
            $display("[%0t] Master entered ACCESS", $time);
            // Simulate two wait cycles
            repeat(2) begin
                @(posedge PCLK);
                #1;
                if (master_state !== 2'b10)
                    $display("[%0t] FAIL: Master left ACCESS during wait state", $time);
                else
                    $display("[%0t] PASS: Master remains in ACCESS", $time);

                if (PSELx !== 1'b1 || PENABLE !== 1'b1)
                    $display("[%0t] FAIL: APB control signals changed during wait", $time);
                else
                    $display("[%0t] PASS: PSELx and PENABLE remain asserted", $time);

                if (PREADY !== 1'b0)
                    $display("[%0t] FAIL: PREADY should remain LOW", $time);
            end
            // Release the wait state by asserting PREADY
            @(negedge PCLK);
            force DUT.APB_Slave.PREADY = 1'b1;
            $display("[%0t] PREADY asserted - completing transaction", $time);
            @(posedge PCLK);
            #1;
            // Check whether Master completed the transaction
            if (master_state === 2'b00 &&
                PSELx === 1'b0 &&
                PENABLE === 1'b0) begin
                $display("[%0t] PASS: Master completed transaction", $time);
            end
            else begin
                $display("[%0t] FAIL: Master did not complete transaction", $time);
            end
            // Release the forced signal
            release DUT.APB_Slave.PREADY;
            // Check memory contents
            if (DUT.APB_Slave.mem[8'h10] === 32'h12345678)
                $display("[%0t] PASS: Memory write successful", $time);
            else
                $display("[%0t] FAIL: Memory write unsuccessful", $time);
        end
    endtask
    
    //Reset During Transaction
    task reset_during_transaction();
        begin
            $display("RESET DURING ACTIVE TRANSACTION TEST");
            reset();
            // Hold PREADY LOW to keep Master in ACCESS
            force DUT.APB_Slave.PREADY = 1'b0;
            // Initiate a write transaction
            @(negedge PCLK);
            addr = 8'h20;
            wdata = 32'hDEADBEEF;
            write = 1'b1;
            transfer = 1'b1;
            @(negedge PCLK);
            transfer = 1'b0;
            // Wait until Master enters ACCESS
            wait(PSELx && PENABLE);
            $display("[%0t] Master entered ACCESS", $time);
            // Allow two wait cycles
            repeat(2) begin
                @(posedge PCLK);
                #1;
            end
            // Confirm Master is still in ACCESS
            if (master_state === 2'b10 && PSELx && PENABLE)
                $display("[%0t] PASS: Master is in active ACCESS phase", $time);
            else
                $display("[%0t] FAIL: Master did not remain in ACCESS", $time);
            // Assert reset during active transaction
            @(negedge PCLK);
            PRESET_n = 1'b0;
            #1;
            // Verify reset behaviour
            if (master_state === 2'b00 && PSELx === 1'b0 && PENABLE === 1'b0) begin
                $display("[%0t] PASS: Master returned to IDLE after reset", $time);
            end
            else begin
                $display("[%0t] FAIL: Master did not reset correctly", $time);
            end

            if (PREADY === 1'b0)
                $display("[%0t] PASS: PREADY is LOW during reset", $time);
            else
                $display("[%0t] FAIL: PREADY is not LOW during reset", $time);

            // Release forced PREADY
            release DUT.APB_Slave.PREADY;
            // Deassert reset
            @(negedge PCLK);
            PRESET_n = 1'b1;
            $display("[%0t] Reset released", $time);
        end
    endtask
    
    //Monitor
    initial begin
        $monitor("Time = %0t | State = %b | Reset = %0d | PSEL = %0b | PENABLE = %0b | PWRITE = %0b | PADDR = %0h | PWDATA = %0h | PRDATA = %0h | PREADY = %0b | RDATA = %0h",
        $time, master_state, PRESET_n, PSELx, PENABLE, PWRITE,
        PADDR, PWDATA, PRDATA, PREADY, rdata
        );
    end
    
    //Invoke Test
    initial begin
        $display("******** TEST BENCH TESTS ********");
        reset();
        single_write(8'h10, 32'h12345678);
        single_read(8'h10, 32'h12345678);
        multi_write();
        multi_read();
        overwrite_test();
        read_unwritten();
        back_to_back();
        alternate_read_write();
        wait_state_test();
        reset_during_transaction();
        #300 $finish();
    end
endmodule
