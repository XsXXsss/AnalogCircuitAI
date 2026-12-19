// PL14 R7D | TSMC 28 nm HPC+ | Verilog-2005 functional RTL
// Derived from the transistor-level netlist. No delays or analog models.
`default_nettype none
// Flash section in adc.scs. q[k] and b[k] map to qk and bk at latch k.
// Use BITS=4 for st1/st2/st3 and BITS=5 for st4. Both rails are inputs
// because q and b can both be low during comparator reset.
// Each output bit detects disjoint code intervals [k,k+step).
module pl14_r7d_encoder #(parameter integer BITS=4) (
    input wire [(1<<BITS)-1:1] q, b,
    output wire [BITS-1:0] y
);
    wire [(1<<BITS):1] upper;
    assign upper = {1'b1, b};
    genvar i, j;
    generate
        for (i=0; i<BITS; i=i+1) begin : g_bit
            localparam integer STEP = (1 << i);
            localparam integer TERMS = (1 << (BITS-1-i));
            wire [TERMS-1:0] hit;
            for (j=0; j<TERMS; j=j+1) begin : g_interval
                localparam integer K = (2*j+1)*STEP;
                assign hit[j] = q[K] & upper[K+STEP];
            end
            assign y[i] = |hit;
        end
    endgenerate
endmodule

// Alternative boundary at the four comparator banks of a single lane.
// Instantiate with p=ck, n=ckb for A, and p=ckb, n=ck for B.
// Requires pl14_r7d_merge.v. Do not double-encode the ADC's stage codes.
module pl14_r7d_flash_lane (
    input wire p, n,
    input wire [15:1] q1, b1, q2, b2, q3, b3,
    input wire [31:1] q4, b4,
    output wire [13:0] d
);
    wire [3:0] c1, c2, c3;
    wire [4:0] c4;
    pl14_r7d_encoder #(.BITS(4)) u1 (.q(q1), .b(b1), .y(c1));
    pl14_r7d_encoder #(.BITS(4)) u2 (.q(q2), .b(b2), .y(c2));
    pl14_r7d_encoder #(.BITS(4)) u3 (.q(q3), .b(b3), .y(c3));
    pl14_r7d_encoder #(.BITS(5)) u4 (.q(q4), .b(b4), .y(c4));
    pl14_r7d_merge u_merge (
        .p(p), .n(n), .c1(c1), .c2(c2), .c3(c3), .c4(c4), .d(d)
    );
endmodule
`default_nettype wire
