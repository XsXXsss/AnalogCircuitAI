// Optional final correction. Delay from the channel-corrected interface is 3 clocks.
// The read-only nonlinear model is shared by the two lanes.
module sampler_eq(input wire clk,rst_n,enable,valid_in,
    input wire signed [19:0] y_even,y_odd,input wire signed [15:0] d_even,d_odd,
    output wire valid_out,output wire [11:0] eq_even,eq_odd);
 reg [2:0] v;
 always @(posedge clk) if(!rst_n) v<=0; else v<={v[1:0],valid_in};
 assign valid_out=v[2];
 function automatic [21:0] coeff(input [6:0] index);
    case(index)
`include "rtl/eqrom.vh"
      default: coeff=0;
    endcase
 endfunction
 genvar i;
 generate for(i=0;i<2;i=i+1) begin : path
   wire signed [19:0] y=(i==0)? y_even:y_odd;
   wire signed [15:0] d=(i==0)? d_even:d_odd;
   wire [19:0] amp=y[19] ? -y : y;
   wire [6:0] idx=(|amp[19:17]) ? 7'd127 : amp[16:10];
   reg [21:0] table_q;
   reg signed [19:0] y1,y2;
   reg signed [15:0] d1;
   reg signed [28:0] product;
   reg [11:0] sat;
   wire signed [9:0] offset=table_q[21:12];
   wire signed [11:0] slope=table_q[11:0];
   wire signed [28:0] corr=(product+29'sd4096)>>>13;
   wire signed [28:0] code=((y2+corr)>>>6)+29'sd2048;
   always @(posedge clk) begin
     y1<=y;d1<=enable ? d : 16'sd0;
     table_q<=enable ? coeff(idx) : 22'd0;
     product<=d1*slope;
     y2<=y1[19] ? y1-offset : y1+offset;
     sat<=code<0 ? 12'd0 : code>4095 ? 12'd4095 : code[11:0];
   end
   if(i==0)assign eq_even=sat;
   else assign eq_odd=sat;
 end endgenerate
endmodule

