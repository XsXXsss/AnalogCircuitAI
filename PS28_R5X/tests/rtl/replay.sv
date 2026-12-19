`timescale 1ps/1ps
// R5X testbench only. Read Spectre PSF ASCII produced by the x_* long tests.
// No stored simulation vectors, coefficient forcing or external model required.
// +train=<tr.tran.tran> +test=<tr.tran.tran> +bin=7|59 +out=<wave.dat>
// +lms and/or +inject for the narrow-band x_check / x_low experiment only.
module replay;
  reg clk=0, rst_n=0, ti_en=1, overlap_en=0, freeze=0;
  reg bypass=0, eq_en=1, prbs=0, clr=0;
  reg [3:0] a1,a2,b1,b2;
  reg [5:0] a3,b3,late;
  wire valid,raw_valid;
  wire [11:0] even,odd;
  wire [27:0] raw;
  wire [15:0] flags;
  wire [31:0] signature;
  wire [1:0] commit;
  wire signed [13:0] gain,offset,ua,ub;
  wire signed [14:0] skew;
  wire signed [9:0] va,vb;
  wire signed [10:0] wa,wb;
  adc_core #(.LOGN(12),.EXT(3)) dut(.*);
  wire [112:0] weights={gain,offset,skew,ua,va,wa,ub,vb,wb};
  reg [112:0] frozen;
  reg [27:0] capture [0:98], stream [0:159];
  integer y [0:127];
  integer inject,bin,nv,nt,j,k,idx,nticks,fout,used,ti_updates,lms_updates;
  reg [4095:0] training,measurement,dest;
  // Input: time sweep, real-valued signals, 0.90 V domain, no swept parameters.
  // Read the first settled strobe at/after each CK crossing. Abort on ambiguous
  // or incomplete capture. The original test checks an additional +/-10 ps window.
  task load_psf(input [4095:0] file_name,input integer base,output integer n);
    integer fd,ok,started,ended,have_time,edges,bitno,i,va3,vb3;
    reg [2047:0] line;
    reg [255:0] name;
    reg [34:0] bits;
    reg prev_ck;
    real v;
    begin
      fd=$fopen(file_name,"r");
      if(!fd)$fatal(1,"cannot open %0s",file_name);
      started=0; ended=0; have_time=0; edges=0; prev_ck=0; bits='x;
      while($fgets(line,fd)) begin
        if(!started) begin
          if($sscanf(line,"%s",name)==1 && name=="VALUE") started=1;
        end else begin
          ok=$sscanf(line,"%s %f",name,v);
          if(ok>=1 && (name=="\"time\"" || name=="END")) begin
            if(have_time) begin
              if(bits[34]===1'bx)$fatal(1,"CK missing from PSF");
              if(!prev_ck && bits[34]) begin
                if(edges>=7) begin
                  if(edges>=106 || ^bits[33:0]===1'bx)
                    $fatal(1,"incomplete or indeterminate bus at edge %0d",edges);
                  if(bits[33:28]!=0)$fatal(1,"late pin high at edge %0d",edges);
                  capture[edges-7]=bits[27:0];
                end
                edges=edges+1;
              end
              prev_ck=bits[34];
            end
            bits='x; have_time=1;
            if(name=="END")begin ended=1;have_time=0;end
          end else if(ok==2)begin
            case(name)
              "\"ck\"": bitno=34;
              "\"b3e\"": bitno=33;
              "\"b2e\"": bitno=32;
              "\"b1e\"": bitno=31;
              "\"a3e\"": bitno=30;
              "\"a2e\"": bitno=29;
              "\"a1e\"": bitno=28;
              "\"a1q0\"": bitno=27;
              "\"a1q1\"": bitno=26;
              "\"a1q2\"": bitno=25;
              "\"a1q3\"": bitno=24;
              "\"a2q0\"": bitno=23;
              "\"a2q1\"": bitno=22;
              "\"a2q2\"": bitno=21;
              "\"a2q3\"": bitno=20;
              "\"a3q0\"": bitno=19;
              "\"a3q1\"": bitno=18;
              "\"a3q2\"": bitno=17;
              "\"a3q3\"": bitno=16;
              "\"a3q4\"": bitno=15;
              "\"a3q5\"": bitno=14;
              "\"b1q0\"": bitno=13;
              "\"b1q1\"": bitno=12;
              "\"b1q2\"": bitno=11;
              "\"b1q3\"": bitno=10;
              "\"b2q0\"": bitno=9;
              "\"b2q1\"": bitno=8;
              "\"b2q2\"": bitno=7;
              "\"b2q3\"": bitno=6;
              "\"b3q0\"": bitno=5;
              "\"b3q1\"": bitno=4;
              "\"b3q2\"": bitno=3;
              "\"b3q3\"": bitno=2;
              "\"b3q4\"": bitno=1;
              "\"b3q5\"": bitno=0;
              default: bitno=-1;
            endcase
            if(bitno==34)bits[34]=v>=0.45;
            else if(bitno>=0)bits[bitno]=(v>0.09 && v<0.81)?1'bx:(v>0.45);
          end
        end
      end
      $fclose(fd);
      n=edges-10;
      if(!ended || (n!=64 && n!=96) || (base==0 && n!=64))
        $fatal(1,"expected complete R5X long test, found %0d CK edges",edges);
      // Recover simultaneous conversion pairs. Then recreate the staggered
      // buses with periodic endpoints so the RTL can train across the wrap.
      for(i=0;i<n;i=i+1)begin
        va3=capture[i+2][19:14]; vb3=capture[i+3][5:0];
        if(inject)begin
          va3=va3+2*capture[i+1][23:20]-15;
          vb3=vb3-2*capture[i+2][9:6]+15;
          if(va3<0 || va3>63 || vb3<0 || vb3>63)$fatal(1,"injection overflow");
        end
        stream[base+i][27:24]=capture[i][27:24];
        stream[base+(i+1)%n][23:20]=capture[i+1][23:20];
        stream[base+(i+2)%n][19:14]=va3[5:0];
        stream[base+(i+1)%n][13:10]=capture[i+1][13:10];
        stream[base+(i+2)%n][9:6]=capture[i+2][9:6];
        stream[base+(i+3)%n][5:0]=vb3[5:0];
      end
    end
  endtask
  task spectrum;
    integer h,m,spur;
    real angle,re,im,pwr,sig,tot,sp,sndr,sfdr;
    begin
      sig=0;tot=0;sp=0;spur=0;
      for(h=1;h<=64;h=h+1)begin
        re=0;im=0;
        for(m=0;m<128;m=m+1)begin
          angle=6.283185307179586*h*m/128.0;
          re=re+y[m]*$cos(angle); im=im-y[m]*$sin(angle);
        end
        pwr=re*re+im*im;
        if(h==64)pwr=pwr/2.0;
        if(h==bin)sig=pwr;
        else begin tot=tot+pwr;if(pwr>sp)begin sp=pwr;spur=h;end end
      end
      if(sig<=0 || sp<=0)$fatal(1,"invalid spectrum");
      sndr=10.0*$log10(sig/tot); sfdr=10.0*$log10(sig/sp);
      $display("SNDR %.6f dB, SFDR %.6f dBc, ENOB %.4f, peak spur %.2f MHz",
                sndr,sfdr,(sndr-1.76)/6.02,spur*31.25);
    end
  endtask
  initial begin
    if(!$value$plusargs("train=%s",training) || !$value$plusargs("test=%s",measurement) ||
       !$value$plusargs("bin=%d",bin) || !$value$plusargs("out=%s",dest))
      $fatal(1,"provide +train= +test= +bin= +out=");
    if(bin!=7 && bin!=59)$fatal(1,"use bin 7 or 59");
    overlap_en=$test$plusargs("lms"); inject=$test$plusargs("inject");
    if((overlap_en||inject) && bin!=7)$fatal(1,"use x_check and x_low for LMS experiment");
    if(dest==training || dest==measurement)$fatal(1,"use a separate output file");
    load_psf(training,0,nt); load_psf(measurement,64,nv);
    nticks=nt*((overlap_en||inject)?4897:4096);
    ti_updates=0;lms_updates=0;used=0;
    {late,a1,a2,a3,b1,b2,b3}=0;
    repeat(3)begin #250 clk=1;#250 clk=0;end
    rst_n=1;
    for(j=0;j<nticks+nv+64;j=j+1)begin
      freeze=(j>=nticks);
      if(j==nticks)frozen=weights;
      idx=freeze ? (64+(j-nticks)%nv) : j%nt;
      {a1,a2,a3,b1,b2,b3}=stream[idx];
      #249;
      if(raw_valid!==(j>=3))$fatal(1,"raw_valid %0d",j);
      #1 clk=1;#1;
      if(valid!==(j>=42))$fatal(1,"valid %0d",j);
      if(valid && ^{even,odd}===1'bx)$fatal(1,"X on output");
      if(freeze && (commit!==0 || weights!==frozen))$fatal(1,"freeze failed");
      if(commit[0])ti_updates=ti_updates+1;
      if(commit[1])lms_updates=lms_updates+1;
      // Pair 0 is centered at tick 29. Reject FIR boundary pairs.
      k=j-nticks-29;
      if((nv==64 && k>=13 && k<77) || (nv==96 && k>=16 && k<80))begin
        idx=(nv==64)?(k%64):(k-16);
        y[idx*2]=even; y[idx*2+1]=odd; used=used+1;
      end
      #249 clk=0;
    end
    if(used!=64 || ti_updates==0)$fatal(1,"invalid replay");
    $display("gain %0d offset %0d skew %0d, TI %0d, LMS %0d, flags %04h",
             gain,offset,skew,ti_updates,lms_updates,flags);
    spectrum();
    fout=$fopen(dest,"w"); if(!fout)$fatal(1,"cannot create %0s",dest);
    // The repeated endpoint at 32 ns closes the ViVA DFT interval.
    for(j=0;j<=128;j=j+1)$fdisplay(fout,"%.12g %0d",j*2.5e-10,y[j%128]);
    $fclose(fout);clr=1;
    #250 clk=1;#1;
    if(flags!==0 || signature!==32'hffffffff)$fatal(1,"clear failed");
    $finish;
  end
endmodule

