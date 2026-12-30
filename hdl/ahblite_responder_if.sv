// SPDX-License-Identifier: Apache-2.0
package ahblite_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
    longint unsigned ticket;
    int unsigned epoch;
    bit needs_reply;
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

interface ahblite_responder_if #(parameter int AW=32,DW=32) (
  input logic clk,rst_n,
  input logic hsel,hready,hwrite,hmastlock,input logic [1:0] htrans,
  input logic [2:0] hsize,hburst,input logic [3:0] hprot,
  input logic [AW-1:0] haddr,input logic [DW-1:0] hwdata,output logic hreadyout,hresp,output logic [DW-1:0] hrdata
);
  timeunit 1ns; timeprecision 1ps;
  import ahblite_responder_pkg::*;
  mailbox #(packet) requests=new();
  mailbox #(packet) replies=new();
  bit blocking_reply=0;
  bit running=0;
  bit flush_on_reset=0;
  int unsigned reset_epoch=0;
  bit ticket_mode=0;
  event answer_available;
  packet issued[longint unsigned],answers[longint unsigned];
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask



  task automatic idle();
    hreadyout=1; hresp=0; hrdata=0;
  endtask

  initial if(AW<1 || AW>64 || DW<8 || DW>1024 || DW&(DW-1))
    $fatal(1,"AHB target parameters");
  task automatic respond();
    packet q,r;
    @(posedge clk);
    forever begin
      if(hsel && hready && htrans[1]) begin
        q=new(); q.count=1<<hsize; q.address=haddr; q.write=hwrite; q.meta={hmastlock,hprot,hburst,hsize,htrans};
        @(negedge clk); hreadyout=0;
        #1ps;
        if(q.write) for(int i=0;i<DW;i+=32) q.data.push_back(hwdata>>i);
        request_reply(q,r);
        if(ticket_mode) @(negedge clk);
        repeat(r.delay_cycles) @(negedge clk);
        hrdata=0;
        for(int i=0;i<DW;i+=32) hrdata|=DW'(r.word(i/32))<<i;
        hresp=r.code[0];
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
      issued.delete(); answers.delete();
      if(flush_on_reset) discard_queued();
    end
  endtask

  longint unsigned last_ticket=0;
  task automatic notify_request(input packet q,input bit reactive=0);
    packet snapshot;
    last_ticket++;
    q.ticket=last_ticket; q.epoch=reset_epoch;
    q.needs_reply=reactive;
    snapshot=new q;
    if(reactive) issued[q.ticket]=snapshot;
    requests.put(snapshot);
  endtask
  function automatic void discard_queued();
    packet old;
    while(requests.try_get(old)) begin end
    while(replies.try_get(old)) begin end

  endfunction

  // Accept only the actual published handle from this interface and epoch.
  function automatic bit reply_to(input packet request,response);
    packet snapshot;
    longint unsigned key;
    if(request==null || response==null || rst_n!==1 || !ticket_mode) return 0;
    key=request.ticket;
    if(!request.needs_reply || request.epoch!=reset_epoch || !issued.exists(key) ||
       issued[key]!=request || answers.exists(key)) return 0;
    snapshot=new response;
    answers[key]=snapshot;
    issued.delete(key);
    ->answer_available;

    return 1;
  endfunction

  task automatic request_reply(input packet q,output packet r);
    notify_request(q,ticket_mode);
    if(!ticket_mode) begin next_reply(r); return; end
    while(!answers.exists(q.ticket)) @answer_available;
    r=answers[q.ticket];
    answers.delete(q.ticket);
  endtask
endinterface
