// SPDX-License-Identifier: Apache-2.0
class ahblite_typed_responder #(int AW=32,DW=32) extends uvm_component;
  typedef ahblite_typed_responder #(AW,DW) self_t;
  typedef virtual ahblite_responder_if #(AW,DW) vif_t;
  `uvm_component_param_utils(self_t)
  vif_t vif;
  uvm_analysis_port #(ahblite_responder_pkg::packet) observed;
  function new(string name,uvm_component parent);
    super.new(name,parent);
    observed=new("observed",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(vif_t)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing ahblite_responder_if")
  endfunction
  task post(ahblite_responder_pkg::packet response);
    ahblite_responder_pkg::packet snapshot;
    if(response==null) `uvm_fatal("REPLY","Null policy packet")
    snapshot=new response;
    vif.replies.put(snapshot);
  endtask
  function bit reply_to(ahblite_responder_pkg::packet request,response);
    return vif.reply_to(request,response);
  endfunction
  task run_phase(uvm_phase phase);
    ahblite_responder_pkg::packet p;
    fork
      vif.serve();
      forever begin
        vif.requests.get(p);
        observed.write(p);
      end
    join
  endtask
endclass

// Keep the original factory name and default virtual interface type.
class ahblite_responder extends ahblite_typed_responder #();
  `uvm_component_utils(ahblite_responder)
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
endclass
