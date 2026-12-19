// Dedicated estimator inputs permit directed tests without assuming analog codes.
`timescale 1ps/1ps
module guard_test;
 reg clk=0,rst_n=0,en=0;
 reg signed [18:0] y;
 reg signed [6:0] x,t,r;
 reg signed [19:0] a,b,an;
 reg signed [15:0] d;
 wire signed [13:0] ua,ub,gain,offset;
 wire signed [9:0] va,vb;
 wire signed [10:0] wa,wb;
 wire signed [14:0] skew;
 wire sc,sg,sl,sel,tc,tg,tl;
 overlap_lms s(clk,rst_n,en,y,y,x,t,r,x,t,r,ua,ub,va,vb,wa,wb,sc,sg,sl,sel);
 ti_tracker tr(clk,rst_n,en,a,b,an,d,gain,offset,skew,tc,tg,tl);
 integer j,mode,ns,nt;
 task tick;
   begin #250 clk=1;#1;
     if(rst_n && (sc!==0 || tc!==0 || sl!==0 || tl!==0 ||
       {ua,ub,va,vb,wa,wb,gain,offset,skew}!==0)) $fatal(1,"unexpected update mode=%d cycle=%d",mode,j);
     if(sg)ns=ns+1;
     if(tg)nt=nt+1;
     #249 clk=0;
   end
 endtask
 initial begin
   for(mode=0;mode<5;mode=mode+1)begin
     rst_n=0; en=0; y=0;x=1;t=1;r=1;a=0;b=0;an=0;d=0;
     repeat(3)tick();
     rst_n=1;en=1;ns=0;nt=0;
     for(j=0;j<58000;j=j+1)begin
       case(mode)
         0:begin a=32000;b=30000;an=a;d=0;y=32000;end // constant
         1:begin a=(j&1)?50000:-50000;b=a;an=-a;d=an>>>3;y=a;end // fs/4 in TI, large HF energy
         2:begin a=(j&1)?138000:-138000;b=a;an=0;d=-a>>>4;y=a;end // clip
         3:begin a=(j&1)?1024:-1024;b=a;an=0;d=-a>>>3;y=a;end // weak
         4:begin a=(j&1)?60000:-60000;b=a;an=0;d=0;y=a;t=63;end // no slope, residue at rail
       endcase
       tick();
     end
     if(ns!=8 || nt!=2)$fatal(1,"missing guard event %d %d mode=%d",ns,nt,mode);
     $display("PASS mode=%0d stage=%0d ti=%0d updates=0",mode,ns,nt);
     en=0;tick(); if(s.ph!==0 || s.count!==0 || tr.ph!==0 || tr.n!==0)$fatal(1,"partial block retained");
   end
   $finish;
 end
endmodule

