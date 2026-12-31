interface ahblite_checker(
  input logic clk,
  input logic rst_n,
  input logic hsel,
  input logic [1:0] htrans,
  input logic [31:0] haddr,
  input logic hwrite,
  input logic [2:0] hsize,
  input logic [2:0] hburst,
  input logic [31:0] hwdata,
  input logic [3:0] hprot,
  input logic hready,
  input logic hresp,
  input logic [31:0] hrdata,
  input logic data_phase
);
  timeunit 1ns; timeprecision 1ps;
  a_ahblite_001: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
    !hready && !hresp && htrans[1] |=> $stable({haddr,hsize,hwrite})) else $error(ahblite_chk_pkg::CHECK_ID);
  c_ahblite_activity: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
    hready && (hsel && htrans[1] || data_phase));
  a_ahblite_002: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
     (hsel && htrans[1]) |-> (hsize<=2)) else $error(ahblite_chk_pkg::FAULT_ID);
   c_ahblite_fault_condition: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
     (hsel && htrans[1]));

  // Opt in before releasing reset. These checks assume connected pins.
  bit strict_pins=0;
  a_ahblite_control: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (hsel && htrans[1]) |-> (!$isunknown({haddr,hsize,hwrite,hburst,hprot}))) else $error("AHBLITE_PIN_CONTROL");
  c_ahblite_control_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (hsel && htrans[1]));
  a_ahblite_response: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (data_phase) |-> (!$isunknown({hresp,hready}))) else $error("AHBLITE_PIN_RESPONSE");
  c_ahblite_response_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (data_phase));
  a_ahblite_alignment: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (hsel && htrans[1] && hsize<=2) |-> ((haddr & ((32'd1<<hsize)-1))==0)) else $error("AHBLITE_PIN_ALIGNMENT");
  c_ahblite_alignment_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (hsel && htrans[1] && hsize<=2));
  a_ahblite_error_tail: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (data_phase && hresp && !hready) |=> (hresp && hready)) else $error("AHBLITE_PIN_ERROR_TAIL");
  c_ahblite_error_tail_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (data_phase && hresp && !hready));
  a_ahblite_extra_hold: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (!hready && !hresp && hsel && htrans[1]) |=> (hsel && $stable({htrans,hburst,hprot}))) else $error("AHBLITE_PIN_EXTRA_HOLD");
  c_ahblite_extra_hold_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (!hready && !hresp && hsel && htrans[1]));
endinterface
