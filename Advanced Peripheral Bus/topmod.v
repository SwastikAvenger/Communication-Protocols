
`include "master.v"
`include "slave.v"

module topmod(
	input wire PCLK,
	input wire PRESET_n,
	
	//TestBench Signals (from testbench)
	input wire [31:0] wdata,
	input wire [7:0] addr,
	input wire write,
	input wire transfer,
	
	output wire [31:0] rdata ,
	
	//APB signals to wire. Exposed as outputs for monitoring
	//Can be declared as internal during Synthesis
	output wire PSELx,
	output wire PENABLE,
	output wire [7:0] PADDR,
	output wire [31:0] PWDATA,
	output wire [31:0] PRDATA,
	output wire PREADY,
	output wire PWRITE
);
	
	//Master DUT
	master APB_Master(
		.PCLK(PCLK),
		.PRESET_n(PRESET_n),
		.PRDATA(PRDATA),
		.PREADY(PREADY),
		.PSELx(PSELx),
		.PWDATA(PWDATA),
		.PWRITE(PWRITE),
		.PADDR(PADDR),
		.PENABLE(PENABLE),
		.wdata(wdata),
		.addr(addr),
		.write(write),
		.transfer(transfer),
		.rdata(rdata)
	);
	
	//Slave DUT
	slave APB_Slave(
		.PCLK(PCLK),
		.PRESET_n(PRESET_n),
		.PADDR(PADDR),
		.PSELx(PSELx),
		.PWDATA(PWDATA),
		.PENABLE(PENABLE),
		.PWRITE(PWRITE),
		.PRDATA(PRDATA),
		.PREADY(PREADY)
	);
endmodule