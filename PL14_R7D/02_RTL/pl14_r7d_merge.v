// PL14 R7D | TSMC 28 nm HPC+ | Verilog-2005 functional RTL
// Derived from the transistor-level netlist. No delays or analog models.
`default_nettype none
// Weight the four *aligned* unsigned stage codes and saturate to offset binary.
// The uncorrected maximum is 17551, so all arithmetic uses 15 bits.
module pl14_r7d_recode (
    input wire [3:0] c1, c2, c3,
    input wire [4:0] c4,
    output wire [13:0] code
);
    wire [14:0] raw_sum;
    wire [14:0] adjusted;
    assign raw_sum  = {1'b0, c1, 10'b0} + {4'b0, c2, 7'b0}
                    + {7'b0, c3, 4'b0}  + {10'b0, c4};
    assign adjusted = raw_sum - 15'd584;
    assign code = (raw_sum < 15'd584)   ? 14'd0 :
                  (raw_sum > 15'd16967) ? 14'h3fff : adjusted[13:0];
endmodule

// One instance per lane. p and n are complementary clock inputs.
// Keep the two clock domains related in STA. As in merge.scs, there is
// no reset. Ignore d until the pipeline has filled with valid stage codes.
module pl14_r7d_merge (
    input wire p, n,
    input wire [3:0] c1, c2, c3,
    input wire [4:0] c4,
    output reg [13:0] d
);
    reg [3:0] c1_n0, c1_n1, c3_n0, c2_p0;
    reg [3:0] c1_p, c2_p, c3_p;
    reg [4:0] c4_p;
    wire [13:0] next_code;
    always @(posedge n) begin
        c1_n0 <= c1;
        c1_n1 <= c1_n0;
        c3_n0 <= c3;
    end
    always @(posedge p) begin
        c1_p  <= c1_n1;
        c2_p0 <= c2;
        c2_p  <= c2_p0;
        c3_p  <= c3_n0;
        c4_p  <= c4;
        d     <= next_code;
    end
    pl14_r7d_recode u_recode (
        .c1(c1_p), .c2(c2_p), .c3(c3_p), .c4(c4_p), .code(next_code)
    );
endmodule

// Top at the adc.scs -> merge.scs boundary. ac1[0] is ac1_0, etc.
// Both 14-bit buses are parallel. a[0] and b[0] are the LSBs.
module pl14_r7d_digital (
    input wire ck, ckb,
    input wire [3:0] ac1, ac2, ac3,
    input wire [4:0] ac4,
    input wire [3:0] bc1, bc2, bc3,
    input wire [4:0] bc4,
    output wire [13:0] a, b
);
    pl14_r7d_merge u_even (
        .p(ck), .n(ckb), .c1(ac1), .c2(ac2), .c3(ac3), .c4(ac4), .d(a)
    );
    pl14_r7d_merge u_odd (
        .p(ckb), .n(ck), .c1(bc1), .c2(bc2), .c3(bc3), .c4(bc4), .d(b)
    );
endmodule
`default_nettype wire
