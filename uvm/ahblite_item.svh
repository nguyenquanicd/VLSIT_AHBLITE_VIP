class ahblite_item extends uvm_sequence_item;
  `uvm_object_utils(ahblite_item)
  rand bit [31:0] addr;
  rand bit [31:0] data;
  rand bit write;
  logic [31:0] result;
  bit aborted;
  function new(string name="ahblite_item");
    super.new(name);
    addr=0; data=1; write=1;
  endfunction
endclass

class ahblite_sample extends uvm_sequence_item;
  `uvm_object_utils(ahblite_sample)
  logic hsel;
  logic [1:0] htrans;
  logic [31:0] haddr;
  logic hwrite;
  logic [2:0] hsize;
  logic [2:0] hburst;
  logic [31:0] hwdata;
  logic [3:0] hprot;
  logic hready;
  logic hresp;
  logic [31:0] hrdata;
  time stamp;
  function new(string name="ahblite_sample"); super.new(name); endfunction
endclass
