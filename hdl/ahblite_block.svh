// SPDX-License-Identifier: Apache-2.0


task automatic transfer_block(
  input bit locked,
  input int unsigned addr, write, size, burst, prot,
  inout logic [31:0] words[$],
  input logic [31:0] masks[$],
  output logic [31:0] responses[$],
  output int unsigned status
);
  status=0; responses.delete();
  begin : execute_block
  int n,b,span;
  longint unsigned a,base_addr;
  n=words.size(); a=addr;
  if(size>2 || burst>7 || prot>15 || n<1 || n>1024 ||
     (burst==0 && n!=1) || (burst>=2 && n!=(4<<((burst-2)/2)))) begin status=1; return; end
  b=1<<size; span=n*b; base_addr=(a/span)*span;
  if(a%b || ((burst==1 || burst[0]) && a%1024+span>1024)) begin status=1; return; end
  hmastlock=locked; hburst=burst; hsize=size; hwrite=write; hprot=prot;
  for(int i=0;i<=n;i++) begin
    hsel=i<n; htrans=i==n?0:(i==0?2:3); haddr=a[31:0];
    if(i>0 && write) hwdata=words[i-1];
    if(i>0 && i<n && busy_cycles) htrans=1;
    do begin
      sample_edge();
      if(i>0 && hresp===1 && hready===0) begin tick(); htrans=0; hsel=0; end
    end while(hready!==1);
    if(i>0) begin
      responses.push_back(hresp);
      if(!write) words[i-1]=hrdata;
      if(hresp!==0) begin status=2; tick(); htrans=0; hsel=0; hmastlock=0; return; end
    end
    if(i>0 && i<n && busy_cycles) begin
      repeat(busy_cycles-1) begin tick(); do sample_edge(); while(hready!==1); end
      tick(); htrans=3;
      do sample_edge(); while(hready!==1);
    end
    if(i==n) hmastlock<=0;
    a+=b;
    if(burst>=2 && !burst[0] && a>=base_addr+span) a=base_addr;
    tick();
  end
  end
endtask


// Align each transfer independently and pack bytes in address order.
task automatic byte_span(input bit wr,locked,input bit [3:0] protection,
    input bit [31:0] start_addr,inout logic [7:0] bytes[$],
    output int unsigned completed,status);
  longint unsigned cursor;
  int unsigned n,lane,sz;
  logic [31:0] data[$],unused[$],codes[$];
  completed=0; cursor=start_addr; status=1;
  if(!bytes.size() || cursor+bytes.size()>64'h100000000) return;
  while(completed<bytes.size()) begin
    lane=cursor%4; n=bytes.size()-completed;
    sz=(lane==0 && n>=4)?2:(!cursor[0] && n>=2)?1:0;
    n=1<<sz; data.delete(); data.push_back(0);
    for(int k=0;k<n;k++) data[0][8*ahblite_chk_pkg::physical_byte_lane(lane+k,4,word_invariant_be)+:8]=bytes[completed+k];
    transfer_block(locked,cursor,wr,sz,0,protection,data,unused,codes,status);
    if(status) return;
    if(!wr) for(int k=0;k<n;k++) bytes[completed+k]=data[0][8*ahblite_chk_pkg::physical_byte_lane(lane+k,4,word_invariant_be)+:8];
    completed+=n; cursor+=n;
  end
endtask
