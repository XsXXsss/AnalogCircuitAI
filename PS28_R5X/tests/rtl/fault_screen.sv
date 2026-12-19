`timescale 1ps/1ps
module fault_screen;
 reg clk=0,rst_n=0,val=0;
 wire [31:0] signature;
 adc_core u(.clk(clk),.rst_n(rst_n),.ti_en(1'b0),.overlap_en(1'b0),.freeze(1'b1),
    .bypass(1'b0),.eq_en(1'b1),.prbs(1'b1),.clr(1'b0),.a1(4'd0),.a2(4'd0),.b1(4'd0),.b2(4'd0),
    .a3(6'd0),.b3(6'd0),.late(6'd0),.signature(signature));
 integer test_id,bit_id;
 reg [31:0] clean;
 wire [27:0] mask=28'd1<<bit_id;
 wire [27:0] injected=(u.seq[27:0]&~mask) | (val ? mask : 28'd0);
 initial begin

   for(test_id=-1;test_id<104;test_id=test_id+1)begin
     rst_n=0; repeat(3)begin #2 clk=1;#2 clk=0;end
     bit_id=test_id<0 ? -1 : (test_id>>1); val=test_id[0];
     if(test_id>=0 && test_id<56)force u.pins=injected;
     case(test_id)
   56: force u.eq.path[0].sat[0]=1'b0;
   57: force u.eq.path[0].sat[0]=1'b1;
   58: force u.eq.path[0].sat[1]=1'b0;
   59: force u.eq.path[0].sat[1]=1'b1;
   60: force u.eq.path[0].sat[2]=1'b0;
   61: force u.eq.path[0].sat[2]=1'b1;
   62: force u.eq.path[0].sat[3]=1'b0;
   63: force u.eq.path[0].sat[3]=1'b1;
   64: force u.eq.path[0].sat[4]=1'b0;
   65: force u.eq.path[0].sat[4]=1'b1;
   66: force u.eq.path[0].sat[5]=1'b0;
   67: force u.eq.path[0].sat[5]=1'b1;
   68: force u.eq.path[0].sat[6]=1'b0;
   69: force u.eq.path[0].sat[6]=1'b1;
   70: force u.eq.path[0].sat[7]=1'b0;
   71: force u.eq.path[0].sat[7]=1'b1;
   72: force u.eq.path[0].sat[8]=1'b0;
   73: force u.eq.path[0].sat[8]=1'b1;
   74: force u.eq.path[0].sat[9]=1'b0;
   75: force u.eq.path[0].sat[9]=1'b1;
   76: force u.eq.path[0].sat[10]=1'b0;
   77: force u.eq.path[0].sat[10]=1'b1;
   78: force u.eq.path[0].sat[11]=1'b0;
   79: force u.eq.path[0].sat[11]=1'b1;
   80: force u.eq.path[1].sat[0]=1'b0;
   81: force u.eq.path[1].sat[0]=1'b1;
   82: force u.eq.path[1].sat[1]=1'b0;
   83: force u.eq.path[1].sat[1]=1'b1;
   84: force u.eq.path[1].sat[2]=1'b0;
   85: force u.eq.path[1].sat[2]=1'b1;
   86: force u.eq.path[1].sat[3]=1'b0;
   87: force u.eq.path[1].sat[3]=1'b1;
   88: force u.eq.path[1].sat[4]=1'b0;
   89: force u.eq.path[1].sat[4]=1'b1;
   90: force u.eq.path[1].sat[5]=1'b0;
   91: force u.eq.path[1].sat[5]=1'b1;
   92: force u.eq.path[1].sat[6]=1'b0;
   93: force u.eq.path[1].sat[6]=1'b1;
   94: force u.eq.path[1].sat[7]=1'b0;
   95: force u.eq.path[1].sat[7]=1'b1;
   96: force u.eq.path[1].sat[8]=1'b0;
   97: force u.eq.path[1].sat[8]=1'b1;
   98: force u.eq.path[1].sat[9]=1'b0;
   99: force u.eq.path[1].sat[9]=1'b1;
   100: force u.eq.path[1].sat[10]=1'b0;
   101: force u.eq.path[1].sat[10]=1'b1;
   102: force u.eq.path[1].sat[11]=1'b0;
   103: force u.eq.path[1].sat[11]=1'b1;
     endcase
     rst_n=1;
     repeat(2112)begin #2 clk=1;#2 clk=0;end
     if(test_id>=0 && test_id<56 && u.pins[bit_id]!==val) $fatal(1,"injection error");
     if(^signature===1'bx)$fatal(1,"unknown signature");
     if(test_id<0) begin
       clean=signature;
       if(clean!==32'h0b31a82b)$fatal(1,"MISR reference mismatch %08h",clean);
     end else if(signature===clean)$fatal(1,"undetected fault %0d",test_id);
     if(test_id>=0 && test_id<56)release u.pins;
     case(test_id)
   56: release u.eq.path[0].sat[0];
   57: release u.eq.path[0].sat[0];
   58: release u.eq.path[0].sat[1];
   59: release u.eq.path[0].sat[1];
   60: release u.eq.path[0].sat[2];
   61: release u.eq.path[0].sat[2];
   62: release u.eq.path[0].sat[3];
   63: release u.eq.path[0].sat[3];
   64: release u.eq.path[0].sat[4];
   65: release u.eq.path[0].sat[4];
   66: release u.eq.path[0].sat[5];
   67: release u.eq.path[0].sat[5];
   68: release u.eq.path[0].sat[6];
   69: release u.eq.path[0].sat[6];
   70: release u.eq.path[0].sat[7];
   71: release u.eq.path[0].sat[7];
   72: release u.eq.path[0].sat[8];
   73: release u.eq.path[0].sat[8];
   74: release u.eq.path[0].sat[9];
   75: release u.eq.path[0].sat[9];
   76: release u.eq.path[0].sat[10];
   77: release u.eq.path[0].sat[10];
   78: release u.eq.path[0].sat[11];
   79: release u.eq.path[0].sat[11];
   80: release u.eq.path[1].sat[0];
   81: release u.eq.path[1].sat[0];
   82: release u.eq.path[1].sat[1];
   83: release u.eq.path[1].sat[1];
   84: release u.eq.path[1].sat[2];
   85: release u.eq.path[1].sat[2];
   86: release u.eq.path[1].sat[3];
   87: release u.eq.path[1].sat[3];
   88: release u.eq.path[1].sat[4];
   89: release u.eq.path[1].sat[4];
   90: release u.eq.path[1].sat[5];
   91: release u.eq.path[1].sat[5];
   92: release u.eq.path[1].sat[6];
   93: release u.eq.path[1].sat[6];
   94: release u.eq.path[1].sat[7];
   95: release u.eq.path[1].sat[7];
   96: release u.eq.path[1].sat[8];
   97: release u.eq.path[1].sat[8];
   98: release u.eq.path[1].sat[9];
   99: release u.eq.path[1].sat[9];
   100: release u.eq.path[1].sat[10];
   101: release u.eq.path[1].sat[10];
   102: release u.eq.path[1].sat[11];
   103: release u.eq.path[1].sat[11];
     endcase
   end
   $display("PASS: 104 stuck-at cases, clean MISR %08h",clean); $finish;
 end
endmodule
