// SPDX-License-Identifier: Apache-2.0
class ahblite_block_seq extends uvm_sequence #(ahblite_item);
  `uvm_object_utils(ahblite_block_seq)
  ahblite_cfg cfg;
  ahblite_item last_item;
  rand int unsigned count;
  rand bit [31:0] payload[];
  constraint shape { payload.size()==count; }
  bit prepared;

  rand bit [31:0] address;
  rand bit [1:0] size;
  rand bit [2:0] burst;
  rand bit [3:0] prot;
  rand bit wr,locked;
  constraint legal {
    size<=2; count inside {[1:256]}; address%(1<<size)==0;
    (burst==0) -> count==1;
    (burst>=2) -> count==(4<<((burst-2)/2));
    (burst==1 || burst[0]) -> (int'(address[9:0])+count*(1<<size)<=1024);
  }

  function new(string name="ahblite_block_seq");
    super.new(name);
  endfunction
  function void post_randomize();
    prepared=1;
  endfunction
  virtual function void configure_item(ahblite_item q);
    q.opt_addr=address; q.opt_size=size; q.opt_burst=burst; q.opt_prot=prot;
    q.opt_write=wr; q.locked=locked;
  endfunction
  virtual task body();
    ahblite_item q;
    if(!uvm_config_db #(ahblite_cfg)::get(get_sequencer(),"","cfg",cfg))
      `uvm_fatal("AHBLITE_SEQ","Missing sequencer configuration")
    if(!prepared) begin
      if(!this.randomize()) `uvm_fatal("AHBLITE_SEQ","Inconsistent constraints")
    end
    prepared=0;
    q=ahblite_item::type_id::create("block");
    start_item(q);
    q.extended_mode=1;
    foreach(payload[k]) q.words.push_back(payload[k]);
    configure_item(q);
    finish_item(q);
    last_item=q;
  endtask
endclass

class ahblite_read_seq extends ahblite_block_seq;
  `uvm_object_utils(ahblite_read_seq)
  constraint variant { wr==0; }
  function new(string name="ahblite_read_seq");
    super.new(name);
  endfunction
endclass

class ahblite_write_seq extends ahblite_block_seq;
  `uvm_object_utils(ahblite_write_seq)
  constraint variant { wr==1; }
  function new(string name="ahblite_write_seq");
    super.new(name);
  endfunction
endclass

class ahblite_wrap_seq extends ahblite_block_seq;
  `uvm_object_utils(ahblite_wrap_seq)
  constraint variant { burst inside {2,4,6}; }
  function new(string name="ahblite_wrap_seq");
    super.new(name);
  endfunction
endclass

class ahblite_increment_seq extends ahblite_block_seq;
  `uvm_object_utils(ahblite_increment_seq)
  constraint variant { burst inside {1,3,5,7}; }
  function new(string name="ahblite_increment_seq");
    super.new(name);
  endfunction
endclass

class ahblite_locked_seq extends ahblite_block_seq;
  `uvm_object_utils(ahblite_locked_seq)
  constraint variant { locked==1; }
  function new(string name="ahblite_locked_seq");
    super.new(name);
  endfunction
endclass

class ahblite_single_seq extends ahblite_block_seq;
  `uvm_object_utils(ahblite_single_seq)
  constraint variant { burst==0; }
  function new(string name="ahblite_single_seq");
    super.new(name);
  endfunction
endclass

class ahblite_error_seq extends uvm_sequence #(ahblite_item);
  `uvm_object_utils(ahblite_error_seq)
  ahblite_item last_item;
  function new(string name="ahblite_error_seq");
    super.new(name);
  endfunction
  virtual task body();
    last_item=ahblite_item::type_id::create("fault");
    start_item(last_item);
    last_item.inj=ahblite_item::OVERSIZE;
    last_item.exp_chk_id=ahblite_chk_pkg::FAULT_ID;
    finish_item(last_item);
  endtask
endclass
