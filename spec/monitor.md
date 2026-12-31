# AHB-Lite · AHB address and data phase correlation

## Usage

On each ready edge the prior data phase completes before the next NONSEQ or SEQ address is stored. words[0] holds read or write data, waits counts low HREADY samples, response captures HRESP and locked records HMASTLOCK.

Connect agent.monitor.transfers to a subscriber of ahblite_transfer. The existing samples port continues to publish ahblite_sample on the reference clock. Set cfg.en_monitor_ap to zero to suppress decoded publication. cfg.en_cov controls pin coverage construction and cfg.trace_en enables transaction logging.

The monitor holds an objection while a transfer is open. Its outstanding_ap publishes the current count, and in_reset records sampled reset state. cfg.drain_time_ns adds phase drain time. cfg.decode_limit defaults to 200000 sample clocks and zero disables expiration. Expiration flushes partial records with malformed set. Sampled reset publishes unfinished records with aborted_by_reset set before clearing the decoder.

For serial links choose a reference rate that resolves every protocol transition. Only the fields visible at sampled edges can be reconstructed.

The base driver calls item_done at completion, including cancellation. The completion enum distinguishes OK, ERROR, ABORTED_BY_RESET and TIMEOUT. The existing status is the BFM return code. Subclasses can override pre_drive, post_drive and post_observe. Payload comparison excludes timing, completion and diagnostic metadata. All scalar and queue payload fields retain physical positions. For a list of fields consult do_compare in the item and monitor sources.

Each published object is a new observation. Call clone() before retaining or modifying a received transaction.

## Integration

Connect the bus-level HREADY signal to include upstream stalls.

Use sim/ahblite_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/ahblite_if.sv](../hdl/ahblite_if.sv)
- [uvm/ahblite_agent.svh](../uvm/ahblite_agent.svh)
- [uvm/ahblite_cfg.svh](../uvm/ahblite_cfg.svh)
- [uvm/ahblite_driver.svh](../uvm/ahblite_driver.svh)
- [uvm/ahblite_item.svh](../uvm/ahblite_item.svh)
- [uvm/ahblite_monitor.svh](../uvm/ahblite_monitor.svh)

See [target behavior](peer_modes.md), [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Arm IHI 0033, single-manager AHB-Lite. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Burst progression and error timing

Accepted beats carry zero-based beat_index and busy_before. BUSY counts accepted BUSY cycles before a sequential beat. The decoder follows increment and wrap addresses, transfer size, direction and burst code. It flags misalignment, sequential discontinuities, 1 KiB crossings and malformed two-cycle error responses. A new NONSEQ opens a new context.


## Wide manager port

See [pipelined bursts, exact byte ranges and passive records](wide_source.md).

## Explicit prediction

See [passive register prediction](prediction.md) for wide monitor connections, byte handling and error filtering.

## Beat response rules

See [Schedule AHB target waits and errors by accepted beat controls](sparse_rules.md). Runtime qualification remains NOT_RUN.
