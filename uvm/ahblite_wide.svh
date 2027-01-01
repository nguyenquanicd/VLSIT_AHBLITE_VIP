// SPDX-License-Identifier: Apache-2.0
class ahblite_wide_item #(int AW=32,DW=32) extends uvm_sequence_item;
  typedef ahblite_wide_item #(AW,DW) self_t;
  `uvm_object_param_utils(self_t)
  logic [AW-1:0] start_addr;
  bit wr,locked;
  bit [3:0] protection;
  int unsigned size=$clog2(DW/8),burst,gaps[$],budget=200000;
  logic [DW-1:0] words[$];
  bit byte_mode,masked_write,prefer_fixed;
  bit byte_enable[$];
  bit continue_on_error;
  typedef ahblite_wide_types_pkg::geometry #(AW,DW)::burst_t burst_t;
  burst_t train[$];
  int unsigned byte_codes[$];
  int unsigned max_beat_bytes,max_beats,busy_cycles;
  logic [DW/8-1:0] write_mask;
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
    masked_write=src.masked_write; write_mask=src.write_mask;
    prefer_fixed=src.prefer_fixed; max_beat_bytes=src.max_beat_bytes;
    max_beats=src.max_beats; busy_cycles=src.busy_cycles;
    continue_on_error=src.continue_on_error; byte_codes=src.byte_codes;
    train=src.train;
    byte_enable=src.byte_enable;
    byte_mode=src.byte_mode; bytes=src.bytes;
    responses=src.responses; completed=src.completed; status=src.status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    self_t other;
    if(!$cast(other,rhs) || other==null) return 0;
    return masked_write==other.masked_write && (!masked_write || write_mask===other.write_mask) &&
           prefer_fixed==other.prefer_fixed && max_beat_bytes==other.max_beat_bytes &&
           max_beats==other.max_beats && busy_cycles==other.busy_cycles &&
           continue_on_error==other.continue_on_error && byte_codes==other.byte_codes &&
           byte_enable==other.byte_enable && train===other.train &&
           byte_mode==other.byte_mode && bytes===other.bytes &&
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
      req.byte_codes.delete();
      if(req.train.size()) begin
        req.responses.delete(); req.completed=0; req.status=1;
        if(!req.masked_write && !req.byte_mode)
          vif.issue_train(req.train,req.budget,req.continue_on_error,req.completed,req.status);
      end else if(req.masked_write) begin
        req.responses.delete(); req.completed=0; req.status=1;
        if(req.wr && !req.byte_mode && req.words.size()==1)
          vif.issue_masked_write(req.start_addr,req.words[0],req.write_mask,req.locked,
                                 req.protection,req.budget,req.responses,req.completed,req.status);
      end else if(req.byte_mode)
        vif.issue_bytes_detailed(req.start_addr,req.wr,req.locked,req.protection,req.budget,
                        req.bytes,req.responses,req.completed,req.status,
                        req.byte_codes,req.continue_on_error,
                        req.max_beat_bytes,req.max_beats,req.prefer_fixed,req.busy_cycles,req.byte_enable);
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
    bit word_invariant_be;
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
      q.word_invariant_be=vif.word_invariant_be;
      q.trans=vif.mon.htrans; q.size=vif.mon.hsize; q.burst=vif.mon.hburst;
      q.protection=vif.mon.hprot; q.busy_before=busy; busy=0;
      if($isunknown({q.address,q.size,q.wr,q.locked,q.burst,q.trans,q.protection})) begin
        q.malformed=1; continuing=0; continue;
      end
      bytes=1<<q.size;
      if(!vif.legal(q.address,q.size,0,1)) q.malformed=1;
      else for(int j=0;j<bytes;j++) q.lanes[vif.byte_lane(q.address%(DW/8)+j)]=1;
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

class ahblite_reg_sample extends uvm_sequence_item;
  `uvm_object_utils(ahblite_reg_sample)
  uvm_reg_bus_op operation;
  function new(string name="ahblite_reg_sample");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    ahblite_reg_sample src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected map sample")
    super.do_copy(rhs); operation=src.operation;
  endfunction
