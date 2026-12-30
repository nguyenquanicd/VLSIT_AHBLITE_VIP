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
