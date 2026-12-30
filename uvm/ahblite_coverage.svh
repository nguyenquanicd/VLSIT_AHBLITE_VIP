class ahblite_coverage extends uvm_subscriber #(ahblite_sample);
  `uvm_component_utils(ahblite_coverage)
  covergroup pin_cg with function sample(logic drive_bit, logic sense_bit);
    option.per_instance=1;
    drive_cp: coverpoint drive_bit;
    sense_cp: coverpoint sense_bit;
    pair: cross drive_cp,sense_cp;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent); pin_cg=new;
  endfunction
  function void write(ahblite_sample t);
    pin_cg.sample(t.hsel,t.hready);
  endfunction
endclass

class ahblite_transfer_coverage extends uvm_subscriber #(ahblite_transfer);
  `uvm_component_utils(ahblite_transfer_coverage)
  typedef ahblite_transfer item_t;
  // COV-AHBLITE-OUTCOME
  covergroup outcomes with function sample(bit aborted,bit malformed);
    option.per_instance=1;
    reset_abort: coverpoint aborted;
    invalid_frame: coverpoint malformed;
  endgroup
  // COV-AHBLITE-MODES
  covergroup modes with function sample(item_t x,int unsigned n);
    option.per_instance=1;
    span: coverpoint n {
      bins zero={0}; bins single={1}; bins short_block={[2:4]};
      bins medium_block={[5:16]}; bins long_block={[17:$]};
    }
    cp_write_en: coverpoint x.write_en { option.auto_bin_max=16; }
    cp_burst: coverpoint x.burst;
    cp_size: coverpoint x.size{ bins supported[]={0,1,2}; }
    cp_locked: coverpoint x.locked { option.auto_bin_max=16; }
    cp_response: coverpoint x.response { option.auto_bin_max=16; }
    cp_waits: coverpoint x.waits{ bins none_seen={0}; bins one={1}; bins multiple={[2:$]}; }
    by_length: cross cp_write_en,span;
    by_burst: cross cp_write_en,cp_burst;
    by_size: cross cp_write_en,cp_size;
    by_locked: cross cp_write_en,cp_locked;
    by_response: cross cp_write_en,cp_response;
    by_waits: cross cp_write_en,cp_waits;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent);
    outcomes=new();
    modes=new();
  endfunction
  virtual function void write(item_t t);
    outcomes.sample(t.aborted_by_reset,t.malformed);
    if(t.aborted_by_reset || t.malformed) return;
    modes.sample(t,t.words.size());
  endfunction
endclass
