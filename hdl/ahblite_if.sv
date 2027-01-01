// SPDX-License-Identifier: Apache-2.0
interface ahblite_if(input logic clk, rst_n);
  timeunit 1ns; timeprecision 1ps;
  // Only the active agent calls idle and transfer. Wire inputs to external pins.
  logic hsel;
  logic [1:0] htrans;
  logic [31:0] haddr;
  logic hwrite;
  logic [2:0] hsize;
  logic [2:0] hburst;
  logic [31:0] hwdata;
  logic [3:0] hprot;
  wire hready;
  wire hresp;
  wire [31:0] hrdata;
  logic hmastlock;
  int unsigned busy_cycles;
  bit word_invariant_be=0;
  modport peer(input hmastlock, hsel, htrans, haddr, hwrite, hsize, hburst, hwdata, hprot, output hready, hresp, hrdata);
  task automatic tick(); @(negedge clk); endtask
  task automatic sample_edge(); @(posedge clk); endtask
  logic data_phase;
  always_ff @(posedge clk or negedge rst_n)
    if(!rst_n) data_phase<=0; else if(hready) data_phase<=hsel && htrans[1];
  task automatic idle();
    hmastlock=0;
    hsel='0; htrans='0; haddr='0; hwrite='0; hsize='0; hburst='0; hwdata='0; hprot='0; 
  endtask
  task automatic transfer(
    input bit [31:0] addr,
    input bit [31:0] data,
    input bit write,
    output logic [31:0] result);
    result='0;
    if (addr[1:0]!=0) $fatal(1,"Unaligned address");
    haddr=addr; hsel=1; htrans=2; hsize=2; hwrite=write; hprot=3;
    do sample_edge(); while(hready!==1);
    tick(); hsel=0; htrans=0; hwdata=data;
    do sample_edge(); while(hready!==1);
    if(hresp!==0) $error("AHB response");
    if(!write) result=hrdata;
    tick();
  endtask
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n, hsel, htrans, haddr, hwrite, hsize, hburst, hwdata, hprot, hready, hresp, hrdata;
    input hmastlock;
  endclocking
  ahblite_checker u_checker (.*);
  `include "ahblite_block.svh"
endinterface
