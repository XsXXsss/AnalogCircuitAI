// Optional affine output stage. A register delays both paths by one clock.
// No adaptation. The host holds offset_code, gain_delta and enable stable
// at the edge sampling raw_valid. gain_delta is an increment, in units of 2^-30.
// The default converter instance does not include this stage.
module sdm32_trim (
    input wire clk, input wire reset, input wire raw_valid,
    input wire signed [31:0] raw,
    input wire enable,
    input wire signed [31:0] offset_code,
    input wire signed [23:0] gain_delta,
    output reg valid, output reg signed [31:0] code,
    output reg clipped
);
    wire signed [32:0] diff = $signed({raw[31],raw}) - $signed({offset_code[31],offset_code});
    wire signed [56:0] prod = diff * gain_delta;
    // Nearest integer. A tie is rounded toward positive infinity.
    wire signed [56:0] delta = (prod + 57'sd536870912) >>> 30;
    wire signed [56:0] corrected = $signed({{24{diff[32]}},diff}) + delta;
    always @(posedge clk) begin
        if (reset) begin
            valid <= 0;
            code <= 0;
            clipped <= 0;
        end else begin
            valid <= raw_valid;
            clipped <= 0;
            if (raw_valid) begin
                if (!enable) code <= raw;
                else if (corrected > 57'sd2147483647) begin
                    code <= 32'sh7fffffff;
                    clipped <= 1;
                end else if (corrected < -57'sd2147483648) begin
                    code <= 32'sh80000000;
                    clipped <= 1;
                end else code <= corrected[31:0];
            end
        end
    end
endmodule
