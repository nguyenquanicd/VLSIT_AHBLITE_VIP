# Mixed sparse and external AHB-Lite regions

Set sparse_mode on ahblite_responder_if, then configure local ranges with add_sparse_region and externally serviced ranges with add_external_region. Both APIs take disjoint inclusive ranges, read and write permissions, minimum wait cycles and an optional HPROT filter. Each active transfer must fit in one region, including when the transfer is part of a burst.

```systemverilog
task automatic configure_target(virtual ahblite_responder_if #(32,32) bus);
  bus.sparse_mode=1;
  bus.ticket_mode=1;
  bus.add_sparse_region(32'h1000,32'h1fff,1,1);
  bus.add_external_region(32'h2000,32'h2fff,1,0,2);
endtask
```

Start one responder and one consumer for externally routed requests. In ticket mode reply to the original handle. Each request carries address-phase controls and, for writes, the corresponding data-phase words. The existing FIFO policy is also available when ticket_mode is clear. Keep data in the bus byte lanes selected by the address and HSIZE. The response delay is the larger of the selected region's wait and the external response delay, measured after a reply is available.

The responder holds HREADYOUT low while waiting for a reply. It drives the two-cycle ERROR response for rejected transfers or an external error. Unmapped transfers, permission failures and invalid request geometry are handled locally. Sparse byte data and fault rules apply to local regions. Reset cancels waiting tickets and prevents any incomplete local write from committing. Built-in storage counters describe the local path.

See [Arm AMBA AHB, transfer response](https://documentation-service.arm.com/static/6141bf0d674a052ae36ca811?token=#page=61).

Runtime qualification remains NOT_RUN.
