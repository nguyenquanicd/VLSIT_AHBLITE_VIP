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
 endinterface
