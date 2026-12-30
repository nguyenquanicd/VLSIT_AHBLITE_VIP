# AHBLITE stimulus and coverage

Use address, size and burst for lane-positioned data. Burst code 1 selects unspecified-length INCR. Fixed-length increments stay within a 1 KiB region.

The active agent supplies cfg to its sequencer. Use the block sequence for combinations or a named variant for a fixed constraint. The sequence randomizes at start if the caller has not randomized it. Each start consumes one configuration. Read last_item after completion. A window holds the sequencer until all slots complete or the watchdog aborts it. Set max_cycles for the entire request. Span counts decoded words.

The opt-in ahblite_error_seq drives OVERSIZE for one sample and restores idle. Its exp_chk_id names ahblite_chk_pkg::FAULT_ID. Use a four-state simulator for X injection. A peer can accept an invalid transfer or remain stalled. Isolate negative traffic and reset the peer before resuming normal operation. An expected ID does not suppress or confirm the assertion.

## Sequence classes

- ahblite_block_seq
- ahblite_read_seq
- ahblite_write_seq
- ahblite_wrap_seq
- ahblite_increment_seq
- ahblite_locked_seq
- ahblite_single_seq
- ahblite_error_seq

## Example inside a UVM task

```systemverilog
ahblite_block_seq s = new();
if (!s.randomize() with { count == 1; }) $fatal;
s.start(agent.sequencer);
```

## Coverage

With en_cov enabled the monitor supplies the subscriber independently of external listeners. COV-AHBLITE-OUTCOME samples malformed and reset-aborted records. COV-AHBLITE-MODES excludes those records and crosses write_en with span and each remaining field individually.

Observed fields include write_en, burst, size, locked, response, waits. These are coverage definitions. No coverage percentage or compliance result is available.

## Source files

- [hdl/ahblite_checker.sv](../hdl/ahblite_checker.sv)
- [hdl/ahblite_chk_pkg.sv](../hdl/ahblite_chk_pkg.sv)
- [uvm/ahblite_agent.svh](../uvm/ahblite_agent.svh)
- [uvm/ahblite_coverage.svh](../uvm/ahblite_coverage.svh)
- [uvm/ahblite_driver.svh](../uvm/ahblite_driver.svh)
- [uvm/ahblite_item.svh](../uvm/ahblite_item.svh)
- [uvm/ahblite_monitor.svh](../uvm/ahblite_monitor.svh)
- [uvm/ahblite_vip_pkg.sv](../uvm/ahblite_vip_pkg.sv)
- [uvm/seq/ahblite_library.svh](../uvm/seq/ahblite_library.svh)


## Sequenced operations

See [multi-step UVM operations](services.md) for command fields and an example.
