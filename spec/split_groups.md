# Grouping AHB-Lite destination transfers

The synchronous and asynchronous [width adapters](width_adapter.md) accept the same optional parameters after PRESERVE_BURST. They retain the original ports. One upstream transfer is the unit of validation and error reporting.

## Split policy

Set ALLOW_SPLIT to allow a source beat wider than the destination. Set WINDOWS to a positive count and provide NO_SPLIT_FIRST and NO_SPLIT_LIMIT arrays of AW+1 bit byte addresses. Each interval includes its first byte and excludes its limit. A limit of 2 ** AW represents the end of the address space. Empty windows disable individual entries. Overlapping windows form a union. The default single empty interval permits all otherwise legal splits.

Any intersection with a nonempty interval rejects the complete wide beat with a two-cycle ERROR before issuing its first destination address. Transfers already fitting the destination remain legal in the same region. Clearing ALLOW_SPLIT rejects every split independently of the windows. The policy does not inspect later beats of the source burst.

## Destination grouping

SPLIT_GROUP caps the number of consecutive pieces in a group. Because both widths and the original transfer size are powers of two, the smaller of the cap and piece count divides the beat exactly.

| Group size | Destination transfer |
|---|---|
| 1 (default) | SINGLE per piece |
| 2 | INCR terminated after the second beat |
| 4 | INCR4 |
| 8 | INCR8 |
| 16 | INCR16 |

Each group starts NONSEQ. The bridge inserts BUSY while waiting for the preceding data phase, then issues SEQ for the next piece. No following group starts until the last piece succeeds. Every group stays inside the original aligned beat, including when the source wraps between beats. Lane reversal, HPROT and HMASTLOCK still follow the width adapter settings. PRESERVE_BURST controls transfers that fit without splitting. A larger group changes downstream burst signaling and retains the serialized data-phase schedule.

## Partial failures

Read completed_bytes, failed_addr, split_rejected and destination_error on the converter at source-beat completion. For the asynchronous wrapper observe the convert instance in the destination clock domain. These fields hold their values until reset or the next accepted active address. Sample once per completion using resp and ready_out to qualify an error.

* completed_bytes counts destination pieces with a successful data phase in bytes. It excludes the failed piece.
* split_rejected reports a policy conflict and failed_addr gives the source beat address. Other invalid controls can also generate an upstream error.
* destination_error reports a failed destination data phase. failed_addr gives that piece's address. Later pieces are suppressed. Discard read data after failure. Earlier writes and device side effects can remain.

## Example

With this 256-to-32-bit bridge a 32-byte access at 2000h produces two INCR4 groups. A 32-byte access at 2080h intersects the four-byte protected interval at 2084h and is rejected before reaching the target. A four-byte access at 2084h fits and can pass. Provide both clocks, reset, an upstream driver and a destination response policy.

~~~systemverilog
  logic sclk,dclk,rst_n;
  ahblite_wide_if #(40,256) src(sclk,rst_n);
  wire dsel,dwr,dlocked,dready,dresp;
  wire [1:0] dtrans;
  wire [2:0] dsize,dburst;
  wire [3:0] dprot;
  wire [39:0] daddr;
  wire [31:0] dwdata,drdata;
  ahblite_async_width_adapter #(.AW(40),.SDW(256),.DDW(32),.SPLIT_GROUP(4),
    .WINDOWS(2),.NO_SPLIT_FIRST('{41'h1000,41'h2084}),
    .NO_SPLIT_LIMIT('{41'h1100,41'h2088})) bridge(
    .sel(src.hsel),.ready_in(src.hready),.wr(src.hwrite),.trans(src.htrans),
    .addr(src.haddr),.wdata(src.hwdata),.size(src.hsize),.burst(src.hburst),
    .locked(src.hmastlock),.prot(src.hprot),.ready_out(src.hready),
    .resp(src.hresp),.rdata(src.hrdata),.*);
  ahblite_responder_if #(40,32) dst(dclk,rst_n,dsel,dready,dwr,dlocked,
    dtrans,dsize,dburst,dprot,daddr,dwdata,dready,dresp,drdata);
  always @(posedge dclk) if(rst_n && bridge.convert.destination_error && bridge.convert.resp && bridge.convert.ready_out)
    $display("Failure at %h after %0d bytes",bridge.convert.failed_addr,
             bridge.convert.completed_bytes);
~~~

Runtime qualification and physical CDC signoff remain deferred.

## Burst target consistency

See [Keep AHB Lite target selection stable across burst address phases](burst_target.md). Runtime qualification remains NOT_RUN.
