// SPDX-License-Identifier: Apache-2.0
// Commands execute in the active driver under its reset and timeout policy.
virtual class ahblite_service_item extends ahblite_item;
  function new(string name="ahblite_service_item");
    super.new(name);
    extended_mode=1;
  endfunction
  pure virtual task execute(virtual ahblite_if bus);
endclass

class ahblite_service_seq #(type CMD=ahblite_item) extends uvm_sequence #(ahblite_item);
  typedef ahblite_service_seq #(CMD) self_t;
  `uvm_object_param_utils(self_t)
  CMD command;
  function new(string name="ahblite_service_seq");
    super.new(name);
    command=CMD::type_id::create("command");
  endfunction
  virtual task body();
    if(command==null) `uvm_fatal("SERVICE","Missing command")
    start_item(command);
    finish_item(command);
  endtask
endclass

class ahblite_byte_span_cmd extends ahblite_service_item;
  `uvm_object_utils(ahblite_byte_span_cmd)
  bit p_wr; // input
  bit p_locked; // input
  bit [3:0] p_protection; // input
  bit [31:0] p_start_addr; // input
  logic [7:0] p_bytes[$]; // inout
  int unsigned p_completed; // output
  int unsigned p_status; // output
  function new(string name="ahblite_byte_span_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    ahblite_byte_span_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_wr=src.p_wr;
    p_locked=src.p_locked;
    p_protection=src.p_protection;
    p_start_addr=src.p_start_addr;
    p_bytes=src.p_bytes;
    p_completed=src.p_completed;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    ahblite_byte_span_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_wr!==other.p_wr) return 0;
    if(p_locked!==other.p_locked) return 0;
    if(p_protection!==other.p_protection) return 0;
    if(p_start_addr!==other.p_start_addr) return 0;
    if(p_bytes!==other.p_bytes) return 0;
    if(p_completed!==other.p_completed) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual ahblite_if bus);
    bus.byte_span(p_wr,
      p_locked,
      p_protection,
      p_start_addr,
      p_bytes,
      p_completed,
      p_status);
    status=p_status;
  endtask
endclass
typedef ahblite_service_seq #(ahblite_byte_span_cmd) ahblite_byte_span_seq;

// Keep a dependent series on one sequencer. Results are independent copies.
class ahblite_chain_seq extends uvm_sequence #(ahblite_item);
  `uvm_object_utils(ahblite_chain_seq)
  ahblite_item requests[$],results[$];
  bit stop_on_error=1;
  int first_error;
  function new(string name="ahblite_chain_seq");
    super.new(name);
  endfunction
  virtual function void prepare_step(int unsigned index_in_chain,ahblite_item q);
  endfunction
  virtual task body();
    ahblite_item q;
    first_error=-1;
    results.delete();
    foreach(requests[i]) if(requests[i]==null) `uvm_fatal("CHAIN","Null request")
    if(!requests.size()) return;
    lock();
    foreach(requests[i]) begin
      if(!$cast(q,requests[i].clone()) || q==null)
        `uvm_fatal("CHAIN","Clone failed")
      prepare_step(i,q);
      start_item(q);
      finish_item(q);
      results.push_back(q);
      if(q.completion!=ahblite_item::OK) begin
        if(first_error<0) first_error=i;
        if(stop_on_error || q.aborted) break;
      end
    end
    unlock();
  endtask
endclass
