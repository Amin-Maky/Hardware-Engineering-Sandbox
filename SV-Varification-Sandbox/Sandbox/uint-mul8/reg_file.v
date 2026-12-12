module reg_file(
	input wire clk,
	input wire w,
	input wire [4:0] wadder,
	input wire [31:0] wdata,
	input wire [4:0] radder1,
	input wire [4:0] radder2,
	output wire [31:0] rdata1,
	output wire [31:0] rdata2
	);

	reg [31:0] regs [0:31];
	
	integer i;
	initial 
	begin
	    for(i = 0;i < 32; i = i + 1 )
	    begin
			regs [i] <= i;
		end
	end


	always @(posedge clk)
	begin
	   if (w) 
	   begin
	       regs[wadder] <= wdata;
	   end 	
    end

	assign rdata1 = regs[radder1];
	assign rdata2 = regs[radder2];

endmodule
