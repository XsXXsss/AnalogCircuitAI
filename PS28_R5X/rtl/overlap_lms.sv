// Spectral-null block LMS. Enable ONLY when the signal in each lane is
// band limited to 400 MHz and the upper band is reserved. 0 <= EXT <= 4.
// Alternating blocks reuse a 13-cycle MAC and one 16x7 correlator.
module overlap_lms #(parameter EXT=3)(
 input wire clk,rst_n,en, input wire signed [18:0] ya,yb,
 input wire signed [6:0] xa,ta,ra,xb,tb,rb,
 output reg signed [13:0] ua,ub, output reg signed [9:0] va,vb,
 output reg signed [10:0] wa,wb,output reg commit,guard,limited,output reg lane);
 localparam N=48<<EXT;
 reg [4:0] ph;
 reg [5+EXT:0] count;
 wire signed [18:0] y=lane?yb:ya;
 wire signed [6:0] x=lane?xb:xa, t=lane?tb:ta, r=lane?rb:ra;
 reg signed [6:0] cx,ct,cr;
 reg signed [28:0] mac;
 // h=(1-z^-1)^4 (1-z^-1+z^-2)^4, zero phase at the center lag.
 reg signed [28:0] tap;
 always @* case(ph)
    0,12:tap=y;
    1,11:tap=-(y<<<3);
    2,10:tap=y<<<5;
    3,9:tap=-((y<<<6)+(y<<<4)+(y<<<2));
    4,8:tap=(y<<<7)+(y<<<5);
    5,7:tap=(y<<<4)+(y<<<3)-(y<<<8);
    6:tap=(y<<<8)+(y<<<2)+(y<<<1);
    default:tap=0;
 endcase
 wire signed [28:0] sum=mac+tap;
 wire signed [20:0] e=(sum+29'sd128)>>>8;
 wire [20:0] mag=e[20] ? -e:e;
 reg signed [15:0] err;
 reg [21+EXT:0] l1;
 reg [1:0] excursions;
 reg bad,wide;
 // Two LSB at start, then 0.625 LSB while tracking. Keep each lane
 // armed through freeze. A reset restores conservative acquisition.
 reg [1:0] armed;
 // |err| <= 32768, |x| <= 15, |t| <= 63, |r| <= 41.
 // Bound each accumulator independently over N windows, including bad blocks.
 reg signed [25+EXT:0] gu;
 reg signed [27+EXT:0] gv;
 reg signed [26+EXT:0] gw;
 // Acquire only on a substantial first-order gradient. The cubic term
 // alone cannot authorize learning. Keep the old tracking hysteresis.
 localparam signed [31:0] START_U=512*N, START_V=2048*N;
 wire excitation=(gu>=START_U || gu<= -START_U || gv>=START_V || gv<= -START_V);
 wire low_confidence=!armed[lane] && l1>N*128 && !excitation;
 wire wake_up=armed[lane] || (l1>N*128 && excitation);
 wire signed [6:0] feature=(ph==13)?cx:(ph==14)?ct:(ph==15)?cr:7'sd0;
 wire signed [22:0] grad=err*feature;
 wire signed [31:0] du=wide?((gu+(256<<EXT))>>>(9+EXT)):((gu+(128<<EXT))>>>(8+EXT));
 wire signed [31:0] dv=(gv+(2048<<EXT))>>>(12+EXT);
 wire signed [31:0] dw=wide?((gw+(512<<EXT))>>>(10+EXT)):((gw+(128<<EXT))>>>(8+EXT));
 wire signed [24:0] nu=$signed(lane?ub:ua)-du;
 // Same residue-cell design in both stages. Softly regularize the
 // fine correction towards u/16 while retaining its independent gradient.
 // Sum in 15 bits so the rounding bias cannot wrap at the u limit.
 wire signed [14:0] oldu=$signed(lane?ub:ua);
 wire signed [11:0] oldv=$signed(lane?vb:va);
 wire signed [11:0] target_v=(oldu+15'sd8)>>>4;
 wire signed [11:0] pull_v=(oldv-target_v+12'sd4)>>>3;
 wire signed [24:0] nv=oldv-dv-pull_v;
 // Regularize the cubic coefficient even for isolated large |x| codes.
 wire signed [11:0] oldw=$signed(lane?wb:wa);
 wire signed [11:0] leak=(oldw+12'sd4)>>>3;
 wire signed [24:0] nw=oldw-dw-leak;
 wire signed [13:0] cu=nu>7168 ? 14'sd7168:nu< -7168 ? -14'sd7168:nu[13:0];
 wire signed [9:0] cv=nv>480 ? 10'sd480:nv< -480 ? -10'sd480:nv[9:0];
 wire signed [10:0] cw=nw>992 ? 11'sd992:nw< -992 ? -11'sd992:nw[10:0];
 wire reject=bad || l1>N*8192 || excursions!=2'b11;
 wire block_end=ph==16 && count==N-1;
 always @(posedge clk) begin
    commit<=0;guard<=0;limited<=0;
    if(!rst_n) begin armed<=0; ua<=0;ub<=0;va<=0;vb<=0;wa<=0;wb<=0;end
    if(!rst_n || !en) lane<=0;
    else if(block_end) lane<=~lane;
    if(!rst_n || !en || block_end) begin
        ph<=0;count<=0;bad<=0;wide<=0;gu<=0;gv<=0;gw<=0;l1<=0;excursions<=0;
    end else begin
        ph<=ph==16?0:ph+1'b1;
        if(ph==16)count<=count+1'b1;
        if(ph<=12)mac<=ph==0?tap:sum;
        if(ph==6) begin
            cx<=x;ct<=t;cr<=r;
            if(x>=13 || x<=-13)wide<=1;
            if(y>8192) excursions[1]<=1;
            if(y< -8192) excursions[0]<=1;
            if(y>131071 || y< -131072 || t==63 || t== -63)bad<=1;
        end
        if(ph==12)begin
            if(mag>32767) bad<=1;
            err<=e[15:0]; l1<=l1+mag[15:0];
        end
        if(ph==13)gu<=gu+grad;
        if(ph==14)gv<=gv+grad;
        if(ph==15)gw<=gw+grad;
    end
    if(rst_n && en && block_end)begin
        guard<=reject || low_confidence;
        if(!reject && wake_up && l1>N*40)begin
            armed[lane]<=1;
            limited<=(nu>7168 || nu< -7168 || nv>480 || nv< -480 || nw>992 || nw< -992);
            commit<=1;
            if(lane)begin ub<=cu;vb<=cv;wb<=cw;end
            else begin ua<=cu;va<=cv;wa<=cw;end
        end
    end
 end
endmodule

