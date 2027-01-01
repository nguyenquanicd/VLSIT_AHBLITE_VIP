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

// Share a downstream bus among AHB-Lite managers with no sideband requests.
module ahblite_shared_bus #(
  parameter int N = 2,
  parameter int AW = 32,
  parameter int DW = 32
)(
  input  logic clk, rst_n,
  input  logic [N-1:0] s_hwrite, s_hmastlock,
  input  logic [N-1:0][AW-1:0] s_haddr,
  input  logic [N-1:0][DW-1:0] s_hwdata,
  input  logic [N-1:0][1:0] s_htrans,
  input  logic [N-1:0][2:0] s_hsize, s_hburst,
  input  logic [N-1:0][3:0] s_hprot,
  output logic [N-1:0] s_hready, s_hresp,
  output logic [N-1:0][DW-1:0] s_hrdata,
  output logic [N-1:0] grant,
  output logic [AW-1:0] haddr,
  output logic [DW-1:0] hwdata,
  output logic hsel, hwrite, hmastlock,
  output logic [1:0] htrans,
  output logic [2:0] hsize, hburst,
  output logic [3:0] hprot,
  input  logic hready, hresp,
  input  logic [DW-1:0] hrdata
);
  timeunit 1ns; timeprecision 1ps;
  localparam logic [1:0] IDLE = 2'b00, NONSEQ = 2'b10;
  logic [N-1:0] request, hold_grant, bus_ready;

  for (genvar port = 0; port < N; port++) begin : gen_manager
    // A granted manager owns every phase through its next unlocked IDLE.
    assign hold_grant[port] = grant[port] && (s_htrans[port] !== IDLE);
    assign request[port] = (s_htrans[port] === NONSEQ) ||
                           hold_grant[port] ||
                           (grant[port] && s_hmastlock[port]);
    assign s_hready[port] = grant[port] ? bus_ready[port] :
                                         (s_htrans[port] === IDLE);
  end

  ahblite_fabric #(.N(N), .AW(AW), .DW(DW)) fabric (
    .clk, .rst_n, .request, .locked(s_hmastlock),
    .burst_active(hold_grant), .write_en(s_hwrite), .addr(s_haddr),
    .wdata(s_hwdata), .trans(s_htrans), .size(s_hsize), .burst(s_hburst),
    .prot(s_hprot), .grant, .ready(bus_ready), .error(s_hresp),
    .rdata(s_hrdata), .haddr, .hwdata, .hsel, .hwrite, .hmastlock,
    .htrans, .hsize, .hburst, .hprot, .hready, .hresp, .hrdata
  );
endmodule

