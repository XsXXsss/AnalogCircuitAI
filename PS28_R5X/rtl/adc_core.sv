// Integration boundary. Present one pair of staggered raw stage buses per clk.
// All pins synchronous. Strap bypass/eq_en/prbs while rst_n=0. Reset on mode change.
// freeze=1 keeps current weights and drops partially accumulated calibration blocks.
module adc_core #(parameter LOGN=12, EXT=3)(
 input wire clk,rst_n,ti_en,overlap_en,freeze,bypass,eq_en,prbs,clr,
 input wire [3:0] a1,a2,b1,b2,input wire [5:0] a3,b3,
 input wire [5:0] late,
 output wire valid, output wire [11:0] even,odd,
 output wire [27:0] raw,output wire raw_valid,output reg [15:0] flags,
 output reg [31:0] signature,output wire [1:0] commit,
 output wire signed [13:0] gain,offset,ua,ub,
 output wire signed [14:0] skew,
 output wire signed [9:0] va,vb, output wire signed [10:0] wa,wb);
 reg [31:0] seq;
 reg [39:0] fill;
 reg [3:0] a11,a12,a13,a21,a22,b11,b12,b21;
 reg [5:0] a31;
 wire [27:0] pins=prbs?seq[27:0]:{a1,a2,a3,b1,b2,b3};
 wire [5:0] last=pins[5:0];
 assign raw={a13,a22,a31,b12,b21,last};
 assign raw_valid=fill[2];
 always @(posedge clk) begin
   if(!rst_n)begin seq<=32'h1aceb00c; fill<=0; end
   else begin
      fill<={fill[38:0],1'b1};
      if(prbs)seq<={seq[30:0],seq[31]^seq[21]^seq[1]^seq[0]};
   end
   {a11,a21,a31,b11,b21}<=pins[27:6];
   a12<=a11;a13<=a12;a22<=a21;b12<=b11;
 end
 wire signed [18:0] ya,yb;
 wire signed [6:0] xa,ta,ra,xb,tb,rb;
 wire signed [13:0] au=prbs?14'sd173:bypass?14'sd0:ua;
 wire signed [13:0] bu=prbs?-14'sd259:bypass?14'sd0:ub;
 wire signed [9:0] av=prbs?-10'sd15:bypass?10'sd0:va;
 wire signed [9:0] bv=prbs?10'sd31:bypass?10'sd0:vb;
 wire signed [10:0] aw=prbs?11'sd75:bypass?11'sd0:wa;
 wire signed [10:0] bw=prbs?-11'sd53:bypass?11'sd0:wb;
 rebuild ca(clk,a13,a22,a31,au,av,aw,ya,xa,ta,ra);
 rebuild cb(clk,b12,b21,last,bu,bv,bw,yb,xb,tb,rb);
 wire learn=!freeze && !bypass && !prbs;
 wire sl_guard,sl_limit,tl_guard,tl_limit,which;
 wire run= !bypass || prbs;
 wire nl= (eq_en && run) || prbs;
 overlap_lms #(.EXT(EXT)) stage_lms(clk,rst_n,learn && overlap_en && fill[5],
    ya,yb,xa,ta,ra,xb,tb,rb,ua,ub,va,vb,wa,wb,commit[1],sl_guard,sl_limit,which);
 wire signed [18:0] a,b,an;
 wire signed [15:0] da,db;
 slope_bank fir(clk,run,nl,ya,yb,a,b,an,da,db);
 wire signed [13:0] dg=prbs?-14'sd577:bypass?14'sd0:gain;
 wire signed [13:0] ofq=prbs?14'sd233:bypass?14'sd0:offset;
 wire signed [14:0] dt=prbs?15'sd4067:bypass?15'sd0:skew;
 reg signed [18:0] ai,bi,ni;
 reg signed [19:0] ac,bc,nc;
 reg signed [13:0] oi;
 reg signed [15:0] ad,bd,ad1,bd1;
 reg signed [30:0] pm_t;
 reg signed [29:0] pm_g;
 wire signed [15:0] bq=(b+19'sd8)>>>4;
 wire signed [19:0] cg=(pm_g+30'sd8192)>>>14;
 wire signed [19:0] ct=(pm_t+31'sd8192)>>>14;
 always @(posedge clk)begin
    pm_g<=bq*dg; pm_t<=(run?db:16'sd0)*dt;
    ai<=a;bi<=b;ni<=an;oi<=ofq;
    ac<=ai;bc<=bi+cg-ct-oi;nc<=ni;
    ad<=nl?da:16'sd0;bd<=run?db:16'sd0;
    ad1<=ad;bd1<=bd;
 end
 ti_tracker #(.LOGN(LOGN)) channels(clk,rst_n,learn && ti_en && fill[39],
    ac,bc,nc,bd1,gain,offset,skew,commit[0],tl_guard,tl_limit);
 sampler_eq eq(clk,rst_n,nl,fill[39],ac,bc,ad1,bd1,valid,even,odd);
 wire clip=(even==0)||(odd==0)||(&even)||(&odd);
 wire [15:0] faults={2'b00,prbs && valid,commit,sl_limit,sl_guard,tl_limit,tl_guard,
                    valid && clip,prbs?6'd0:late};
 always @(posedge clk)begin
   if(!rst_n || clr)begin flags<=0; signature<=32'hffff_ffff;end
   else begin
      flags<=flags|faults;
      if(valid && prbs) signature<={signature[30:0],1'b0} ^
               (signature[31]?32'h04c11db7:32'd0) ^ {8'h0,even,odd};
   end
 end
endmodule
