`timescale 1ns / 1ps

module uint_mul8(
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire [7:0]  A,
    input  wire [7:0]  B,
    output reg  [15:0] Product,
    output reg         Valid
    );


    // ----------------------------------------------------------
    // State encoding
    // ----------------------------------------------------------
    localparam [1:0] IDLE = 2'd0,
                     CALC = 2'd1,
                     DONE = 2'd2;

	 reg [1:0] state, next_state;

    // ----------------------------------------------------------
    // Datapath registers
    // ----------------------------------------------------------
    reg [8:0] ACC;
    reg [7:0] M , Q;
    reg [2:0] counter;

    wire [8:0] A_plus_M;

    assign A_plus_M = ACC + M;

    // ----------------------------------------------------------
    // FSM control signals
    // ----------------------------------------------------------
    reg load_operands;
    reg calculate;
    reg capture_result;


    // ==========================================================
    // FSM PART 1: State Register
    // ==========================================================
    always @(posedge clk) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end


    // ==========================================================
    // FSM PART 2: Next-State Logic
    // ==========================================================
    always @(*) begin

        next_state = state;

        case (state)

            IDLE: begin
                if (start)
                    next_state = CALC;
            end

            CALC: begin
                if (counter == 3'd0)
                    next_state = DONE;
            end

            DONE: begin
                next_state = IDLE;
            end

            default: begin
                next_state = IDLE;
            end

        endcase
    end


    // ==========================================================
    // FSM PART 3: Output Logic
    // ==========================================================
	always@(*) begin 
	
		load_operands =1'b0 ;
		calculate =0;
		capture_result =0;
	
		case(state)
		
			IDLE: begin
				load_operands = start;
			end

			CALC: begin
				calculate =1;
			end

			DONE: begin
				capture_result =1;
			end
			
			default: begin
			end

		endcase
	end

    // ==========================================================
    // DATAPATH
    // ==========================================================
	always @(posedge clk)begin
		if(rst) 
        begin
			// ...
			ACC     <= 9'd0;
			M       <= 9'd0;
			Q       <= 8'd0;
			counter <= 3'd0;
			Product <= 16'd0;
			Valid   <= 1'b0;
			
		end else 
        begin
		
			Valid <= 1'b0;
		
			// Load operands
			if(load_operands ==1'b1) 
            begin
				M <= {1'b0,A};
				Q <= B;
				ACC <= 9'd0;
				counter <=3'd7;
			end
			
			// Multiply operation
			if(calculate == 1'b1)
            begin
				if(Q[0] == 1'b1)begin
					{ACC,Q} <= {1'b0,A_plus_M,Q[7:1]};
				end else begin
					{ACC,Q} <= {1'b0,ACC     ,Q[7:1]};
				end
				
				counter <= counter - 3'd1;
				
			end
			
			// Capture result
			if(capture_result == 1'b1) 
            begin
				Valid <= 1'b1;
				Product <= {ACC[7:0],Q}; 
			end
		
		end
	
	end



endmodule
