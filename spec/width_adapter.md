# AHB-Lite data width conversion

Use ahblite_width_adapter with one clk or ahblite_async_width_adapter with sclk and dclk. Both use a common active-low reset. AW is shared and ranges from 1 through 64. Each of SDW and DDW is independently a power of two from 8 through 1024 bits.

## Example

~~~systemverilog
  logic sclk,dclk,rst_n;
  ahblite_wide_if #(40,128) src(sclk,rst_n);
  wire dsel,dwr,dlocked,dready,dresp;
  wire [1:0] dtrans;
  wire [2:0] dsize,dburst;
  wire [3:0] dprot;
  wire [39:0] daddr;
  wire [31:0] dwdata,drdata;
  ahblite_async_width_adapter #(.AW(40),.SDW(128),.DDW(32)) bridge(
    .sel(src.hsel),.ready_in(src.hready),.wr(src.hwrite),.trans(src.htrans),
    .addr(src.haddr),.wdata(src.hwdata),.size(src.hsize),.burst(src.hburst),
    .locked(src.hmastlock),.prot(src.hprot),.ready_out(src.hready),
    .resp(src.hresp),.rdata(src.hrdata),.*);
  ahblite_responder_if #(40,32) dst(dclk,rst_n,dsel,dready,dwr,dlocked,
    dtrans,dsize,dburst,dprot,daddr,dwdata,dready,dresp,drdata);
~~~

Supply both clocks and reset. Run dst.serve() and provide a policy for each destination transfer. Connect the upstream wide agent to src. This direct connection feeds the sole target's ready output back as global ready. With a response multiplexer connect ready_in to the actual global ready. The asynchronous wrapper uses ahblite_async_burst at SDW and converts on dclk. Budget for crossing latency in both directions, conversion cycles and all destination wait states.

## Address and data phases

* The adapter handles one accepted source beat at a time. The source supplies the actual address of each beat, including wraps. The adapter accepts another address on the prior completion edge. A BUSY or IDLE slot never requests payload.
* When the requested transfer fits DDW, PRESERVE_BURST defaults to one. The destination retains HBURST, HTRANS on active transfers and HSIZE. BUSY cycles hold the next sequential or wrapped address between beats. Clear PRESERVE_BURST to emit only SINGLE transfers.
* By default a larger source beat becomes naturally aligned destination SINGLE transfers at increasing addresses. A 16-byte access at 0x30 with DDW 32 visits 0x30, 0x34, 0x38 and 0x3c. Destination data remains in physical lanes. Read assembly leaves unused source lanes zero. Protection and the source lock are forwarded. No extra arbitration lock is acquired.
* By default byte address modulo port bytes selects a lane. REVERSE_SOURCE_LANES and REVERSE_DEST_LANES independently reverse the lane numbering within each bus word. A byte keeps its address. These switches do not reverse the bits of a byte. For [BE32 word-invariant mapping](be32_lanes.md), use SOURCE_BE32 or DEST_BE32. The BE32 mapping takes precedence over whole-port reversal on the same side.
* Misalignment, unknown address controls, excess source size, address overflow and prohibited splits generate a two-cycle source ERROR without issuing a destination transfer. A destination error stops later pieces. Earlier writes and read side effects cannot be undone. Clear ALLOW_SPLIT for registers requiring one access or for operations that cannot tolerate partial effects. Discard read data after ERROR.
* Keep the source burst legal and use a shared reset. A stopped clock or permanently stalled destination needs an external timeout. The asynchronous path is a simulation utility. Physical CDC signoff and runtime qualification remain pending.

## Split policy

See [destination groups](split_groups.md) for bounded bursts, protected regions and partial failure reporting.
