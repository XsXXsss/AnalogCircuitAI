function automatic signed [18:0] coarse(input [3:0] idx);
 case(idx)
  4'd0: coarse=-19'sd122830;
  4'd1: coarse=-19'sd106516;
  4'd2: coarse=-19'sd90065;
  4'd3: coarse=-19'sd73751;
  4'd4: coarse=-19'sd57296;
  4'd5: coarse=-19'sd40982;
  4'd6: coarse=-19'sd24531;
  4'd7: coarse=-19'sd8217;
  4'd8: coarse=19'sd8217;
  4'd9: coarse=19'sd24531;
  4'd10: coarse=19'sd40982;
  4'd11: coarse=19'sd57296;
  4'd12: coarse=19'sd73751;
  4'd13: coarse=19'sd90065;
  4'd14: coarse=19'sd106516;
  4'd15: coarse=19'sd122830;
  default: coarse=0;
 endcase endfunction
function automatic signed [15:0] middle(input [3:0] idx);
 case(idx)
  4'd0: middle=-16'sd15896;
  4'd1: middle=-16'sd13491;
  4'd2: middle=-16'sd11220;
  4'd3: middle=-16'sd9036;
  4'd4: middle=-16'sd6958;
  4'd5: middle=-16'sd4922;
  4'd6: middle=-16'sd2945;
  4'd7: middle=-16'sd983;
  4'd8: middle=16'sd983;
  4'd9: middle=16'sd2945;
  4'd10: middle=16'sd4922;
  4'd11: middle=16'sd6958;
  4'd12: middle=16'sd9036;
  4'd13: middle=16'sd11220;
  4'd14: middle=16'sd13491;
  4'd15: middle=16'sd15896;
  default: middle=0;
 endcase endfunction
function automatic signed [6:0] shape(input [3:0] idx);
 case(idx)
  4'd0: shape=-7'sd41;
  4'd1: shape=-7'sd25;
  4'd2: shape=-7'sd13;
  4'd3: shape=-7'sd5;
  4'd4: shape=7'sd0;
  4'd5: shape=7'sd2;
  4'd6: shape=7'sd2;
  4'd7: shape=7'sd1;
  4'd8: shape=-7'sd1;
  4'd9: shape=-7'sd2;
  4'd10: shape=-7'sd2;
  4'd11: shape=7'sd0;
  4'd12: shape=7'sd5;
  4'd13: shape=7'sd13;
  4'd14: shape=7'sd25;
  4'd15: shape=7'sd41;
  default: shape=0;
 endcase endfunction
