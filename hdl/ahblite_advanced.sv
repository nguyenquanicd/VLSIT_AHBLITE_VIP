// SPDX-License-Identifier: Apache-2.0

// Integration utility for a shared downstream AHB-Lite port.
module ahblite_rr_arbiter #(parameter int N=2)(
 input logic clk,rst_n,hready,
 input logic [N-1:0] request,locked,burst_active,
 output logic [N-1:0] grant,data_owner);
 timeunit 1ns; timeprecision 1ps;
 int unsigned cursor;
 logic [N-1:0] chosen;
 always_comb begin
   chosen=0;
   for(int k=0;k<N;k++)
     if(request[(cursor+k)%N] && !chosen) chosen[(cursor+k)%N]=1;
 end
 always_ff @(posedge clk or negedge rst_n)
   if(!rst_n) begin cursor<=0; grant<=0; data_owner<=0; end
   else if(hready) begin
     data_owner<=grant;
     if(!(grant & (locked|burst_active))) begin
       grant<=chosen;
       for(int k=0;k<N;k++) if(chosen[k]) cursor<=(k+1)%N;
     end
   end
endmodule
