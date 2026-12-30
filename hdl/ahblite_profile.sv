// SPDX-License-Identifier: Apache-2.0

// Route the selected address controls and the previous owner's write data.
module ahblite_fabric #(parameter int N=2,AW=32,DW=32)(
  input logic clk,rst_n,
  input logic [N-1:0] request,locked,burst_active,write_en,
  input logic [N-1:0][AW-1:0] addr,
  input logic [N-1:0][DW-1:0] wdata,
  input logic [N-1:0][1:0] trans,
  input logic [N-1:0][2:0] size,burst,
  input logic [N-1:0][3:0] prot,
  output logic [N-1:0] grant,ready,error,
  output logic [N-1:0][DW-1:0] rdata,
  output logic [AW-1:0] haddr,output logic [DW-1:0] hwdata,
  output logic hsel,hwrite,hmastlock,
  output logic [1:0] htrans,output logic [2:0] hsize,hburst,
  output logic [3:0] hprot,
  input logic hready,hresp,input logic [DW-1:0] hrdata);
  timeunit 1ns; timeprecision 1ps;
  logic [N-1:0] data_owner,active_data;
  ahblite_rr_arbiter #(N) arb(.*);
  always_ff @(posedge clk or negedge rst_n)
    if(!rst_n) active_data<='0;
    else if(hready) active_data<=(hsel && htrans[1])?grant:'0;
  always_comb begin
    haddr=0; hwdata=0; hwrite=0; hsel=0; htrans=0;
    hsize=0; hburst=0; hprot=0; hmastlock=0;
    for(int i=0;i<N;i++) begin
      if(grant[i] && request[i]) begin
        haddr=addr[i]; hwrite=write_en[i]; hsel=1; htrans=trans[i];
        hsize=size[i]; hburst=burst[i]; hprot=prot[i]; hmastlock=locked[i];
      end
      if(data_owner[i]) hwdata=wdata[i];
      ready[i]=hready && (grant[i] || active_data[i]);
      error[i]=active_data[i] && hresp;
      rdata[i]=active_data[i]?hrdata:'0;
    end
  end
endmodule
