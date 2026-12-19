`timescale 1ns/1ps
// 8 MHz one-bit PDM to signed 32-bit PCM at 10,000 conversions/s.
// Fixed M8. 5-stage CIC /32 followed by 27 symmetric, signed Q29 taps /25.
// Passband half-power frequency 5250 Hz. First null 8 MHz / 672.
// One output frame is discarded at startup. The signed output has a 15/16 guard.
module sdm32_precise (
    input wire clk, input wire reset, input wire pdm,
    output reg signed [31:0] pcm, output reg valid
);
    function automatic signed [29:0] dc_coef;
        input [6:0] idx;
        begin
            case (idx)
                7'd0: dc_coef = 30'sd1137189;
                7'd1: dc_coef = 30'sd4826552;
                7'd2: dc_coef = 30'sd11636185;
                7'd3: dc_coef = 30'sd21054879;
                7'd4: dc_coef = 30'sd31663407;
                7'd5: dc_coef = 30'sd41602890;
                7'd6: dc_coef = 30'sd49123683;
                7'd7: dc_coef = 30'sd53057969;
                7'd8: dc_coef = 30'sd53102920;
                7'd9: dc_coef = 30'sd49864695;
                7'd10: dc_coef = 30'sd44673441;
                7'd11: dc_coef = 30'sd39229418;
                7'd12: dc_coef = 30'sd35172506;
                7'd13: dc_coef = 30'sd33678196;
                7'd14: dc_coef = 30'sd35172506;
                7'd15: dc_coef = 30'sd39229418;
                7'd16: dc_coef = 30'sd44673441;
                7'd17: dc_coef = 30'sd49864695;
                7'd18: dc_coef = 30'sd53102920;
                7'd19: dc_coef = 30'sd53057969;
                7'd20: dc_coef = 30'sd49123683;
                7'd21: dc_coef = 30'sd41602890;
                7'd22: dc_coef = 30'sd31663407;
                7'd23: dc_coef = 30'sd21054879;
                7'd24: dc_coef = 30'sd11636185;
                7'd25: dc_coef = 30'sd4826552;
                7'd26: dc_coef = 30'sd1137189;
                default: dc_coef = 30'sd0;
            endcase
        end
    endfunction
    localparam [2:0] DISCARD=3'd1;
    reg signed [26:0] integ[0:4], delay_q[0:4];
    wire signed [26:0] isum[0:5], comb[0:5];
    assign isum[0]=pdm?27'sd1:-27'sd1;
    assign comb[0]=isum[5];
    genvar g;
    generate for (g=0;g<5;g=g+1) begin : cic
        assign isum[g+1]=integ[g]+isum[g];
        assign comb[g+1]=comb[g]-delay_q[g];
    end endgenerate
    // Each CIC output contributes to at most 5 successive 10 kS/s frames.
    // Add one product per clock. Shift accumulators only at frame boundaries.
    reg signed [26:0] datum;
    reg signed [60:0] acc[0:4];
    reg [4:0] cycle, position;
    reg [2:0] lane, warmup;
    reg [6:0] addr;
    reg pending, last;
    wire signed [29:0] coefficient=dc_coef(addr);
    wire signed [56:0] product=datum*coefficient;
    wire signed [60:0] sum=acc[lane]+{{4{product[56]}},product};
    wire signed [60:0] result=(sum+61'sd4194304) >>> 23;
    integer i;
    always @(posedge clk) begin
        if (reset) begin
            pcm<=0;valid<=0;cycle<=0;position<=0;datum<=0;
            lane<=0;warmup<=0;addr<=0;pending<=0;last<=0;
            for (i=0;i<5;i=i+1) begin
                integ[i]<=0;delay_q[i]<=0;acc[i]<=0;
            end
        end else begin
            valid<=0;
            cycle<=cycle+1'b1;
            for (i=0;i<5;i=i+1) integ[i]<=isum[i+1];
            if (cycle==31) begin
                for (i=0;i<5;i=i+1) delay_q[i]<=comb[i];
                datum<=comb[5];
                addr<=7'd24-{2'b0,position};
                position<=(position==24)?0:position+1'b1;
                last<=(position==24);
                pending<=1;
                lane<=0;
            end
            if (pending) begin
                if (!last) acc[lane]<=sum;
                else begin
                    if (lane==0) begin
                        if (warmup<DISCARD) warmup<=warmup+1'b1;
                        else begin
                            valid<=1;
                            if(result>61'sd2147483647) pcm<=32'sh7fffffff;
                            else if(result< -61'sd2147483648) pcm<=32'sh80000000;
                            else pcm<=result[31:0];
                        end
                    end else acc[lane-1'b1]<=sum;
                    if (lane==4) acc[4]<=0;
                end
                if (lane==4) begin
                    pending<=0;
                    lane<=0;
                end else begin
                    lane<=lane+1'b1;
                    addr<=addr+7'd25;
                end
            end
        end
    end
endmodule