endclass

// Register-map bytes occupy the low bits of rw.data and rw.byte_en.
// Translate them to physical bus lanes before giving ownership to the driver.
class ahblite_wide_reg_adapter #(int AW=32,DW=32,MAP_BYTES=(DW>64?8:DW/8)) extends uvm_reg_adapter;
  typedef ahblite_wide_reg_adapter #(AW,DW,MAP_BYTES) self_t;
  typedef ahblite_wide_item #(AW,DW) item_t;
  `uvm_object_param_utils(self_t)
  localparam int B=DW/8,SIZE=$clog2(MAP_BYTES);
  int unsigned budget=200000;
  bit [3:0] protection=4'b0011;
  bit word_invariant_be=0;
  function new(string name="ahblite_wide_reg_adapter");
    super.new(name);
    supports_byte_enable=1; provides_responses=0;
    if(MAP_BYTES<1 || MAP_BYTES>B || (MAP_BYTES&(MAP_BYTES-1)) ||
       MAP_BYTES*8>$bits(uvm_reg_data_t) || AW<SIZE)
      `uvm_fatal("RAL_WIDTH","Invalid register map width")
  endfunction

  virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
    item_t q;

    int offset;
    bit wr;
    logic [DW-1:0] value;
    logic [B-1:0] mask;
    if((rw.addr>>AW)!=0 || rw.addr%MAP_BYTES || rw.n_bits>MAP_BYTES*8 || !budget) begin
      `uvm_fatal("RAL_MAP","Check map alignment, address range, data width and cycle budget")
      return null;
    end
    q=item_t::type_id::create("reg_access"); q.budget=budget;
    offset=rw.addr%B; wr=rw.kind inside {UVM_WRITE,UVM_BURST_WRITE}; mask='0; value='0;
    for(int i=0;i<MAP_BYTES;i++) begin
      int lane;
      lane=ahblite_chk_pkg::physical_byte_lane(offset+i,B,word_invariant_be);
      mask[lane]=!wr || rw.byte_en[i];
      if(wr && mask[lane]) value[8*lane+:8]=rw.data[8*i+:8];
    end
    if(!mask) begin
      `uvm_fatal("RAL_MASK","No enabled lane in register write")
      return null;
    end
    q.start_addr=rw.addr; q.wr=wr; q.size=SIZE; q.protection=protection;
    q.words.push_back(value);
    q.masked_write=wr; q.write_mask=mask;
    return q;
  endfunction

  virtual function void bus2reg(uvm_sequence_item bus_item,ref uvm_reg_bus_op rw);
    item_t q;

    bit wr,ok;
    int offset;
    logic [DW-1:0] value;
    logic [B-1:0] mask;
    ahblite_reg_sample sample_item;
    if($cast(sample_item,bus_item) && sample_item!=null) begin
      rw=sample_item.operation;
      if(rw.n_bits!=8*MAP_BYTES || rw.addr%MAP_BYTES) rw.status=UVM_NOT_OK;
      return;
    end
    rw.status=UVM_NOT_OK; rw.data='0; rw.byte_en='0;
    if(!$cast(q,bus_item) || q==null) begin
      `uvm_error("RAL_ITEM","Unexpected register bus transaction")
      return;
    end
    mask='0; value='0; ok=0;
    if(q.byte_mode || q.words.size()!=1 || q.size!=SIZE || q.burst!=0 ||
       q.masked_write!=q.wr) return;
    rw.addr=q.start_addr; wr=q.wr; value=q.words[0];
    if(wr) mask=q.write_mask;
    ok=q.completed==(wr?$countones(mask):1) && q.responses.size()!=0;
    foreach(q.responses[i]) if(q.responses[i]!==0) ok=0;
    if(rw.addr%MAP_BYTES) return;
    offset=rw.addr%B; rw.n_bits=8*MAP_BYTES; rw.kind=wr?UVM_WRITE:UVM_READ;
    if(q.status!=0 || !ok || (wr && $isunknown(mask))) return;
    rw.status=UVM_IS_OK;
    for(int i=0;i<MAP_BYTES;i++) begin
      int lane;
      lane=ahblite_chk_pkg::physical_byte_lane(offset+i,B,word_invariant_be);
      rw.byte_en[i]=!wr || mask[lane];
      if(rw.byte_en[i]) begin
        rw.data[8*i+:8]=value[8*lane+:8];
        if($isunknown(value[8*lane+:8])) rw.status=UVM_HAS_X;
      end
    end
  endfunction
endclass

// Bridge completed bus observations to the standard UVM register predictor.
// Keep the original transfer on the monitor port for protocol consumers.
class ahblite_wide_reg_feed #(int AW=32,DW=32,MAP_BYTES=(DW>64?8:DW/8))
    extends uvm_subscriber #(ahblite_wide_monitor #(AW,DW)::beat_t);
  typedef ahblite_wide_reg_feed #(AW,DW,MAP_BYTES) self_t;
  typedef ahblite_wide_monitor #(AW,DW)::beat_t observation_t;
  `uvm_component_param_utils(self_t)
  localparam int B=DW/8;
  uvm_analysis_port #(ahblite_reg_sample) accesses;
  longint unsigned rejected,published,partial;
  bit full_words_only=0;
  function new(string name,uvm_component parent);
    super.new(name,parent);
    accesses=new("accesses",this);
    if(MAP_BYTES<1 || MAP_BYTES>B || (MAP_BYTES&(MAP_BYTES-1)) ||
       MAP_BYTES*8>$bits(uvm_reg_data_t) || AW<$clog2(MAP_BYTES) || AW>$bits(uvm_reg_addr_t))
      `uvm_fatal("RAL_WIDTH","Invalid passive register map geometry")
  endfunction
  protected function void split_beat(logic wr,logic [AW-1:0] address,
      logic [DW-1:0] data,logic [B-1:0] lanes,input bit word_invariant_be=0);
    logic [B-1:0] address_enables;
    logic [DW-1:0] address_data;
    if($isunknown({wr,address,lanes})) begin rejected++; return; end
    for(int offset=0;offset<B;offset++) begin
      int lane;
      lane=ahblite_chk_pkg::physical_byte_lane(offset,B,word_invariant_be);
      address_enables[offset]=lanes[lane];
      address_data[8*offset+:8]=data[8*lane+:8];
    end
    for(int offset=0;offset<B;offset+=MAP_BYTES) begin
      ahblite_reg_sample s;
      bit bad;
      if(!(address_enables[offset+:MAP_BYTES])) continue;
      if(!(&address_enables[offset+:MAP_BYTES])) begin
        partial++;
        if(full_words_only) begin rejected++; continue; end
      end
      s=new(); s.operation.addr=address-address%B+offset;
      s.operation.kind=wr?UVM_WRITE:UVM_READ;
      s.operation.n_bits=8*MAP_BYTES; s.operation.status=UVM_IS_OK;
      s.operation.byte_en='0; s.operation.data='0;
      bad=0;
      for(int j=0;j<MAP_BYTES;j++) if(address_enables[offset+j]) begin
        s.operation.byte_en[j]=1;
        bad|=$isunknown(address_data[8*(offset+j)+:8]);
        s.operation.data[8*j+:8]=address_data[8*(offset+j)+:8];
      end
      if(bad) begin rejected++; continue; end
      published++;
      accesses.write(s);
    end
  endfunction
  virtual function void write(observation_t t);
    observation_t tr=t;
    if(tr.aborted || tr.malformed || tr.response!==0) begin rejected++; return; end
    split_beat(tr.wr,tr.address,tr.data,tr.lanes,tr.word_invariant_be);
  endfunction
endclass
