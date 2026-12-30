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

// Decode the address phase and hold the response owner through wait cycles.
module ahblite_targets #(parameter int N=2,AW=32,DW=32)(
  input logic clk,rst_n,hsel,input logic [1:0] htrans,input logic [AW-1:0] haddr,
  input logic [N-1:0][AW-1:0] base,mask,
  input logic [N-1:0] ready,resp,input logic [N-1:0][DW-1:0] data,
  output logic [N-1:0] select_target,output logic hready,hresp,
  output logic [DW-1:0] hrdata);
  timeunit 1ns; timeprecision 1ps;
  logic [N-1:0] owner,hit;
  logic miss,second;
  always_comb begin
    for(int i=0;i<N;i++) hit[i]=hsel && ((haddr & mask[i])==(base[i]&mask[i]));
    select_target=$onehot(hit)?hit:'0;
    hready=!miss || second; hresp=miss; hrdata=0;
    for(int i=0;i<N;i++) if(owner[i]) begin
      hready=ready[i]; hresp=resp[i]; hrdata=data[i];
    end
  end
  always_ff @(posedge clk or negedge rst_n)
    if(!rst_n) begin owner<=0; miss<=0; second<=0; end
    else if(hready) begin
      owner<=htrans[1]?select_target:'0;
      miss<=hsel && htrans[1] && !($onehot(hit)); second<=0;
    end else if(miss) second<=1;
endmodule

// Bundled-data simulation bridge. Reissue individual transfers in the destination domain.
module ahblite_async_target #(parameter int AW=32,DW=32)(
  input logic rst_n,sclk,dclk,sel,ready_in,wr,input logic [1:0] trans,
  input logic [AW-1:0] addr,input logic [DW-1:0] wdata,
  input logic [2:0] size,input logic [3:0] prot,
  output logic ready_out,resp,output logic [DW-1:0] rdata,
  output logic dsel,dwr,output logic [1:0] dtrans,
  output logic [AW-1:0] daddr,output logic [DW-1:0] dwdata,
  output logic [2:0] dsize,output logic [3:0] dprot,
  input logic dready,dresp,input logic [DW-1:0] drdata);
  timeunit 1ns; timeprecision 1ps;
  logic req,ack,q1,q2,a1,a2,issue,busy,error_phase,response;
  logic [DW-1:0] result;
  logic [1:0] state;
  assign resp=busy && !issue && a2==req && response;
  assign ready_out=!busy || (!issue && a2==req && (!response || error_phase));
  assign rdata=result;
  always_ff @(posedge sclk or negedge rst_n)
    if(!rst_n) begin
      req<=0; a1<=0; a2<=0; issue<=0; busy<=0; error_phase<=0;
    end else begin
      a1<=ack; a2<=a1; error_phase<=resp && !ready_out;
      if(issue) begin dwdata<=wdata; req<=!req; issue<=0; end
      if(ready_in && ready_out) begin
        busy<=sel && trans[1];
        if(sel && trans[1]) begin
          daddr<=addr; dwr<=wr; dsize<=size; dprot<=prot; issue<=1;
        end
      end
    end
  assign dsel=state==1;
  assign dtrans=dsel?2'b10:2'b00;
  always_ff @(posedge dclk or negedge rst_n)
    if(!rst_n) begin q1<=0; q2<=0; ack<=0; state<=0; response<=0; result<=0; end
    else begin
      q1<=req; q2<=q1;
      case(state)
        0: if(q2!=ack) state<=1;
        1: if(dready) state<=2;
        2: if(dready) begin result<=drdata; response<=dresp; ack<=q2; state<=0; end
        default: state<=0;
      endcase
    end
endmodule

