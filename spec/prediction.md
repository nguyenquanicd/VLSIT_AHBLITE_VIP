# Passive register prediction

Create the monitor, feed and uvm_reg_predictor during build. Call this example from connect_phase with a locked, byte-addressed little-endian map. The last parameter of the feed and adapter must match the map width in bytes. The example uses a 4-byte map and a 128-bit interface. A passive connection does not require a source sequencer. If a frontdoor also uses the map, keep auto prediction disabled to avoid double updates.

~~~systemverilog
  import ahblite_vip_pkg::*;
  typedef ahblite_wide_monitor #(32,128) monitor_t;
  typedef ahblite_wide_reg_feed #(32,128,4) feed_t;
  typedef ahblite_wide_reg_adapter #(32,128,4) adapter_t;
  typedef uvm_reg_predictor #(ahblite_reg_sample) predictor_t;
  function automatic void connect_prediction(uvm_reg_map regs,monitor_t mon,
      feed_t feed,predictor_t pred);
    adapter_t adapter=new();
    regs.set_auto_predict(0);
    pred.map=regs;
    pred.adapter=adapter;
    mon.observed.connect(feed.analysis_export);
    feed.accesses.connect(pred.bus_in);
  endfunction
~~~

## AHB-Lite observations

Connect the wide monitor to the same bus segment as the device. A completed data phase contributes the enabled lanes from its address phase. Reset aborts, malformed observations and ERROR responses do not update the mirror. Split writes publish each successful transfer independently, including earlier committed parts when a later transfer fails.

## Address and byte handling

The feed splits physical beats into aligned register words in increasing address order. Each accesses publication contains one operation with map-relative lane numbers and an absolute byte address. For [BE32 observations](be32_lanes.md), the feed remaps physical bytes using the profile captured by the monitor. Empty slices are skipped. Unknown enabled bytes suppress that slice. Disabled bytes are zero with their byte enables clear. published counts emitted words, partial counts partially enabled slices and rejected counts discarded observations or slices.

UVM field prediction assumes a field is enabled as a unit. For sparse transfers use byte enables only when they cover whole fields and the register model implements the intended access semantics. Set full_words_only before traffic to suppress partial slices for maps that cannot predict them. Avoid whole-register read comparisons on partial reads. For registers spanning multiple map words, use the predictor only if each register operation supplies all required words without competing accesses. Reset any partially assembled register predictions in the environment when resetting the DUT.

The feed observes bus completions. Device-specific read side effects, alias handling and internal state changes require the corresponding register model. Functional qualification is pending.
