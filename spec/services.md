# AHBLITE sequenced operations

Single transfers use the largest naturally aligned size that fits. The byte queue is little endian. Check p_completed after a fault. Lock applies per single transfer.

## Example inside a UVM task

```systemverilog
ahblite_byte_span_seq s = new();
s.command.p_wr=0;
s.command.p_start_addr=1023;
s.command.p_bytes='{0,0,0,0};
s.start(agent.sequencer);
```

[Service commands](../uvm/ahblite_services.svh)

| Sequence | Inputs | In/out | Outputs |
|---|---|---|---|
| ahblite_byte_span_seq | p_wr, p_locked, p_protection, p_start_addr | p_bytes | p_completed, p_status |

## Dependent operations

Queue distinct ahblite_item instances or the corresponding command classes (replace the final _seq with _cmd) in ahblite_chain_seq.requests. The sequence locks the sequencer, clones each request and stores the completed copy in results. Override prepare_step to consume earlier results before sending the next request. first_error is zero based and defaults to −1. Set stop_on_error to zero to continue after a device error. Reset or watchdog abort always stops the chain.

Each service uses the existing active driver's hooks and watchdog. Configure all arguments explicitly. Use command.completion and command.status first. Output and in/out arguments may be stale after cancellation. Inspect protocol fields for device outcomes. Sequencer ownership does not imply a continuous chip select or a bus lock.


Runtime qualification remains deferred.


## Wide manager port

See [pipelined bursts, exact byte ranges and passive records](wide_source.md).

## UVM register layer

See [wide register access](registers.md) for map geometry, byte enables and error handling.

## Mixed data widths

See [single-clock and dual-clock width conversion](width_adapter.md) for burst preservation, split transfers, lane mapping and error behavior.

## Split policy

See [destination groups](split_groups.md) for bounded bursts, protected regions and partial failure reporting.

## Parameterized pin checks

Added 6 optional [pin assertions and trigger covers](wide_checks.md) for ahblite_wide_if. Runtime verification is deferred.

## Optional sparse storage

Enable the [sparse target](sparse_target.md) for byte storage, protection checks and per-region wait cycles. The default reply API remains available.

## Byte burst policy

See [Plan narrow and fixed-length AHB byte bursts with BUSY insertion](byte_policy.md). Runtime qualification remains NOT_RUN.

## Sparse byte runs

See [Split masked AHB byte writes into aligned enabled runs](sparse_runs.md). Runtime qualification remains NOT_RUN.

## Error recovery

See [Resume AHB byte transfers after two cycle errors with per byte results](byte_recovery.md). Runtime qualification remains NOT_RUN.

## Beat response rules

See [Schedule AHB target waits and errors by accepted beat controls](sparse_rules.md). Runtime qualification remains NOT_RUN.

## Mixed burst lists

See [Run mixed AHB Lite bursts with one cycle budget and per burst outcomes](burst_train.md). Runtime qualification remains NOT_RUN.

## Burst-aware sparse rules

See [Match AHB sparse response rules on burst lock and protection](burst_rules.md). Runtime qualification remains NOT_RUN.

## Burst target consistency

See [Keep AHB Lite target selection stable across burst address phases](burst_target.md). Runtime qualification remains NOT_RUN.
