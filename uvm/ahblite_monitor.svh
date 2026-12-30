// SPDX-License-Identifier: Apache-2.0
// New object per observation. No dependency on the driver or sequence item.
class ahblite_transfer extends uvm_sequence_item;
  time started,finished;
  bit aborted_by_reset,malformed;
  longint unsigned start_cycle;
  logic [31:0] words[$];
  logic [31:0] address;
  logic write_en;
  logic [1:0] trans;
  logic [2:0] burst;
  logic [2:0] size;
  logic [3:0] prot;
  logic locked;
  logic response;
  int unsigned waits;
  int unsigned beat_index,busy_before;
  string reason;
  `uvm_object_utils(ahblite_transfer)
  virtual function void do_copy(uvm_object rhs);
    ahblite_transfer source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    started=source.started;
    finished=source.finished;
    aborted_by_reset=source.aborted_by_reset;
    malformed=source.malformed;
    start_cycle=source.start_cycle;
    words=source.words;
    address=source.address;
    write_en=source.write_en;
    trans=source.trans;
    burst=source.burst;
    size=source.size;
    prot=source.prot;
    locked=source.locked;
    response=source.response;
    waits=source.waits;
    beat_index=source.beat_index;
    busy_before=source.busy_before;
    reason=source.reason;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    ahblite_transfer other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(beat_index!=other.beat_index) return 0;
    if(busy_before!=other.busy_before) return 0;
    if(words!==other.words) return 0;
    if(address!==other.address) return 0;
    if(write_en!==other.write_en) return 0;
    if(trans!==other.trans) return 0;
    if(burst!==other.burst) return 0;
    if(size!==other.size) return 0;
    if(prot!==other.prot) return 0;
    if(locked!==other.locked) return 0;
    if(response!==other.response) return 0;
    if(waits!==other.waits) return 0;
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="ahblite_transfer";
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    text={text,$sformatf(" aborted_by_reset=%0h",aborted_by_reset)};
    text={text,$sformatf(" malformed=%0h",malformed)};
    text={text,$sformatf(" start_cycle=%0h",start_cycle)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    text={text,$sformatf(" address=%0h",address)};
    text={text,$sformatf(" write_en=%0h",write_en)};
    text={text,$sformatf(" trans=%0h",trans)};
    text={text,$sformatf(" burst=%0h",burst)};
    text={text,$sformatf(" size=%0h",size)};
    text={text,$sformatf(" prot=%0h",prot)};
    text={text,$sformatf(" locked=%0h",locked)};
    text={text,$sformatf(" response=%0h",response)};
    text={text,$sformatf(" waits=%0h",waits)};
    text={text," ",reason};
    text={text,$sformatf(" beat_index=%0d",beat_index)};
    text={text,$sformatf(" busy_before=%0d",busy_before)};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
    recorder.record_field("aborted_by_reset",aborted_by_reset,$bits(aborted_by_reset),UVM_HEX);
    recorder.record_field("malformed",malformed,$bits(malformed),UVM_HEX);
    recorder.record_field("start_cycle",start_cycle,$bits(start_cycle),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    recorder.record_field("address",address,$bits(address),UVM_HEX);
    recorder.record_field("write_en",write_en,$bits(write_en),UVM_HEX);
    recorder.record_field("trans",trans,$bits(trans),UVM_HEX);
    recorder.record_field("burst",burst,$bits(burst),UVM_HEX);
    recorder.record_field("size",size,$bits(size),UVM_HEX);
    recorder.record_field("prot",prot,$bits(prot),UVM_HEX);
    recorder.record_field("locked",locked,$bits(locked),UVM_HEX);
    recorder.record_field("response",response,$bits(response),UVM_HEX);
    recorder.record_field("waits",waits,$bits(waits),UVM_HEX);
    recorder.record_field("beat_index",beat_index,32,UVM_DEC);
    recorder.record_field("busy_before",busy_before,32,UVM_DEC);
    recorder.record_string("reason",reason);
  endfunction
  function new(string name="ahblite_transfer");
    super.new(name); started=$time;
  endfunction
endclass

class ahblite_monitor extends uvm_monitor;
  `uvm_component_utils(ahblite_monitor)
  ahblite_cfg cfg;
  uvm_analysis_port #(ahblite_sample) samples;
  typedef ahblite_transfer transfer_t;
  uvm_analysis_port #(transfer_t) transfers,internal_ap;
  uvm_analysis_port #(int unsigned) outstanding_ap;
  bit in_reset=1;
  int unsigned outstanding;
  longint unsigned cycle_count;
  protected transfer_t active_items[$];
  protected uvm_phase current_phase;
  function transfer_t begin_transfer(string label);
    transfer_t item;
    item=transfer_t::type_id::create(label);
    item.start_cycle=cycle_count;
    if(!outstanding) current_phase.raise_objection(this,"receiving");
    active_items.push_back(item);
    outstanding=active_items.size(); outstanding_ap.write(outstanding);
    return item;
  endfunction
  virtual function void post_observe(transfer_t item);
  endfunction
  function void publish(transfer_t item);
    int index;
    index=-1;
    foreach(active_items[j]) if(active_items[j]==item) begin index=j; break; end
    if(index<0) return;
    active_items.delete(index);
    item.finished=$time; outstanding=active_items.size();
    if(item.aborted_by_reset) item.reason="reset";
    else if(item.malformed && !item.reason.len()) item.reason="framing";
    internal_ap.write(item);
    post_observe(item);
    if(cfg.trace_en) `uvm_info("OBSERVED",item.convert2string(),UVM_MEDIUM)
    if(cfg.en_monitor_ap) transfers.write(item);
    outstanding_ap.write(outstanding);
    if(!outstanding) current_phase.drop_objection(this,"received");
  endfunction
  function void terminate_partial(bit reset,string reason="framing");
    while(active_items.size()) begin
      transfer_t partial;
      partial=active_items[0]; partial.aborted_by_reset=reset; partial.malformed=!reset; partial.reason=reason;
      publish(partial);
    end
    flush_decoder();
  endfunction
  function new(string name,uvm_component parent);
    super.new(name,parent); transfers=new("transfers",this);
    internal_ap=new("internal_ap",this);
    outstanding_ap=new("outstanding_ap",this); samples=new("samples",this);
  endfunction
  task run_phase(uvm_phase phase);
    ahblite_sample pkt;
    current_phase=phase;
    if(cfg.drain_time_ns) phase.phase_done.set_drain_time(this,cfg.drain_time_ns*1ns);
    flush_decoder();
    forever begin
      @(cfg.vif.mon);
      cycle_count++;
      if(cfg.vif.mon.rst_n!==1) begin
        if(!in_reset) terminate_partial(1);
        in_reset=1; continue;
      end
      in_reset=0;
      if(cfg.decode_limit && active_items.size() &&
         cycle_count-active_items[0].start_cycle>=cfg.decode_limit)
        terminate_partial(0,"timeout");
      pkt=ahblite_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.hmastlock=cfg.vif.mon.hmastlock;
      pkt.hsel=cfg.vif.mon.hsel;
      pkt.htrans=cfg.vif.mon.htrans;
      pkt.haddr=cfg.vif.mon.haddr;
      pkt.hwrite=cfg.vif.mon.hwrite;
      pkt.hsize=cfg.vif.mon.hsize;
      pkt.hburst=cfg.vif.mon.hburst;
      pkt.hwdata=cfg.vif.mon.hwdata;
      pkt.hprot=cfg.vif.mon.hprot;
      pkt.hready=cfg.vif.mon.hready;
      pkt.hresp=cfg.vif.mon.hresp;
      pkt.hrdata=cfg.vif.mon.hrdata;
      decode_step(pkt);
      samples.write(pkt);
    end
  endtask
  transfer_t pending;
  int unsigned index_in_burst,busy_count,remaining;
  logic [31:0] next_address;
  logic [2:0] active_burst,active_size;
  logic active_write;
  bit continuing,error_first;
  function void flush_decoder();
    pending=null; continuing=0; busy_count=0; error_first=0;
  endfunction

  function void decode_step(ahblite_sample p);

    if(p.hready!==1) begin
      if(pending!=null) begin
        pending.waits++;
        if(error_first || $isunknown({p.hready,p.hresp})) pending.malformed=1;
        error_first=p.hresp===1;
      end
      return;
    end
    if(pending!=null) begin
      pending.words.push_back(pending.write_en?p.hwdata:p.hrdata);
      if(p.hresp!==error_first) begin pending.malformed=1; pending.reason="error response timing"; end
      if(p.hresp!==0) continuing=0;
      error_first=0;
      pending.response=p.hresp; publish(pending); pending=null;
    end
    if(p.hsel===1 && p.htrans===1 && continuing) busy_count++;
    else if(p.hsel!==1 || p.htrans===0) begin continuing=0; busy_count=0; end
    if(p.hsel===1 && p.htrans[1]===1) begin
      int unsigned bytes_per_beat,span;
      pending=begin_transfer("beat");
      pending.address=p.haddr; pending.write_en=p.hwrite; pending.trans=p.htrans;
      pending.burst=p.hburst; pending.size=p.hsize; pending.prot=p.hprot;
      pending.locked=p.hmastlock;
      bytes_per_beat=1<<p.hsize;
      if($isunknown({p.haddr,p.hwrite,p.htrans,p.hsize,p.hburst}) || p.hsize>2 ||
         p.haddr%bytes_per_beat!=0) pending.malformed=1;
      if(p.htrans===2) begin
        active_burst=p.hburst; active_size=p.hsize; active_write=p.hwrite;
        index_in_burst=0; busy_count=0;
        remaining=p.hburst<2?1:(4<<((p.hburst-2)/2));
      end else begin
        if(!continuing || p.hsize!==active_size || p.hwrite!==active_write ||
           p.hburst!==active_burst || p.haddr!==next_address) begin
          pending.malformed=1; pending.reason="invalid sequential beat";
        end
        index_in_burst++;
      end
      pending.beat_index=index_in_burst; pending.busy_before=busy_count; busy_count=0;
      if(remaining) remaining--;
      continuing=p.hburst==1 || remaining!=0;
      next_address=p.haddr+bytes_per_beat;
      if(p.hburst>=2 && !p.hburst[0]) begin
        span=bytes_per_beat*(4<<((p.hburst-2)/2));
        next_address=(p.haddr & ~(span-1)) | (next_address & (span-1));
      end
      if(next_address[31:10]!=p.haddr[31:10]) continuing=0;
    end
  endfunction
endclass
