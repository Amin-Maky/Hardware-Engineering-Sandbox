`timescale 1ns / 1ps

module signed_mul16 (
    input  wire         clk,
    input  wire         rst,
    input  wire         start,
    input  wire [15:0]  A,
    input  wire [15:0]  B,
    output reg  [31:0]  Product,
    output reg          Valid
);
    wire sign_A   = A[15];
    wire sign_B   = B[15];
    wire res_sign = sign_A ^ sign_B;

    wire [15:0] A_mag = sign_A ? (~A + 1'b1) : A;
    wire [15:0] B_mag = sign_B ? (~B + 1'b1) : B;
    wire [7:0] A_L = A_mag[7:0];
    wire [7:0] A_H = A_mag[15:8];
    wire [7:0] B_L = B_mag[7:0];
    wire [7:0] B_H = B_mag[15:8];

    wire [15:0] prod_LL, prod_LH, prod_HL, prod_HH;
    wire        valid_LL, valid_LH, valid_HL, valid_HH;

    uint_mul8 mul_00 (
        .clk(clk), .rst(rst), .start(start),
        .A(A_L), .B(B_L),
        .Product(prod_LL), .Valid(valid_LL)
    );

    uint_mul8 mul_01 (
        .clk(clk), .rst(rst), .start(start),
        .A(A_L), .B(B_H),
        .Product(prod_LH), .Valid(valid_LH)
    );

    uint_mul8 mul_10 (
        .clk(clk), .rst(rst), .start(start),
        .A(A_H), .B(B_L),
        .Product(prod_HL), .Valid(valid_HL)
    );

    uint_mul8 mul_11 (
        .clk(clk), .rst(rst), .start(start),
        .A(A_H), .B(B_H),
        .Product(prod_HH), .Valid(valid_HH)
    );
    wire [31:0] sum_partial;
    assign sum_partial = {16'd0, prod_LL} + 
                         ({8'd0, prod_LH, 8'd0}) + 
                         ({8'd0, prod_HL, 8'd0}) + 
                         ({prod_HH, 16'd0});

 
    always @(posedge clk) begin
        if (rst) begin
            Product <= 32'd0;
            Valid   <= 1'b0;
        end else begin

            if (valid_LL) begin
                Product <= res_sign ? (~sum_partial + 1'b1) : sum_partial;
                Valid   <= 1'b1;
            end else begin
                Valid   <= 1'b0;
            end
        end
    end

endmodule