// Decode the address phase and hold the response owner through wait cycles.
module ahblite_targets #(parameter int N=2,AW=32,DW=32,
    parameter bit ENFORCE_BURST_TARGET=0)(
  input logic clk,rst_n,hsel,input logic [1:0] htrans,input logic [AW-1:0] haddr,
  input logic [N-1:0][AW-1:0] base,mask,
  input logic [N-1:0] ready,resp,input logic [N-1:0][DW-1:0] data,
  output logic [N-1:0] select_target,output logic hready,hresp,
  output logic [DW-1:0] hrdata);
  timeunit 1ns; timeprecision 1ps;
  logic [N-1:0] owner,hit,burst_owner;
  logic miss,second;
  always_comb begin
    bit invalid_decode;
    invalid_decode=0;
    for(int i=0;i<N;i++) begin
      invalid_decode|=$isunknown({haddr & mask[i],base[i]&mask[i],mask[i]});
      hit[i]=hsel===1 && ((haddr & mask[i])===(base[i]&mask[i]));
    end
    select_target=!invalid_decode && $onehot(hit)?hit:'0;
    if(ENFORCE_BURST_TARGET && hsel===1) begin
      if(htrans===2'b01) select_target=burst_owner;
      else if((htrans===2'b11 && select_target!=burst_owner) || $isunknown(htrans))
        select_target='0;
    end
    hready=!miss || second; hresp=miss; hrdata=0;
    for(int i=0;i<N;i++) if(owner[i]) begin
      hready=ready[i]; hresp=resp[i]; hrdata=data[i];
    end
  end
  always_ff @(posedge clk or negedge rst_n)
    if(!rst_n) begin owner<=0; burst_owner<=0; miss<=0; second<=0; end
    else if(hready) begin
      owner<=(hsel===1 && htrans[1]===1)?select_target:'0;
      miss<=hsel===1 && htrans[1]===1 && !select_target;
      second<=0;
      if(ENFORCE_BURST_TARGET) begin
        if(hsel!==1 || htrans===2'b00 ||
           (htrans[1]===1 && !select_target)) burst_owner<='0;
        else if(htrans===2'b10) burst_owner<=select_target;
      end
    end else if(miss) second<=1;
endmodule

// Isolate one manager-target path so another layer can advance independently.
module ahblite_layer_link #(parameter int AW=32,DW=32)(
  input logic clk,rst_n,selected,manager_ready,write_en,locked,
  input logic [1:0] trans,
  input logic [2:0] size,burst,
  input logic [3:0] prot,
  input logic [AW-1:0] addr,
  output logic ready,error,
  output logic [DW-1:0] rdata,
  output logic dwrite,dlock,
  output logic [1:0] dtrans,
  output logic [2:0] dsize,dburst,
  output logic [3:0] dprot,
  output logic [AW-1:0] daddr,
  input logic dready,derror,
  input logic [DW-1:0] drdata
);
  timeunit 1ns; timeprecision 1ps;
  typedef enum logic [2:0] {IDLE, ADDRESS, DATA, COMPLETE, ERROR_FIRST, ERROR_LAST} state_t;
  state_t state;
  logic [1:0] held_trans;
  logic lock_held, continuing;
  logic [AW-1:0] held_addr, next_addr;
  logic [4:0] beats_left;

  assign ready=state inside {IDLE,COMPLETE,ERROR_LAST};
  assign error=state inside {ERROR_FIRST,ERROR_LAST};
  assign dtrans=state==ADDRESS?held_trans:(continuing?2'b01:2'b00);
  assign daddr=state==ADDRESS?held_addr:next_addr;
  assign dlock=lock_held;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state<=IDLE;
      lock_held<=0;
      continuing<=0;
      beats_left<=0;
      rdata<='0;
      held_trans<='0;
      held_addr<='0;
      next_addr<='0;
      dwrite<=0;
      dsize<='0;
      dburst<='0;
      dprot<='0;
    end else begin
      case (state)
        ADDRESS: if (dready===1'b1) begin
          logic [4:0] remaining;
          logic [AW-1:0] incremented, wrap_mask;
          if (held_trans==2'b10)
            remaining=dburst<2?5'd0:((5'd1 << ((dburst>>1)+1))-1'b1);
          else remaining=beats_left!=0?beats_left-1'b1:5'd0;
          beats_left<=remaining;
          continuing<=remaining!=0 || dburst==3'b001;
          incremented=held_addr+(AW'(1)<<dsize);
          wrap_mask=(AW'(1)<<(int'(dsize)+(dburst>>1)+1))-1'b1;
          next_addr<=dburst>=2 && !dburst[0] ?
                     (held_addr & ~wrap_mask) | (incremented & wrap_mask) : incremented;
          state<=DATA;
        end
        DATA: if (dready===1'b1) begin
          rdata<=drdata;
          state<=derror?ERROR_FIRST:COMPLETE;
          if (derror) begin
            continuing<=0;
            beats_left<=0;
          end
        end
        ERROR_FIRST: state<=ERROR_LAST;
        default: if (manager_ready===1'b1) begin
          state<=IDLE;
          if (selected && trans[1]===1'b1) begin
            state<=ADDRESS;
            held_addr<=addr;
            held_trans<=trans;
            dwrite<=write_en;
            dsize<=size;
            dburst<=burst;
            dprot<=prot;
            lock_held<=locked;
          end else if (!selected || trans===2'b00) begin
            continuing<=0;
            beats_left<=0;
            lock_held<=lock_held && locked && trans===2'b00;
          end
        end
      endcase
    end
  end
endmodule

module ahblite_matrix #(parameter int MANAGERS=2,TARGETS=2,AW=32,DW=32)(
  input logic clk,rst_n,
  input logic [TARGETS-1:0][AW-1:0] base,mask,
  input logic [MANAGERS-1:0] s_hwrite,s_hmastlock,
  input logic [MANAGERS-1:0][AW-1:0] s_haddr,
  input logic [MANAGERS-1:0][DW-1:0] s_hwdata,
  input logic [MANAGERS-1:0][1:0] s_htrans,
  input logic [MANAGERS-1:0][2:0] s_hsize,s_hburst,
  input logic [MANAGERS-1:0][3:0] s_hprot,
  output logic [MANAGERS-1:0] s_hready,s_hresp,
  output logic [MANAGERS-1:0][DW-1:0] s_hrdata,
  output logic [TARGETS-1:0][MANAGERS-1:0] grant,
  output logic [TARGETS-1:0] m_hsel,m_hwrite,m_hmastlock,m_hready,
  output logic [TARGETS-1:0][AW-1:0] m_haddr,
  output logic [TARGETS-1:0][DW-1:0] m_hwdata,
  output logic [TARGETS-1:0][1:0] m_htrans,
  output logic [TARGETS-1:0][2:0] m_hsize,m_hburst,
  output logic [TARGETS-1:0][3:0] m_hprot,
  input logic [TARGETS-1:0] m_hreadyout,m_hresp,
  input logic [TARGETS-1:0][DW-1:0] m_hrdata
);
  timeunit 1ns; timeprecision 1ps;
  wire [TARGETS-1:0] select_target[MANAGERS],ready[MANAGERS],error[MANAGERS];
  wire [TARGETS-1:0][DW-1:0] rdata[MANAGERS];

  for (genvar s=0;s<MANAGERS;s++) begin : gen_manager
    ahblite_targets #(.N(TARGETS),.AW(AW),.DW(DW),.ENFORCE_BURST_TARGET(1)) decode (
      .clk,.rst_n,.hsel(1'b1),.htrans(s_htrans[s]),.haddr(s_haddr[s]),.base,.mask,
      .ready(ready[s]),.resp(error[s]),.data(rdata[s]),.select_target(select_target[s]),
      .hready(s_hready[s]),.hresp(s_hresp[s]),.hrdata(s_hrdata[s])
    );
  end

  for (genvar d=0;d<TARGETS;d++) begin : gen_target
    wire [MANAGERS-1:0] write_en,locked,link_ready,link_error;
    wire [MANAGERS-1:0][1:0] trans;
    wire [MANAGERS-1:0][2:0] size,burst;
    wire [MANAGERS-1:0][3:0] prot;
    wire [MANAGERS-1:0][AW-1:0] addr;
    wire [MANAGERS-1:0][DW-1:0] data;
    logic active_data;
    assign m_hready[d]=!active_data || m_hreadyout[d];
    always_ff @(posedge clk or negedge rst_n) begin
      if (!rst_n) active_data<=0;
      else if (m_hready[d]===1'b1) active_data<=m_hsel[d] && m_htrans[d][1];
    end

    for (genvar s=0;s<MANAGERS;s++) begin : gen_link
      ahblite_layer_link #(.AW(AW),.DW(DW)) link (
        .clk,.rst_n,.selected(select_target[s][d]),.manager_ready(s_hready[s]),
        .write_en(s_hwrite[s]),.locked(s_hmastlock[s]),.trans(s_htrans[s]),
        .size(s_hsize[s]),.burst(s_hburst[s]),.prot(s_hprot[s]),.addr(s_haddr[s]),
        .ready(ready[s][d]),.error(error[s][d]),.rdata(rdata[s][d]),
        .dwrite(write_en[s]),.dlock(locked[s]),.dtrans(trans[s]),
        .dsize(size[s]),.dburst(burst[s]),.dprot(prot[s]),.daddr(addr[s]),
        .dready(link_ready[s]),.derror(link_error[s]),.drdata(data[s])
      );
    end

    ahblite_shared_bus #(.N(MANAGERS),.AW(AW),.DW(DW)) bus (
      .clk,.rst_n,.s_hwrite(write_en),.s_hmastlock(locked),.s_haddr(addr),
      .s_hwdata,.s_htrans(trans),.s_hsize(size),.s_hburst(burst),.s_hprot(prot),
      .s_hready(link_ready),.s_hresp(link_error),.s_hrdata(data),.grant(grant[d]),
      .haddr(m_haddr[d]),.hwdata(m_hwdata[d]),.hsel(m_hsel[d]),
      .hwrite(m_hwrite[d]),.hmastlock(m_hmastlock[d]),.htrans(m_htrans[d]),
      .hsize(m_hsize[d]),.hburst(m_hburst[d]),.hprot(m_hprot[d]),
      .hready(m_hready[d]),.hresp(m_hresp[d]),.hrdata(m_hrdata[d])
    );
  end
endmodule

// Stage an address map without changing the routing of a live AHB-Lite transfer.
module ahblite_map_update #(
    parameter int unsigned MANAGERS=1,TARGETS=1,AW=32,
    parameter logic [TARGETS-1:0][AW-1:0] RESET_BASE='0,RESET_MASK='0,
    parameter int unsigned MAX_WAIT=0
) (
    input  logic clk,rst_n,
    input  logic update_valid,
    input  logic [TARGETS-1:0][AW-1:0] proposed_base,proposed_mask,
    output wire update_ready,
    output logic pending,applied,rejected,
    output logic timed_out,
    output longint unsigned map_version,
    output logic [TARGETS-1:0][AW-1:0] base,mask,
    input  logic [MANAGERS-1:0][1:0] s_htrans,
    input  logic [MANAGERS-1:0] s_hmastlock,s_hready,s_hresp,
    input  logic [TARGETS-1:0][1:0] m_htrans,
    input  logic [TARGETS-1:0] m_hmastlock,m_hready,
    input  logic [TARGETS-1:0][MANAGERS-1:0] grant
);
  timeunit 1ns; timeprecision 1ps;
  logic [TARGETS-1:0][AW-1:0] staged_base,staged_mask;
  bit previously_quiet;
  int unsigned wait_cycles;

  function automatic bit valid_map(input logic [TARGETS-1:0][AW-1:0] next_base,next_mask);
    if($isunknown({next_base,next_mask})) return 0;
    for(int i=0;i<TARGETS;i++)
      for(int j=i+1;j<TARGETS;j++)
        if(((next_base[i]^next_base[j]) & next_mask[i] & next_mask[j])=='0) return 0;
    return 1;
  endfunction

  initial begin
    if(!MANAGERS || !TARGETS || !AW || !valid_map(RESET_BASE,RESET_MASK))
      $fatal(1,"Invalid reset map for AHB-Lite");
  end

  wire quiet=s_htrans==='0 && s_hmastlock==='0 && s_hready==='1 && s_hresp==='0 &&
             m_htrans==='0 && m_hmastlock==='0 && m_hready==='1 && grant==='0;
  assign update_ready=rst_n===1'b1 && !pending;

  always_ff @(posedge clk or negedge rst_n) begin
    applied<=0;
    rejected<=0;
    timed_out<=0;
    if(rst_n!==1'b1) begin
      base<=RESET_BASE;
      mask<=RESET_MASK;
      staged_base<='0;
      staged_mask<='0;
      pending<=0;
      previously_quiet<=0;
      wait_cycles<=0;
      map_version<=0;
    end else begin
      previously_quiet<=quiet;
      if(pending) begin
        if(quiet && previously_quiet) begin
          base<=staged_base;
          mask<=staged_mask;
          pending<=0;
          applied<=1;
          map_version<=map_version+1;
        end else if(MAX_WAIT) begin
          if(wait_cycles==MAX_WAIT-1) begin
            pending<=0;
            rejected<=1;
            timed_out<=1;
          end else wait_cycles<=wait_cycles+1;
        end
      end else if(update_valid===1'b1 && update_ready) begin
        if(valid_map(proposed_base,proposed_mask)) begin
          staged_base<=proposed_base;
          staged_mask<=proposed_mask;
          pending<=1;
          wait_cycles<=0;
        end else rejected<=1;
      end
    end
  end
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

// Wide, single-manager simulation port. Data words use physical bus lanes.
package ahblite_wide_types_pkg;
  timeunit 1ns; timeprecision 1ps;
  class geometry #(int AW=32,DW=32);
    typedef struct {
      logic [AW-1:0] address;
      bit write_en,locked;
      bit [3:0] protection;
      int unsigned size,burst,gaps[$];
      logic [DW-1:0] words[$];
      logic responses[$];
      int unsigned completed,status;
      bit clean_error;
    } burst_t;
  endclass
endpackage

interface ahblite_wide_if #(parameter int AW=32,DW=32)(input logic clk,rst_n);
  timeunit 1ns; timeprecision 1ps;
  localparam int B=DW/8;
  bit word_invariant_be=0;
  function automatic int unsigned byte_lane(input int unsigned offset);
    return ahblite_chk_pkg::physical_byte_lane(offset,B,word_invariant_be);
  endfunction
  logic hsel,hwrite,hmastlock;
  logic [AW-1:0] haddr;
  logic [DW-1:0] hwdata;
  logic [1:0] htrans;
  logic [2:0] hburst,hsize;
  logic [3:0] hprot;
  wire hready,hresp;
  wire [DW-1:0] hrdata;
  initial if(AW<1 || AW>64 || DW<8 || DW>1024 || (DW&(DW-1)))
    $fatal(1,"AHB wide source geometry");
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n,hsel,hready,hresp,htrans,hwrite,haddr,hsize,hburst,
          hprot,hmastlock,hwdata,hrdata;
  endclocking
  function automatic void idle();
    hsel=0; htrans=0; hwrite=0; hmastlock=0; hwdata=0;
    haddr=0; hsize=0; hburst=0; hprot=0;
  endfunction
  function automatic bit legal(input logic [AW-1:0] addr,
      input int unsigned size,burst,n);
    int unsigned bytes,span;
    bit [64:0] first,limit;
    if($isunknown(addr) || size>7 || burst>7 || !n || n>1024) return 0;
    bytes=1<<size; span=bytes*n;
    if(bytes>B || addr%bytes || span>1024 || (!burst && n!=1) ||
       (burst>=2 && n!=(4<<((burst-2)/2)))) return 0;
    first=addr;
    if(burst>=2 && !burst[0]) first-=first%span;
    limit=first+span;
    return limit<=(65'd1<<AW) && first%1024+span<=1024;
  endfunction
  function automatic logic [AW-1:0] beat_address(input logic [AW-1:0] addr,
      input int unsigned size,burst,n,index);
    int unsigned span;
    bit [64:0] cursor;
    span=n<<size; cursor=addr;
    cursor+=index<<size;
    if(burst>=2 && !burst[0] && cursor%span<(addr%span)) cursor-=span;
    return cursor[AW-1:0];
  endfunction

  longint unsigned cycles_seen=0;
  always @(posedge clk) cycles_seen<=cycles_seen+1;

  task automatic issue(input logic [AW-1:0] start_addr,input bit wr,locked,
      input int unsigned size,burst,input bit [3:0] protection,
      input int unsigned gaps[$],budget,inout logic [DW-1:0] words[$],
      output logic responses[$],output int unsigned completed,status);
    bit ignored;
    issue_core(start_addr,wr,locked,size,burst,protection,gaps,budget,
               words,responses,completed,status,ignored);
  endtask

  task automatic issue_core(input logic [AW-1:0] start_addr,input bit wr,locked,
      input int unsigned size,burst,input bit [3:0] protection,
      input int unsigned gaps[$],budget,inout logic [DW-1:0] words[$],
      output logic responses[$],output int unsigned completed,status,output bit clean_error);
    int n;
    bit done;
    clean_error=0;
    n=words.size(); status=1; completed=0; responses.delete();
    if(!legal(start_addr,size,burst,n) || !budget ||
       (gaps.size() && (gaps.size()!=n || gaps[0]))) return;
    status=0;
    fork begin
      fork
        begin
          int next_index,pending;
          int unsigned busy_left;
          bit cancel,malformed;
          next_index=0; pending=-1; busy_left=0;
          @(negedge clk);
          hsize=size; hburst=burst; hwrite=wr; hprot=protection;
          while(next_index<n || pending>=0) begin
            hsel=next_index<n; hmastlock=locked && hsel;
            htrans=!hsel?0:busy_left?1:next_index?3:2;
            if(hsel) haddr=beat_address(start_addr,size,burst,n,next_index);
            if(wr && pending>=0) hwdata=words[pending];
            cancel=0; malformed=0;
            forever begin
              @(posedge clk);
              if(hready===1) break;
              if(cancel || $isunknown(hready) || (pending>=0 && $isunknown(hresp))) malformed=1;
              if(pending>=0 && hresp===1) begin
                cancel=1;
                @(negedge clk); htrans=0; hsel=0; hmastlock=0;
              end
            end
            if(pending>=0) begin
              responses.push_back(hresp);
              if(cancel || hresp!==0 || malformed) begin
                clean_error=cancel && !malformed && hresp===1;
                status=2; break;
              end
              if(!wr) words[pending]=hrdata;
              completed++;
            end
            pending=-1;
            if(next_index<n) begin
              if(busy_left) busy_left--;
              else begin
                pending=next_index++;
                if(gaps.size() && next_index<n) busy_left=gaps[next_index];
              end
            end
            @(negedge clk);
          end
          if(status) @(negedge clk);
          idle(); done=1;
        end
        wait(rst_n!==1);
        repeat(budget) @(posedge clk);
      join_any
      disable fork;
    end join
    if(!done) begin status=rst_n===1?3:4; idle(); end
  endtask
  // Mask and payload refer to physical lanes of one bus word.
  // Emit only enabled runs, retaining the original deadline across runs.
  task automatic issue_masked_write(input logic [AW-1:0] address,
      input logic [DW-1:0] payload,input logic [B-1:0] mask,
      input bit locked,input bit [3:0] protection,input int unsigned budget,
      output logic responses[$],output int unsigned completed,status);
    logic [7:0] bytes[$];
    logic codes[$];
    longint unsigned started;
    bit [64:0] base_addr;
    int unsigned first,lane,done;
    completed=0; status=1; responses.delete();
    if(!budget || !mask || $isunknown({address,mask})) return;
    base_addr=address-address%B;
    for(int i=0;i<B;i++) if(mask[byte_lane(i)] &&
       (base_addr+i<address || base_addr+i>=(65'd1<<AW))) return;
    started=cycles_seen;
    lane=0;
    while(lane<B) begin
      if(!mask[byte_lane(lane)]) begin lane++; continue; end
      first=lane; bytes.delete();
      while(lane<B && mask[byte_lane(lane)]) begin
        bytes.push_back(payload[8*byte_lane(lane)+:8]); lane++;
      end
      if(cycles_seen-started>=budget) begin status=3; return; end
      issue_bytes(base_addr+first,1,locked,protection,budget-(cycles_seen-started),
                  bytes,codes,done,status);
      completed+=done;
      foreach(codes[i]) responses.push_back(codes[i]);
      if(status) return;
    end
  endtask

  // Use SINGLE for isolated narrow transfers and INCR for full bus words.
  // No address phase touches a byte outside the caller's interval.
  task automatic issue_bytes(input logic [AW-1:0] start_addr,input bit wr,locked,
      input bit [3:0] protection,input int unsigned budget,inout logic [7:0] bytes[$],
      output logic responses[$],output int unsigned completed,status,
      input int unsigned max_beat_bytes=0,max_beats=0,
      input bit prefer_fixed=0,input int unsigned busy_cycles=0,
      input bit byte_enable[$]={});
    int unsigned ignored[$];
    issue_bytes_detailed(start_addr,wr,locked,protection,budget,bytes,responses,
                         completed,status,ignored,0,max_beat_bytes,max_beats,
                         prefer_fixed,busy_cycles,byte_enable);
  endtask

  task automatic issue_bytes_detailed(input logic [AW-1:0] start_addr,input bit wr,locked,
      input bit [3:0] protection,input int unsigned budget,inout logic [7:0] bytes[$],
      output logic responses[$],output int unsigned completed,status,
      output int unsigned byte_codes[$],input bit continue_on_error,
      input int unsigned max_beat_bytes=0,max_beats=0,
      input bit prefer_fixed=0,input int unsigned busy_cycles=0,
      input bit byte_enable[$]={});
    bit [64:0] cursor,limit,run_end;
    int unsigned offset;
    bit clean_error,had_error;
    longint unsigned started;
    logic [DW-1:0] chunk[$],word_value;
    logic codes[$];
    int unsigned gaps[$],width,sz,n,lane,done,cap,kind;
    byte_codes.delete(); had_error=0;
    status=1; completed=0; responses.delete();
    if($isunknown(start_addr) || !budget || !bytes.size()) return;
    if(byte_enable.size() && (!wr || byte_enable.size()!=bytes.size())) return;
    cap=max_beat_bytes?max_beat_bytes:B;
    if(cap>B || (cap & (cap-1))) return;
    cursor=start_addr; limit=cursor+bytes.size();
    if(limit>(65'd1<<AW)) return;
    foreach(bytes[i]) byte_codes.push_back(byte_enable.size() && !byte_enable[i]?6:5);
    started=cycles_seen;
    status=0; run_end=cursor;
    while(cursor<limit) begin
      offset=cursor-start_addr;
      if(run_end==cursor) begin
        if(!byte_enable.size()) run_end=limit;
        else begin
          if(!byte_enable[offset]) begin cursor++; run_end=cursor; continue; end
          while(run_end<limit && byte_enable[run_end-start_addr]) run_end++;
        end
      end
      width=1; sz=0;
      while(width<cap && cursor%(2*width)==0 && cursor+2*width<=run_end) begin
        width*=2; sz++;
      end
      n=1;
      if(width==cap) begin
        n=(1024-cursor%1024)/width;
        if(n>(run_end-cursor)/width) n=(run_end-cursor)/width;
        if(max_beats && n>max_beats) n=max_beats;
      end
      kind=n==1?0:1;
      if(prefer_fixed) begin
        if(n>=16) begin n=16; kind=7; end
        else if(n>=8) begin n=8; kind=5; end
        else if(n>=4) begin n=4; kind=3; end
      end
      gaps.delete();
      chunk.delete();
      for(int i=0;i<n;i++) begin
        lane=(cursor+i*width)%B;
        if(busy_cycles) gaps.push_back(i?busy_cycles:0);
        word_value=0;
        if(wr) for(int j=0;j<width;j++)
          word_value[byte_lane(lane+j)*8+:8]=bytes[offset+i*width+j];
        chunk.push_back(word_value);
      end
      if(cycles_seen-started>=budget) begin status=3; return; end
      issue_core(cursor[AW-1:0],wr,locked,sz,kind,protection,gaps,
            budget-(cycles_seen-started),chunk,codes,done,status,clean_error);
      foreach(codes[i]) responses.push_back(codes[i]);
      if(!wr) for(int i=0;i<done;i++) begin
        lane=(cursor+i*width)%B;
        for(int j=0;j<width;j++)
          bytes[offset+i*width+j]=chunk[i][byte_lane(lane+j)*8+:8];
      end
      for(int j=0;j<done*width;j++) byte_codes[offset+j]=0;
      completed+=done*width; cursor+=done*width;
      if(status) begin
        if(status==2 && done<n) begin
          for(int j=0;j<width;j++) byte_codes[offset+done*width+j]=clean_error?2:7;
          if(continue_on_error && clean_error) begin
            had_error=1;
            cursor+=width;
            continue;
          end
        end
        return;
      end
    end
    if(had_error) status=2;
  endtask

  typedef ahblite_wide_types_pkg::geometry #(AW,DW)::burst_t burst_t;
  task automatic issue_train(inout burst_t train[$],input int unsigned budget,
      input bit continue_on_error,output int unsigned completed,status);
    longint unsigned started,elapsed;
    bit had_error;
    completed=0; status=1; had_error=0;
    foreach(train[i]) begin
      train[i].responses.delete();
      train[i].completed=0; train[i].status=5; train[i].clean_error=0;
    end
    if($isunknown(budget) || !budget || !train.size()) return;
    foreach(train[i]) begin
      if($isunknown({train[i].size,train[i].burst}) ||
         !legal(train[i].address,train[i].size,train[i].burst,train[i].words.size()) ||
         (train[i].gaps.size() && (train[i].gaps.size()!=train[i].words.size() ||
                                  train[i].gaps[0]!==0))) return;
      for(int j=0;j<train[i].gaps.size();j++) if($isunknown(train[i].gaps[j])) return;
    end
    started=cycles_seen;
    foreach(train[i]) begin
      burst_t part;
      if(rst_n!==1) begin status=4; idle(); return; end
      elapsed=cycles_seen-started;
      if(elapsed>=budget) begin status=3; return; end
      part=train[i];
      issue_core(part.address,part.write_en,part.locked,part.size,part.burst,
                 part.protection,part.gaps,budget-elapsed,part.words,
                 part.responses,part.completed,part.status,part.clean_error);
      train[i]=part;
      completed+=part.completed;
      if(part.status) begin
        if(part.status!=2 || !part.clean_error || !continue_on_error) begin
          status=part.status; return;
        end
        had_error=1;
      end
    end
    status=had_error?2:0;
  endtask

  // Opt-in checks use the actual instance widths.
  bit strict_pins=0;
  // Data phase belongs to the previous accepted address, including during waits.
  bit pin_active,pin_write;
  always @(posedge clk or negedge rst_n)
    if(!rst_n) begin pin_active<=0; pin_write<=0; end
    else if(hready) begin pin_active<=hsel && htrans[1]; pin_write<=hwrite; end
  a_wide_control: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1'b1) |-> (!$isunknown({hsel,hready}) && (!hsel || !$isunknown(htrans))));
  c_wide_control: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1'b1));
  a_wide_request: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (hsel && htrans[1]) |-> (!$isunknown({haddr,htrans,hsize,hwrite,hburst,hprot,hmastlock}) && hsize<=$clog2(B) && (haddr & ((AW'(1)<<hsize)-1'b1))==0));
  c_wide_request: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (hsel && htrans[1]));
  a_wide_response: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (pin_active) |-> (!$isunknown({hresp})));
  c_wide_response: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (pin_active));
  a_wide_error_tail: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (pin_active && hresp && !hready) |=> (hresp && hready));
  c_wide_error_tail: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (pin_active && hresp && !hready));
  a_wide_data_hold: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (pin_active && pin_write && !hready) |=> ($stable(hwdata)));
  c_wide_data_hold: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (pin_active && pin_write && !hready));
  a_wide_address_hold: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (hsel && htrans[1] && !hready && !hresp) |=> (hsel && $stable({haddr,htrans,hsize,hwrite,hburst,hprot,hmastlock})));
  c_wide_address_hold: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (hsel && htrans[1] && !hready && !hresp));
endinterface

// Convert accepted beats independently. The source owns burst addressing.
// Default to SINGLE for split beats. Optional groups never cross a
// source beat. Intact bursts retain their independent forwarding policy.
module ahblite_width_adapter #(parameter int AW=32,SDW=128,DDW=32,
  parameter bit REVERSE_SOURCE_LANES=0,REVERSE_DEST_LANES=0,ALLOW_SPLIT=1,PRESERVE_BURST=1,
  parameter int SPLIT_GROUP=1,WINDOWS=1,
  parameter logic [AW:0] NO_SPLIT_FIRST[WINDOWS]='{default:'0},
  parameter logic [AW:0] NO_SPLIT_LIMIT[WINDOWS]='{default:'0},
  parameter bit SOURCE_BE32=0,DEST_BE32=0)(
  input logic clk,rst_n,
  input logic sel,ready_in,wr,input logic [1:0] trans,
  input logic [AW-1:0] addr,input logic [SDW-1:0] wdata,
  input logic [2:0] size,burst,input logic locked,input logic [3:0] prot,
  output logic ready_out,resp,output logic [SDW-1:0] rdata,
  output logic dsel,dwr,output logic [1:0] dtrans,
  output logic [AW-1:0] daddr,output logic [DDW-1:0] dwdata,
  output logic [2:0] dsize,dburst,output logic dlocked,output logic [3:0] dprot,
  input logic dready,dresp,input logic [DDW-1:0] drdata);
  timeunit 1ns; timeprecision 1ps;
  localparam int SB=SDW/8, DB=DDW/8;
  typedef enum logic [2:0] {IDLE,GET_WRITE,ADDRESS,DATA,COMPLETE,ERR1,ERR2} state_t;
  state_t state;
  logic [SDW-1:0] payload;
  int unsigned remaining,step;
  bit splitting;
  // Destination-clock observations, stable through source completion.
  int unsigned completed_bytes;
  logic [AW-1:0] failed_addr;
  bit split_rejected,destination_error;
  initial begin
    if(!(SPLIT_GROUP inside {1,2,4,8,16}) || WINDOWS<1)
      $fatal(1,"Invalid AHB split geometry");
    for(int i=0;i<WINDOWS;i++) begin
      if($isunknown({NO_SPLIT_FIRST[i],NO_SPLIT_LIMIT[i]}) ||
         NO_SPLIT_FIRST[i]>NO_SPLIT_LIMIT[i] || NO_SPLIT_LIMIT[i]>(65'd1<<AW))
        $fatal(1,"Invalid AHB no-split window %0d",i);
    end
  end
  function automatic bit forbidden(input logic [AW-1:0] base,input int unsigned bytes);
    if(bytes<=DB) return 0;
    if(!ALLOW_SPLIT) return 1;
    for(int i=0;i<WINDOWS;i++) begin
      if(NO_SPLIT_FIRST[i]<NO_SPLIT_LIMIT[i] && {1'b0,base}<NO_SPLIT_LIMIT[i] &&
         65'(base)+bytes>NO_SPLIT_FIRST[i]) return 1;
    end
    return 0;
  endfunction
  function automatic logic [2:0] split_kind(input int unsigned bytes);
    int unsigned beats;
    beats=bytes/DB;
    if(beats>SPLIT_GROUP) beats=SPLIT_GROUP;
    case(beats)
      16: return 3'b111;
      8:  return 3'b101;
      4:  return 3'b011;
      2:  return 3'b001;
      default: return 3'b000;
    endcase
  endfunction
  logic lock_q,continuing;
  logic [AW-1:0] beat_addr,next_addr;
  logic [2:0] burst_q;
  logic [1:0] trans_q;
  int unsigned left;
  initial if(AW<1 || AW>64 || SDW<8 || SDW>1024 || DDW<8 || DDW>1024 ||
             (SDW&(SDW-1)) || (DDW&(DDW-1))) $fatal(1,"AHB adapter geometry");

  function automatic int source_lane(input logic [AW-1:0] a,input int j);
    int lane;
    lane=(a%SB)+j;
    if(SOURCE_BE32) return ahblite_chk_pkg::physical_byte_lane(lane,SB,1);
    return REVERSE_SOURCE_LANES?SB-1-lane:lane;
  endfunction
  function automatic int destination_lane(input logic [AW-1:0] a,input int j);
    int lane;
    lane=(a%DB)+j;
    if(DEST_BE32) return ahblite_chk_pkg::physical_byte_lane(lane,DB,1);
    return REVERSE_DEST_LANES?DB-1-lane:lane;
  endfunction

  always_comb begin
    ready_out=state inside {IDLE,COMPLETE,ERR2};
    resp=state inside {ERR1,ERR2};
    dsel=state==ADDRESS;
    dtrans=dsel?trans_q:2'b00;
    dburst=burst_q;
    daddr=beat_addr;
    if(continuing && state!=ADDRESS && state!=ERR1 && state!=ERR2) begin
      dsel=1; dtrans=2'b01;
      daddr=(state==GET_WRITE)?beat_addr:next_addr;
    end
    dlocked=(state==IDLE)?(rst_n && locked):lock_q;
    dwdata='0;
    for(int j=0;j<DB;j++) if(j<step && dwr)
      dwdata[8*destination_lane(beat_addr,j)+:8]=payload[8*source_lane(beat_addr,j)+:8];
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
      state<=IDLE; lock_q<=0; beat_addr<='0; dsize<=0; dwr<=0; dprot<=0;
      continuing<=0; next_addr<=0; burst_q<=0; trans_q<=0; left<=0;
      payload<=0; rdata<=0; remaining<=0; step<=0;
      splitting<=0; completed_bytes<=0; failed_addr<=0;
      split_rejected<=0; destination_error<=0;
    end else case(state)
      IDLE,COMPLETE,ERR2: if(ready_in) begin
        if(sel===1 && trans[1]===1) begin
          int unsigned n;
          n=1<<size;
          completed_bytes<=0; failed_addr<=0; split_rejected<=0;
          destination_error<=0; splitting<=0;
          rdata<=0;
          if($isunknown({addr,wr,size,burst,trans,locked,prot}) ||
             n>SB || addr%n || forbidden(addr,n) ||
             (65'(addr)+n)>(65'd1<<AW)) begin
            state<=ERR1; continuing<=0; left<=0; lock_q<=0; step<=0;
            failed_addr<=addr;
            split_rejected<=!$isunknown({addr,size}) && forbidden(addr,n);
          end else begin
            splitting<=n>DB;
            burst_q<=n>DB ? split_kind(n) : (PRESERVE_BURST?burst:3'd0);
            trans_q<=(PRESERVE_BURST && n<=DB)?trans:2'b10;
            if(trans==2'b10 || n>DB || !PRESERVE_BURST) begin
              continuing<=0; left<=0;
            end
            beat_addr<=addr; dsize<=n>DB?$clog2(DB):size;
            dwr<=wr; dprot<=prot; lock_q<=locked;
            remaining<=n; step<=n>DB?DB:n;
            state<=wr?GET_WRITE:ADDRESS;
          end
        end else begin
          state<=IDLE; step<=0;
          if(!sel || trans!=2'b01) begin continuing<=0; left<=0; lock_q<=0; end
        end
      end
      // HWDATA belongs to the cycle following the accepted address.
      GET_WRITE: begin payload<=wdata; state<=ADDRESS; end
      ADDRESS: if(dready===1) begin
        int unsigned after_beat;
        logic [AW-1:0] wrap_mask,incremented;
        after_beat=trans_q==2'b10 ?
          (burst_q<2?0:(1<<((burst_q>>1)+1))-1) : (left?left-1:0);
        // A two-piece group uses undefined-length INCR and ends in IDLE.
        if(splitting && burst_q==1) after_beat=trans_q==2'b10 ? 1 : 0;
        left<=after_beat;
        continuing<=(!splitting && burst_q==1) || after_beat!=0;
        incremented=beat_addr+AW'(step);
        wrap_mask=(AW'(1)<<(dsize+(burst_q>>1)+1))-1;
        next_addr<=burst_q>=2 && !burst_q[0] ?
          (beat_addr & ~wrap_mask)|(incremented & wrap_mask) : incremented;
        state<=DATA;
      end
      DATA: if(dready===1) begin
        if(dresp!==0) begin
          state<=ERR1; continuing<=0; left<=0; lock_q<=0;
          destination_error<=1; failed_addr<=beat_addr;
        end
        else begin
          completed_bytes<=completed_bytes+step;
          if(!dwr) for(int j=0;j<DB;j++) if(j<step)
            rdata[8*source_lane(beat_addr,j)+:8]<=drdata[8*destination_lane(beat_addr,j)+:8];
          if(remaining==step) state<=COMPLETE;
          else begin
            remaining<=remaining-step; beat_addr<=beat_addr+AW'(step);
            trans_q<=continuing ? 2'b11 : 2'b10;
            if(!continuing) burst_q<=split_kind(remaining-step);
            state<=ADDRESS;
          end
        end
      end
      ERR1: state<=ERR2;
      default: state<=IDLE;
    endcase
  end
endmodule

// Keep the source beat intact during the clock crossing. Only the
// destination domain splits data, collects reads and handles sub-errors.
module ahblite_async_width_adapter #(parameter int AW=32,SDW=128,DDW=32,
  parameter bit REVERSE_SOURCE_LANES=0,REVERSE_DEST_LANES=0,ALLOW_SPLIT=1,PRESERVE_BURST=1,
  parameter int SPLIT_GROUP=1,WINDOWS=1,
  parameter logic [AW:0] NO_SPLIT_FIRST[WINDOWS]='{default:'0},
  parameter logic [AW:0] NO_SPLIT_LIMIT[WINDOWS]='{default:'0},
  parameter bit SOURCE_BE32=0,DEST_BE32=0)(
  input logic rst_n,sclk,dclk,
  input logic sel,ready_in,wr,input logic [1:0] trans,
  input logic [AW-1:0] addr,input logic [SDW-1:0] wdata,
  input logic [2:0] size,burst,input logic locked,input logic [3:0] prot,
  output logic ready_out,resp,output logic [SDW-1:0] rdata,
  output logic dsel,dwr,output logic [1:0] dtrans,
  output logic [AW-1:0] daddr,output logic [DDW-1:0] dwdata,
  output logic [2:0] dsize,dburst,output logic dlocked,output logic [3:0] dprot,
  input logic dready,dresp,input logic [DDW-1:0] drdata);
  timeunit 1ns; timeprecision 1ps;
  wire msel,mwr,mlocked,mready,mresp;
  wire [1:0] mtrans;
  wire [AW-1:0] maddr;
  wire [SDW-1:0] mwdata,mrdata;
  wire [2:0] msize,mburst;
  wire [3:0] mprot;
  ahblite_async_burst #(AW,SDW) crossing(
    .dsel(msel),.dwr(mwr),.dtrans(mtrans),.daddr(maddr),.dwdata(mwdata),
    .dsize(msize),.dburst(mburst),.dlocked(mlocked),.dprot(mprot),
    .dready(mready),.dresp(mresp),.drdata(mrdata),.*);
  ahblite_width_adapter #(AW,SDW,DDW,REVERSE_SOURCE_LANES,REVERSE_DEST_LANES,ALLOW_SPLIT,PRESERVE_BURST,
                          SPLIT_GROUP,WINDOWS,NO_SPLIT_FIRST,NO_SPLIT_LIMIT,SOURCE_BE32,DEST_BE32)
    convert(.clk(dclk),.sel(msel),.ready_in(mready),.wr(mwr),.trans(mtrans),
            .addr(maddr),.wdata(mwdata),.size(msize),.burst(mburst),
            .locked(mlocked),.prot(mprot),.ready_out(mready),.resp(mresp),
            .rdata(mrdata),.*);
endmodule
