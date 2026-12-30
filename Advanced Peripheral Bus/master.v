
//APB Master

module master(

    //APB Signals
    input wire PCLK,
    input wire PRESET_n,
    input wire [31:0] PRDATA,   //32 Bit Read Data bus from slave
    input wire PREADY,  //slave ready wire
    
    output reg PSELx,   //Slave Select
    output reg [31:0] PWDATA, //32 Bit Write Data bus to slave
    output reg PWRITE,  //Read or Write Operation ?
    output reg [7:0] PADDR, //8 Address Locations
    output reg PENABLE, //Address Phase or Data Phase
    
    //Testbench Signals
    input wire [31:0] wdata,    //write this data to slave
    input wire [7:0] addr,      //write/read on/from this address
    input wire write,           //write or read 
    input wire transfer,        //any pending operation ?
	
	output reg [31:0] rdata		//to send back to Testbench
);

    //FSM States
    parameter IDLE = 2'b00;
    parameter SETUP = 2'b01;
    parameter ACCESS = 2'b10;
    
    reg [1:0] present_state, next_state;
    
    //Present State Logic
    always@(posedge PCLK or negedge PRESET_n)begin
        if(!PRESET_n)
            present_state <= IDLE;
        else
            present_state <= next_state;
    end
    
    //Next State Logic
    always@(*)begin
        case(present_state)
            IDLE : begin
                        if(transfer)				//Any available transfer ?
                            next_state = SETUP;		//Yes
                        else
                            next_state = IDLE;		//No
                   end
            SETUP : begin
						next_state = ACCESS;	//Unconditional Transition
                    end
            
            ACCESS : begin
						if(!PREADY)					//slave is not ready? Stay in same State
							next_state = ACCESS;
					    else if(PREADY && transfer)	//if slave is ready, and there is remaining transfer
							next_state = SETUP;		//go to SETUP State for next state
						else next_state = IDLE;		//else go back to IDLE State
					 end
			default : next_state = IDLE;
        endcase 
    end
	
	//Output Logic for each State
	always@(posedge PCLK or negedge PRESET_n)begin
		if(!PRESET_n)begin
			PSELx <= 1'b0;		
			PADDR <= 8'b0;
			PWDATA <= 32'h0;
			PENABLE <= 1'b0;
			PWRITE <= 1'b0;		
			rdata <= 32'h0;
		end
		else begin
			if(present_state == ACCESS && !PWRITE && PREADY)
				rdata <= PRDATA;	//Write Operation already done in Setup Phase
			/*
				This is a deliberate design choice. Read Data must access the present state. But APB timings might be
				affected if we do not use next state logic. Thus, Read Operation is seperated completely since it depends
				on a different state.
			*/
			case(next_state)
				
				IDLE : begin
							PSELx <= 1'b0;	//Master does not communicate with slave
							PENABLE <= 1'b0;
							PADDR <= 8'b0;		//Optional, since PSELx is low
							PWDATA <= 32'b0;	//Optional, since PSELx is low
					   end
				SETUP : begin
							PSELx <= 1'b1;
							PENABLE <= 1'b0;	//Address Phase
							PADDR <= addr;		//assign the Address
							PWDATA <= wdata;		//assign the Data
							PWRITE <= write;	//decide whether it is read/write Operation
						end
				ACCESS : begin
							PSELx <= 1'b1;
							PENABLE <= 1'b1;	//Data Phase
							//Nothing Else - everything else is assigned in SETUP Phase
						 end
				default : begin
							PSELx <= 1'b0;
							PENABLE <= 1'b0;
						  end
			endcase
		end
	end
endmodule