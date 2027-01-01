# Wide register access

Attach ahblite_wide_reg_adapter to the wide source sequencer during connect_phase. The example uses a byte-addressed little-endian map with four bytes per access on a 128-bit bus. Each map operation owns one sequence item. UVM_WRITE and UVM_BURST_WRITE both select a write. The register map issues individual bus operations.

~~~systemverilog
  import ahblite_vip_pkg::*;
  typedef ahblite_wide_item #(32,128) item_t;
  typedef ahblite_wide_reg_adapter #(32,128,4) adapter_t;
  function automatic void connect_map(uvm_reg_map regs,uvm_sequencer #(item_t) sqr);
    adapter_t adapter=new();
    adapter.budget=1200;
    regs.set_sequencer(sqr,adapter);
    regs.set_auto_predict(1);
  endfunction
~~~

## Lane placement

The final parameter MAP_BYTES must match the map width in bytes. It defaults to the smaller of eight bytes and the physical bus width in bytes. Choose a power of two within the bus and UVM register data widths. Align addresses to MAP_BYTES. Low register bytes map to increasing physical lanes starting at address modulo bus bytes. For example a four-byte write at 0x0C with byte enable 0101 on a 128-bit bus updates lanes 12 and 14. Reads cover a complete map word. Choose the map width to avoid adjacent read side effects. For a [BE32 bus segment](be32_lanes.md), set `word_invariant_be` on both the requester interface and the register adapter. The adapter translates the map-relative data and masks within each 32-bit lane group.

Set protection on the adapter before use. Reads issue a SINGLE of MAP_BYTES bytes. Writes use issue_masked_write under one sequencer grant. Each contiguous run of enabled bytes is split into aligned writes. No implicit read is issued. The budget is shared across runs. The first failure stops the operation. Previously accepted writes are not rolled back. Use full-width operations on devices that do not permit subword accesses or multiple side effects.

For direct use set masked_write and wr on ahblite_wide_item. Supply exactly one physical word in words and a nonzero write_mask with one bit per physical byte lane. Leave byte_mode clear. start_addr gives the lowest permitted address in that word. The driver returns completed in bytes for masked writes and one response per issued transfer.

## Results and limits

Configure a positive budget in bus clock cycles. Invalid geometry, out-of-range or misaligned addresses and empty write masks are configuration errors. The driver returns results in the original request. Failed responses, reset, partial completion and timeout yield UVM_NOT_OK. Unknown enabled data yields UVM_HAS_X on a successful transaction before conversion to the register data type. Consume data only on success. Use the [passive register feed](prediction.md) for monitor-driven prediction.

Gate review and runtime qualification remain pending.