// Burst-preserving alternative with destination BUSY cycles.
module ahblite_async_burst #(parameter int AW=32,DW=32)(
  input logic rst_n,sclk,dclk,sel,ready_in,wr,input logic [1:0] trans,
  input logic [AW-1:0] addr,input logic [DW-1:0] wdata,
  input logic [2:0] size,burst,input logic locked,input logic [3:0] prot,
  output logic ready_out,resp,output logic [DW-1:0] rdata,
  output logic dsel,dwr,output logic [1:0] dtrans,
  output logic [AW-1:0] daddr,output logic [DW-1:0] dwdata,
  output logic [2:0] dsize,dburst,output logic dlocked,output logic [3:0] dprot,
  input logic dready,dresp,input logic [DW-1:0] drdata);
  timeunit 1ns; timeprecision 1ps;
  logic release_req,release_q1,release_q2,release_seen,sequence_open;
  logic req,ack,q1,q2,a1,a2,issue,busy,error_phase,response;
  logic [DW-1:0] result;
  logic [1:0] state,transfer_kind;
  logic continuing;
  int unsigned left;
  logic held_lock;
  logic [AW-1:0] hold_addr;
  logic [2:0] hold_size,hold_burst;
  logic [3:0] hold_prot;
  logic hold_wr;
  logic [AW-1:0] payload_addr;
  logic [2:0] payload_size,payload_burst;
  logic [3:0] payload_prot;
  logic payload_wr,payload_lock;
  wire gap=state!=1 && continuing;
  assign daddr=gap?hold_addr:payload_addr;
  assign dsize=gap?hold_size:payload_size;
  assign dprot=gap?hold_prot:payload_prot;
  assign dwr=gap?hold_wr:payload_wr;
  assign dburst=gap?hold_burst:payload_burst;
  assign dlocked=state==1?payload_lock:held_lock;
  assign resp=busy && !issue && a2==req && response;
  assign ready_out=!busy || (!issue && a2==req && (!response || error_phase));
  assign rdata=result;
  always_ff @(posedge sclk or negedge rst_n)
    if(!rst_n) begin
      sequence_open<=0; release_req<=0; req<=0; a1<=0; a2<=0; issue<=0; busy<=0; error_phase<=0;
    end else begin
      a1<=ack; a2<=a1; error_phase<=resp && !ready_out;
      if(issue) begin dwdata<=wdata; req<=!req; issue<=0; end
      if(ready_in && ready_out) begin
        busy<=sel && trans[1];
        if(sequence_open && (!sel || trans==0)) begin
          release_req<=!release_req; sequence_open<=0;
        end
        if(sel && trans[1]) sequence_open<=1;
        if(sel && trans[1]) begin
          payload_addr<=addr; payload_wr<=wr; payload_size<=size;
          payload_prot<=prot; payload_burst<=burst; payload_lock<=locked;
          transfer_kind<=trans; issue<=1;
        end
      end
    end
  assign dsel=state==1 || gap;
  assign dtrans=state==1?transfer_kind:gap?2'b01:2'b00;
  always_ff @(posedge dclk or negedge rst_n)
    if(!rst_n) begin release_q1<=0; release_q2<=0; release_seen<=0; q1<=0; q2<=0; ack<=0; state<=0; response<=0; result<=0; continuing<=0; left<=0; held_lock<=0; end
    else begin
      q1<=req; q2<=q1;
      release_q1<=release_req; release_q2<=release_q1;
      if(release_seen!=release_q2) begin
        continuing<=0; held_lock<=0; release_seen<=release_q2;
      end
      case(state)
        0: if(q2!=ack) state<=1;
        1: if(dready) begin
          int unsigned remaining;
          logic [AW-1:0] next_addr,wrap_mask;
          state<=2;
          remaining=transfer_kind==2 ? (dburst<2?0:(1<<((dburst>>1)+1))-1) :
                    (left?left-1:0);
          left<=remaining; continuing<=remaining!=0 || dburst==1;
          held_lock<=payload_lock;
          next_addr=daddr+(AW'(1)<<dsize);
          wrap_mask=(AW'(1)<<(dsize+(dburst>>1)+1))-1;
          hold_addr<=dburst>=2 && !dburst[0] ? (daddr&~wrap_mask)|(next_addr&wrap_mask) : next_addr;
          hold_size<=dsize; hold_prot<=dprot; hold_wr<=dwr; hold_burst<=dburst;
        end
        2: if(dready) begin if(dresp) begin continuing<=0; left<=0; held_lock<=0; end
          result<=drdata; response<=dresp; ack<=q2; state<=0; end
        default: state<=0;
      endcase
    end
endmodule
