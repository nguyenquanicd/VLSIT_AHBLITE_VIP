// SPDX-License-Identifier: Apache-2.0
package ahblite_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
    bit [63:0] address;
    bit [31:0] id,meta,code;
    bit write;
    int unsigned delay_cycles,count;
    logic [31:0] data[$],mask[$],side[$];
    function logic [31:0] word(int unsigned i);
      return i<data.size()?data[i]:0;
    endfunction
    function logic [31:0] strobe(int unsigned i);
      return i<mask.size()?mask[i]:'1;
    endfunction
    function logic [31:0] aux(int unsigned i);
      return i<side.size()?side[i]:0;
    endfunction
  endclass
endpackage

interface ahblite_responder_if  (
  input logic clk,rst_n,
  input logic hsel,hready,hwrite,hmastlock,input logic [1:0] htrans,
  input logic [2:0] hsize,hburst,input logic [3:0] hprot,
  input logic [31:0] haddr,hwdata,output logic hreadyout,hresp,output logic [31:0] hrdata
);
  timeunit 1ns; timeprecision 1ps;
  import ahblite_responder_pkg::*;
  mailbox #(packet) requests=new();
  mailbox #(packet) replies=new();
  bit blocking_reply=0;
  bit running=0;
  int unsigned reset_epoch=0;
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask



  task automatic idle();
    hreadyout=1; hresp=0; hrdata=0;
  endtask

  task automatic respond();
    packet q,r;
    @(posedge clk);
    forever begin
      if(hsel && hready && htrans[1]) begin
        q=new(); q.address=haddr; q.write=hwrite; q.meta={hmastlock,hprot,hburst,hsize,htrans};
        @(negedge clk); hreadyout=0;
        if(q.write) q.data.push_back(hwdata);
        requests.put(q); next_reply(r);
        repeat(r.delay_cycles) @(negedge clk);
        hrdata=r.word(0); hresp=r.code[0];
        if(hresp) @(negedge clk);
        hreadyout=1;
        @(posedge clk);
        hresp<=0;
      end else @(posedge clk);
    end
  endtask

  task automatic serve();
    if(running) $fatal(1,"Responder already active");
    running=1;
    idle();
    forever begin
      wait(rst_n===1);
      fork
        begin forever respond(); end
        wait(rst_n!==1);
      join_any
      disable fork;
      idle();
      reset_epoch++;
    end
  endtask
endinterface
