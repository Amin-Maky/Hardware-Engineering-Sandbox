module top_mul_regs (
    input  wire clk,
    input  wire rst,
    input  wire start,
    output reg  done
);

    // ---------------------------------------------------------
    // FSM State Encoding
    // ---------------------------------------------------------
    localparam [2:0] 
        S_IDLE      = 3'd0,
        S_READ      = 3'd1,
        S_START_MUL = 3'd2,
        S_WAIT_MUL  = 3'd3,
        S_WRITE     = 3'd4,
        S_DONE      = 3'd5;

    reg [2:0] current_state, next_state;
    reg [4:0] i_reg, next_i_reg;

    // ---------------------------------------------------------
    // Register File Signals
    // ---------------------------------------------------------
    reg         rf_w_en;
    reg  [4:0]  rf_wadder;
    reg  [4:0]  rf_radder1;
    reg  [4:0]  rf_radder2;
    reg  [31:0] rf_wdata;
    wire [31:0] rf_rdata1;
    wire [31:0] rf_rdata2;

    // ---------------------------------------------------------
    // Multiplier Signals
    // ---------------------------------------------------------
    reg         mul_start;
    wire        mul_valid;
    wire [31:0] mul_product;

    // ---------------------------------------------------------
    // Sub-module Instantiations
    // ---------------------------------------------------------
    
    // Register File Instantiation
    reg_file rf_inst (
        .clk     (clk),
        .w       (rf_w_en),
        .wadder  (rf_wadder),
        .wdata   (rf_wdata),
        .radder1 (rf_radder1),
        .radder2 (rf_radder2),
        .rdata1  (rf_rdata1),
        .rdata2  (rf_rdata2)
    );

    // Signed Multiplier Instantiation (16-bit to 32-bit)
    // Note: Passing the lower 16 bits of 32-bit registers to the multiplier
    signed_mul16 mul_inst (
        .clk     (clk),
        .rst     (rst),
        .start   (mul_start),
        .A       (rf_rdata1[15:0]), 
        .B       (rf_rdata2[15:0]),
        .Product (mul_product),
        .Valid   (mul_valid)
    );

    // ---------------------------------------------------------
    // Sequential Logic (Registers updates)
    // ---------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_state <= S_IDLE;
            i_reg         <= 5'd0;
        end else begin
            current_state <= next_state;
            i_reg         <= next_i_reg;
        end
    end

    // ---------------------------------------------------------
    // Combinational Logic (FSM Next State & Outputs)
    // ---------------------------------------------------------
    always @(*) begin
        // Default Assignments to prevent latches
        next_state = current_state;
        next_i_reg = i_reg;
        
        rf_radder1 = i_reg;
        rf_radder2 = i_reg + 5'd1;
        rf_wadder  = i_reg + 5'd2;
        rf_wdata   = mul_product;
        
        rf_w_en    = 1'b0;
        mul_start  = 1'b0;
        done       = 1'b0;

        case (current_state)
            S_IDLE: begin
                next_i_reg = 5'd0; // Initialize index
                if (start) begin
                    next_state = S_READ;
                end
            end
            
            S_READ: begin
                // Read is combinational in reg_file, data is ready immediately
                // Wait one cycle to ensure addresses stabilize before starting multiplier
                next_state = S_START_MUL;
            end
            
            S_START_MUL: begin
                // Trigger the multiplier start signal
                mul_start = 1'b1;
                next_state = S_WAIT_MUL;
            end
            
            S_WAIT_MUL: begin
                // Wait until the multiplication is complete
                if (mul_valid) begin
                    next_state = S_WRITE;
                end
            end
            
            S_WRITE: begin
                // Assert write enable to store the product in R[i+2]
                rf_w_en = 1'b1; 
                next_i_reg = i_reg + 5'd3;
                
                // Stop condition:
                // Reached the end of register file (Max index for i is 28, so i+2=30, next i=30 -> Stop)
                if (i_reg >= 5'd27) begin
                    next_state = S_DONE;
                end else begin
                    next_state = S_READ; // Loop back for next calculation
                end
            end
            
            S_DONE: begin
                done = 1'b1;
                // Wait for the main controller to deassert start before returning to IDLE
                if (!start) begin
                    next_state = S_IDLE;
                end
            end
            
            default: next_state = S_IDLE;
        endcase
    end
endmodule

