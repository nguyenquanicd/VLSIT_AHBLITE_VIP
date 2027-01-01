# Optional sparse target

For word-invariant big-endian data lanes, enable the [BE32 mapping](be32_lanes.md) on the responder.

Use ahblite_responder_if.serve() with sparse_mode set before startup. This mode bypasses the packet and ticket queues. The default queued mode remains available. Connect the selected data-phase HREADYOUT to global HREADY as in the single-target example, or route through the target multiplexer.

Each accepted NONSEQ or SEQ beat latches address, size, direction and HPROT. The example requires HPROT[1] in the first region. IDLE and BUSY produce no transfers. The target selects little-endian lanes from HADDR and HSIZE. It samples write data 1 ps after the falling edge following the configured waits. Drive data by that falling edge and keep it stable to completion. Use a half-period longer than 1 ps. Unaligned, oversized, denied or unknown selected data transfers receive a two-cycle ERROR.

Only a successful data-phase HREADY edge commits bytes. The address on that edge can start the next beat. A later error does not roll back earlier completed beats.

```systemverilog
  logic clk,rst_n;
  ahblite_wide_if #(48,128) bus(clk,rst_n);
  ahblite_responder_if #(48,128) link(clk,rst_n,
    bus.hsel,bus.hready,bus.hwrite,bus.hmastlock,bus.htrans,
    bus.hsize,bus.hburst,bus.hprot,bus.haddr,bus.hwdata,
    bus.hready,bus.hresp,bus.hrdata);
  initial begin
    link.sparse_mode=1;
    link.add_sparse_region(0,4095,1,1,2,4'b0010,4'b0010);
    link.add_sparse_region(4096,8191,1,0,0);
    link.sparse_bytes[4096]=8'h42;
    link.serve();
  end
```

## Region and reset policy

Call add_sparse_region before starting the target. Arguments are inclusive low and high addresses, read and write permissions, extra wait cycles, optional protection mask and expected value. Only masked bits must match. Regions must be disjoint. A transfer outside the configured regions fails. With no regions the full address range permits reads and writes with zero extra waits.

Preload sparse_bytes by byte address. Unwritten locations read sparse_fill, initially zero. Reset aborts pending work. Storage persists unless sparse_clear_on_reset is enabled, which clears preloads too when starting under reset. Cumulative sparse_reads, sparse_writes and sparse_errors count completed operations.

This optional storage policy supplies stimulus. Runtime verification with independent RTL remains NOT_RUN.

## Beat response rules

See [Schedule AHB target waits and errors by accepted beat controls](sparse_rules.md). Runtime qualification remains NOT_RUN.

## Burst-aware sparse rules

See [Match AHB sparse response rules on burst lock and protection](burst_rules.md). Runtime qualification remains NOT_RUN.

## Mixed sparse and external regions

See [Mixed sparse and external AHB-Lite regions](mixed_regions.md). Runtime qualification remains NOT_RUN.
