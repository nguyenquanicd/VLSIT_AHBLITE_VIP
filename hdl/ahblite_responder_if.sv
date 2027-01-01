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
  // Optional address-ordered byte store. Regions are inclusive.
  bit word_invariant_be=0;
  function automatic int unsigned sparse_lane(input int unsigned offset);
    return ahblite_chk_pkg::physical_byte_lane(offset,DW/8,word_invariant_be);
  endfunction
  typedef bit [AW-1:0] sparse_addr_t;
  typedef struct {
    sparse_addr_t low,high;
    bit readable,writable;
    int unsigned waits;
    bit [3:0] prot_mask,prot_value;
    bit external_reply;
  } sparse_region_t;
  sparse_region_t sparse_regions[$];
  logic [7:0] sparse_bytes[sparse_addr_t];
  logic [7:0] sparse_fill='0;
  bit sparse_mode=0,sparse_clear_on_reset=0;
  longint unsigned sparse_reads=0,sparse_writes=0,sparse_errors=0;

  typedef struct packed {
    sparse_addr_t low,high;
    bit wr,error;
    int unsigned min_waits;
    int beat_size,transfer_kind,burst_kind,lock_kind;
    logic [3:0] prot_mask,prot_value;
    longint unsigned skip,limit,hits;
  } sparse_rule_t;
  sparse_rule_t sparse_rules[$];

  function automatic void add_sparse_rule(input sparse_addr_t low,high,
      input bit wr,error,input int unsigned min_waits,input int beat_size=-1,
      input int transfer_kind=-1,input longint unsigned skip=0,limit=0,
      input int burst_kind=-1,lock_kind=-1,input logic [3:0] prot_mask=0,prot_value=0);
    sparse_rule_t rule;
    if(running || low>high ||
       $isunknown({min_waits,beat_size,transfer_kind,skip,limit,burst_kind,lock_kind,prot_mask,prot_value}) ||
       beat_size<-1 || beat_size>$clog2(DW/8) || !(transfer_kind inside {-1,2,3}) ||
       !(burst_kind inside {[-1:7]}) || !(lock_kind inside {-1,0,1}) || (!error && !min_waits))
      $fatal(1,"Invalid or late AHB sparse rule");
    rule='{low,high,wr,error,min_waits,beat_size,transfer_kind,burst_kind,lock_kind,
           prot_mask,(prot_value & prot_mask),skip,limit,0};
    sparse_rules.push_back(rule);
  endfunction

  function automatic bit apply_sparse_rule(input sparse_addr_t addr,
      input int unsigned n,input bit wr,input logic [2:0] size,
      input logic [1:0] trans,ref int unsigned waits);
    logic [AW:0] last_byte;
    last_byte={1'b0,addr}+n-1;
    foreach(sparse_rules[i]) begin
      if(addr>sparse_rules[i].high || last_byte<sparse_rules[i].low ||
         wr!=sparse_rules[i].wr ||
         (sparse_rules[i].beat_size>=0 && sparse_rules[i].beat_size!=size) ||
         (sparse_rules[i].transfer_kind>=0 && sparse_rules[i].transfer_kind!=trans) ||
         (sparse_rules[i].burst_kind>=0 && hburst!==sparse_rules[i].burst_kind[2:0]) ||
         (sparse_rules[i].lock_kind>=0 && hmastlock!==sparse_rules[i].lock_kind[0]) ||
         ((hprot & sparse_rules[i].prot_mask)!==sparse_rules[i].prot_value) ||
         (sparse_rules[i].limit && sparse_rules[i].hits>=sparse_rules[i].limit)) continue;
      if(sparse_rules[i].skip) begin sparse_rules[i].skip--; continue; end
      sparse_rules[i].hits++;
      if(waits<sparse_rules[i].min_waits) waits=sparse_rules[i].min_waits;
      return sparse_rules[i].error;
    end
    return 0;
  endfunction

  function automatic void add_sparse_region(input sparse_addr_t low,high,
      input bit readable,writable,input int unsigned waits=0,
      input bit [3:0] prot_mask=0,prot_value=0,input bit external_reply=0);
    sparse_region_t region;
    if(running || low>high) $fatal(1,"Invalid or late sparse region");
    foreach(sparse_regions[i])
      if(low<=sparse_regions[i].high && high>=sparse_regions[i].low)
        $fatal(1,"Overlapping sparse regions");
    region='{low,high,readable,writable,waits,prot_mask,prot_value,external_reply};
    sparse_regions.push_back(region);
  endfunction

  function automatic void add_external_region(input sparse_addr_t low,high,
      input bit readable=1,writable=1,input int unsigned waits=0,
      input bit [3:0] prot_mask=0,prot_value=0);
    add_sparse_region(low,high,readable,writable,waits,prot_mask,prot_value,1);
  endfunction

  function automatic bit sparse_allowed(input sparse_addr_t addr,input int unsigned n,
      input logic wr,input logic [3:0] prot,output int unsigned waits,output bit external_reply);
    logic [AW:0] last_byte;
    waits=0; external_reply=0;
    if(!n || n-1>{AW{1'b1}}) return 0;
    last_byte={1'b0,addr}+(n-1);
    if(last_byte[AW]) return 0;
    if(!sparse_regions.size()) return 1;
    foreach(sparse_regions[i]) begin
      if(addr<sparse_regions[i].low || last_byte>sparse_regions[i].high) continue;
      waits=sparse_regions[i].waits; external_reply=sparse_regions[i].external_reply;
      return (wr?sparse_regions[i].writable:sparse_regions[i].readable) &&
             (((prot^sparse_regions[i].prot_value)&sparse_regions[i].prot_mask)===0);
    end
    return 0;
  endfunction

  function automatic logic [7:0] sparse_read(input sparse_addr_t addr);
    return sparse_bytes.exists(addr)?sparse_bytes[addr]:sparse_fill;
  endfunction

  task automatic sparse_respond();
    sparse_addr_t addr;
    int unsigned n,lane,waits;
    bit wr,failed,external_reply;
    packet q,r;
    logic [DW-1:0] payload;
    @(posedge clk);
    forever begin
      if(hsel===1 && hready===1 && htrans[1]===1) begin
        addr=haddr; wr=hwrite; n=1<<hsize; lane=addr%(DW/8); waits=0; external_reply=0;
        failed=$isunknown({htrans,haddr,hwrite,hsize}) || n>DW/8 || addr%n!=0;
        if(!failed) failed=!sparse_allowed(addr,n,wr,hprot,waits,external_reply);
        if(failed) external_reply=0;
        if(!failed && !external_reply && sparse_rules.size())
          failed=apply_sparse_rule(addr,n,wr,hsize,htrans,waits);
        if(external_reply) begin
          q=new(); q.count=n; q.address=addr; q.write=wr;
          q.meta={hmastlock,hprot,hburst,hsize,htrans};
        end
        @(negedge clk);
        hreadyout=0; hresp=0; hrdata='0;
        if(!external_reply) repeat(waits) @(negedge clk);
        // Same data setup convention as the queued responder.
        #1ps;
        payload=hwdata;
        if(!failed && wr)
          for(int k=0;k<n;k++) if($isunknown(payload[8*sparse_lane(lane+k)+:8])) failed=1;
        if(external_reply) begin
          if(!failed) begin
            if(wr)
              for(int i=0;i<DW;i+=32) q.data.push_back(payload>>i);
            request_reply(q,r);
            if(ticket_mode || blocking_reply) @(negedge clk);
            if(r.delay_cycles>waits) waits=r.delay_cycles;
            failed=r.code[0];
            if(!wr && !failed)
              for(int i=0;i<DW;i+=32) hrdata|=DW'(r.word(i/32))<<i;
          end
          repeat(waits) @(negedge clk);
        end else if(!failed && !wr) begin
          for(int k=0;k<n;k++) hrdata[8*sparse_lane(lane+k)+:8]=sparse_read(addr+k);
        end
        if(failed) begin
          hresp=1;
          @(negedge clk);
        end
        hreadyout=1;
        do @(posedge clk); while(hready!==1);
        if(rst_n===1 && !external_reply) begin
          if(failed) sparse_errors++;
          else if(wr) begin
            for(int k=0;k<n;k++) sparse_bytes[addr+k]=payload[8*sparse_lane(lane+k)+:8];
            sparse_writes++;
          end else sparse_reads++;
        end
        hresp<=0;
        // The same edge may also accept the next pipelined address.
      end else @(posedge clk);
    end
  endtask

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
      if(sparse_mode && sparse_clear_on_reset && rst_n!==1) sparse_bytes.delete();
      wait(rst_n===1);
      fork
        begin
          if(sparse_mode) sparse_respond();
          else forever respond();
        end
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
