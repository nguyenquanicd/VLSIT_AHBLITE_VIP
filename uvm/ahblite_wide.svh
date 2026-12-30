// SPDX-License-Identifier: Apache-2.0
class ahblite_wide_item #(int AW=32,DW=32) extends uvm_sequence_item;
  typedef ahblite_wide_item #(AW,DW) self_t;
  `uvm_object_param_utils(self_t)
  logic [AW-1:0] start_addr;
  bit wr,locked;
  bit [3:0] protection;
  int unsigned size=$clog2(DW/8),burst,gaps[$],budget=200000;
  logic [DW-1:0] words[$];
  bit byte_mode;
  logic [7:0] bytes[$];
  logic responses[$];
  int unsigned completed,status;
  function new(string name="ahblite_wide_item");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    self_t src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected AHB item")
    super.do_copy(rhs);
    start_addr=src.start_addr; wr=src.wr; locked=src.locked;
    protection=src.protection; size=src.size; burst=src.burst;
    gaps=src.gaps; budget=src.budget; words=src.words;
    byte_mode=src.byte_mode; bytes=src.bytes;
    responses=src.responses; completed=src.completed; status=src.status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    self_t other;
    if(!$cast(other,rhs) || other==null) return 0;
    return byte_mode==other.byte_mode && bytes===other.bytes &&
           start_addr===other.start_addr && wr==other.wr && locked==other.locked &&
           protection==other.protection && size==other.size && burst==other.burst &&
           gaps===other.gaps && budget==other.budget && words===other.words &&
           responses===other.responses && completed==other.completed && status==other.status;
  endfunction
endclass

class ahblite_wide_seq #(int AW=32,DW=32) extends uvm_sequence #(ahblite_wide_item #(AW,DW));
  typedef ahblite_wide_seq #(AW,DW) self_t;
  typedef ahblite_wide_item #(AW,DW) item_t;
  `uvm_object_param_utils(self_t)
  item_t command;
  function new(string name="ahblite_wide_seq");
    super.new(name);
    command=item_t::type_id::create("command");
  endfunction
  task body();
    start_item(command); finish_item(command);
  endtask
endclass

class ahblite_wide_driver #(int AW=32,DW=32) extends uvm_driver #(ahblite_wide_item #(AW,DW));
  typedef ahblite_wide_driver #(AW,DW) self_t;
  `uvm_component_param_utils(self_t)
  virtual ahblite_wide_if #(AW,DW) vif;
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
  task run_phase(uvm_phase phase);
    vif.idle();
    forever begin
      seq_item_port.get_next_item(req);
      if(req.byte_mode)
        vif.issue_bytes(req.start_addr,req.wr,req.locked,req.protection,req.budget,
                        req.bytes,req.responses,req.completed,req.status);
      else vif.issue(req.start_addr,req.wr,req.locked,req.size,req.burst,req.protection,
                req.gaps,req.budget,req.words,req.responses,req.completed,req.status);
      seq_item_port.item_done();
    end
  endtask
endclass

class ahblite_wide_monitor #(int AW=32,DW=32) extends uvm_monitor;
  typedef ahblite_wide_monitor #(AW,DW) self_t;
  `uvm_component_param_utils(self_t)
  typedef struct packed {
    logic [AW-1:0] address;
    logic [DW-1:0] data;
    logic [DW/8-1:0] lanes;
    logic [1:0] trans;
    logic [2:0] size,burst;
    logic [3:0] protection;
    logic wr,locked,response;
    bit malformed,aborted;
    int unsigned waits,busy_before,index;
  } beat_t;
  virtual ahblite_wide_if #(AW,DW) vif;
  uvm_analysis_port #(beat_t) observed;
  function new(string name,uvm_component parent);
    super.new(name,parent); observed=new("observed",this);
  endfunction
  task run_phase(uvm_phase phase);
    beat_t q,first;
    bit pending,first_error,continuing;
    int unsigned index,busy,n,bytes;
    forever begin
      @(vif.mon);
      if(vif.mon.rst_n!==1) begin
        if(pending) begin q.aborted=1; observed.write(q); end
        pending=0; first_error=0; continuing=0; busy=0; continue;
      end
      if(vif.mon.hready!==1) begin
        if(pending) begin
          q.waits++;
          if(first_error || $isunknown({vif.mon.hready,vif.mon.hresp})) q.malformed=1;
          first_error=vif.mon.hresp===1;
        end
        continue;
      end
      if(pending) begin
        q.response=vif.mon.hresp;
        q.data=q.wr?vif.mon.hwdata:vif.mon.hrdata;
        if(q.response!==first_error) q.malformed=1;
        if(q.response!==0) continuing=0;
        observed.write(q); pending=0; first_error=0;
      end
      if(vif.mon.hsel!==1 || vif.mon.htrans===0) begin continuing=0; busy=0; continue; end
      if(vif.mon.htrans===1) begin if(continuing) busy++; continue; end
      q='0; pending=1;
      q.address=vif.mon.haddr; q.wr=vif.mon.hwrite; q.locked=vif.mon.hmastlock;
      q.trans=vif.mon.htrans; q.size=vif.mon.hsize; q.burst=vif.mon.hburst;
      q.protection=vif.mon.hprot; q.busy_before=busy; busy=0;
      if($isunknown({q.address,q.size,q.wr,q.locked,q.burst,q.trans,q.protection})) begin
        q.malformed=1; continuing=0; continue;
      end
      bytes=1<<q.size;
      if(!vif.legal(q.address,q.size,0,1)) q.malformed=1;
      else for(int j=0;j<bytes;j++) q.lanes[q.address%(DW/8)+j]=1;
      if(q.trans==2) begin
        index=0; n=q.burst<2?1:(4<<((q.burst-2)/2));
        if(!vif.legal(q.address,q.size,q.burst,n)) q.malformed=1;
        first=q;
      end else begin
        index++;
        if(!continuing || q.burst!=first.burst || q.wr!=first.wr ||
           q.size!=first.size || q.protection!=first.protection ||
           q.address!=vif.beat_address(first.address,first.size,first.burst,n,index) ||
           (q.address>>10)!=(first.address>>10)) q.malformed=1;
      end
      q.index=index;
      continuing=!q.malformed && (q.burst==1 || index+1<n);
    end
  endtask
endclass

class ahblite_wide_agent #(int AW=32,DW=32) extends uvm_agent;
  typedef ahblite_wide_agent #(AW,DW) self_t;
  typedef virtual ahblite_wide_if #(AW,DW) vif_t;
  typedef ahblite_wide_driver #(AW,DW) driver_t;
  typedef ahblite_wide_monitor #(AW,DW) monitor_t;
  typedef uvm_sequencer #(ahblite_wide_item #(AW,DW)) sequencer_t;
  `uvm_component_param_utils(self_t)
  driver_t driver;
  monitor_t monitor;
  sequencer_t sequencer;
  vif_t vif;
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(vif_t)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing wide AHB interface")
    monitor=monitor_t::type_id::create("monitor",this); monitor.vif=vif;
    if(get_is_active()==UVM_ACTIVE) begin
      sequencer=sequencer_t::type_id::create("sequencer",this);
      driver=driver_t::type_id::create("driver",this); driver.vif=vif;
    end
  endfunction
  function void connect_phase(uvm_phase phase);
    if(driver!=null) driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
endclass
