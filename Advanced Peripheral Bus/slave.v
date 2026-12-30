
//APB Slave 
//Slave will be a memory module.
//One Slave

module slave(

	//APB Signals
	input wire PCLK,
	input wire PRESET_n,
	input wire [7:0]PADDR,
	input wire [31:0]PWDATA,
	input wire PSELx,
	input wire PENABLE,
	input wire PWRITE,
	
	output reg [31:0]PRDATA,
	output reg PREADY
    );
	
	//Memory Declaration
	reg [31:0] mem [255:0];		//Master has 256 address locations. Slave must have 256 locations
	
	//Reset Logic and Initial Logic
	always@(posedge PCLK or negedge PRESET_n)begin
		if(!PRESET_n)begin		//Slave is Reset
			PREADY <= 1'b0;		
			PRDATA <= 32'b0;	
		end
		else begin
			PREADY <= 1'b0;		//Not Asserted until end of transaction
			if(PSELx)begin		//Slave is selected
				
				//Read Operation
				if(!PWRITE && PENABLE)begin
					PRDATA <= mem[PADDR];		//Master is Reading Data.
					PREADY <= 1'b1;				//Read Operation Completed
				end
				
				//Write Operation
				if(PWRITE && PENABLE)begin
					mem[PADDR] <= PWDATA;		//Master is Writing Data.
					PREADY <= 1'b1;				//Write Operation Completed
				end
			end		
		end
	end 
	
endmodule
