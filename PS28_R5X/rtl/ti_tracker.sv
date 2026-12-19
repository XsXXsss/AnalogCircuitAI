// Channel B referred to A. One pair per 7 clocks, one signed multiplier.
// LOGN = 7..14. Accumulators become serial normalizers after each block.
module ti_tracker #(parameter LOGN=12)(
 input wire clk,rst_n,en, input wire signed [19:0] a0,b0,an,
 input wire signed [15:0] d0,
 output reg signed [13:0] gain,offset, output reg signed [14:0] skew,
 output reg commit,guard,limited);
 localparam W=32+LOGN;
 reg [3:0] ph;
 reg [LOGN-1:0] n;
 reg signed [15:0] a,b,z,d;
 reg signed [15:0] lhs,rhs;
 reg signed [W-1:0] aa,gg,zz,dd,tt;
 reg signed [LOGN+21:0] os;
 reg bad,plus,minus;
 reg round_g,round_t;
 wire signed [15:0] sample=(a0+20'sd8)>>>4;
 wire signed [15:0] nx=(an+20'sd8)>>>4;
 wire signed [15:0] bn=(b0+20'sd8)>>>4;
 always @* begin
    case(ph)
      1:begin lhs=a;rhs=a;end
      2:begin lhs=b-a;rhs=b+a;end
      3:begin lhs=b;rhs=z;end
      4:begin lhs=d;rhs=z;end
      5:begin lhs=z;rhs=z;end
      default:begin lhs=0;rhs=0;end
    endcase
 end
 wire signed [31:0] prod=lhs*rhs;
 wire signed [W-1:0] ng=$signed(gain)-(gg+$signed({1'b0,round_g}));
 wire signed [W-1:0] nt=$signed(skew)+tt+$signed({1'b0,round_t});
 wire signed [LOGN+21:0] noff=$signed(offset)+((os+(1<<(LOGN-1)))>>>LOGN);
 // z collapses at DC. At fs/4, z = -2*A in either lane, so 4*aa-zz vanishes.
 wire reject=bad || !plus || !minus || aa<(64'sd65536<<<LOGN) ||
     dd<(64'sd4096<<<LOGN) || zz<(64'sd4096<<<LOGN) || (aa<<<2)-zz<(aa>>>6);
 wire over=(ng>7864 || ng< -7864 || noff>4096 || noff< -4096 || nt>12583 || nt< -12583);
 wire start=ph==0 && n==0;
 always @(posedge clk)begin
   commit<=0;guard<=0;limited<=0;
   if(!rst_n)begin gain<=0;offset<=0;skew<=0;end
   if(!rst_n || !en)begin ph<=0;n<=0;end
   else begin
     if(start)begin
       aa<=0;gg<=0;zz<=0;tt<=0;dd<=0;round_g<=0;round_t<=0;
     end
     case(ph)
       0: begin
           a<=sample; b<=bn; z<=nx-sample; d<=d0;
           bad<=(!start && bad) || a0< -131072 || a0>131071 || b0< -131072 || b0>131071;
           plus<=(!start && plus) || sample>256;
           minus<=(!start && minus) || sample< -256;
           os<=(start?0:os)+b0-a0; ph<=1;
       end
       1:begin aa<=aa+prod; ph<=2;end
       2:begin gg<=gg+prod; ph<=3;end
       3:begin tt<=tt+prod; ph<=4;end
       4:begin dd<=dd+prod; ph<=5;end
       5:begin zz<=zz+prod; ph<=6;end
       6:begin
          n<=n+1'b1;
          if(&n)begin guard<=reject;ph<=reject?0:7;end
          else ph<=0;
       end
       7:begin
          if(aa>=131072) begin aa<=aa>>>1;round_g<=gg[0];gg<=gg>>>1;end
          if(dd>=262144) begin dd<=dd>>>1;round_t<=tt[0];tt<=tt>>>1;end
          if(aa<131072 && dd<262144)ph<=8;
       end
       8:begin
          ph<=0;
          if(over)limited<=1;
          else begin gain<=ng[13:0];skew<=nt[14:0];offset<=noff[13:0];commit<=1;end
       end
       default:begin ph<=0;n<=0;guard<=1;end
     endcase
   end
 end
endmodule
