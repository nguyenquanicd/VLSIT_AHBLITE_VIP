# Unreleased

Added BE32 word-invariant byte lanes for byte services, sparse responders, typed wide monitors, width adapters and UVM register access and prediction.

Initial unverified initiator and pin monitor preview.

## Unreleased block API

Pipelined SINGLE, INCR, WRAP4/8/16 and INCR4/8/16 with narrow accesses, protection and error termination. Verification deferred.


## Responder extension

AHB-Lite target with address/data pipeline, BUSY suppression, HMASTLOCK capture and two-cycle ERROR. [Integration and limitations](spec/responder.md). Verification deferred.


## Unreleased extended profile

Round-robin grant and data-phase owner tracking. See [integration notes](spec/extensions.md).


## Arbitrated multi-manager AHB-Lite fabric

See the [profile API and configuration](spec/profiles.md). Runtime qualification is deferred.


## Multi-target decode and dual-clock AHB-Lite transport

See the [advanced mode API and configuration](spec/modes.md). Runtime qualification is deferred.


## Dual-clock AHB-Lite burst and lock forwarding

See the [combined mode API](spec/combinations.md). Runtime qualification is deferred.


## Wide AHB-Lite targets for shared and asynchronous paths

See the [peer and monitor API](spec/peer_modes.md). Runtime qualification is deferred.


## AHB address and data phase correlation

See the [decoded transfer API](spec/monitor.md). Clone any published transaction before retaining or modifying it. Runtime qualification is deferred.


## Constrained stimulus and functional coverage

See [sequence classes and monitor coverage](spec/stimulus.md). Runtime qualification remains deferred.


## Sequenced operations

See [multi-step UVM operations](spec/services.md) for command fields and an example.


## Burst progression and error timing

Accepted beats carry zero-based beat_index and busy_before. BUSY counts accepted BUSY cycles before a sequential beat. The decoder follows increment and wrap addresses, transfer size, direction and burst code. It flags misalignment, sequential discontinuities, 1 KiB crossings and malformed two-cycle error responses. A new NONSEQ opens a new context.

Runtime qualification remains deferred.


## Reactive data phase

HREADYOUT is held low while the policy is pending. Write data is sampled 1 ps after the falling edge to let synchronous drive updates settle. A ticket adds a falling-edge synchronization before the programmed delay. Use a half period longer than 1 ps.

See [response policy and reset behavior](spec/responder.md).


## Parameterized UVM integration

AW and DW select the address and data widths. Write data and read replies use low-to-high 32-bit words. A narrow access uses the byte lanes selected by the transfer address and size. Connect HREADY to the selected target response.

See [interface types and example](spec/typed_uvm.md).


## Wide manager port

See [pipelined bursts, exact byte ranges and passive records](spec/wide_source.md).

## UVM register layer

See [wide register access](spec/registers.md) for map geometry, byte enables and error handling.

## Explicit prediction

See [passive register prediction](spec/prediction.md) for wide monitor connections, byte handling and error filtering.

## Mixed data widths

See [single-clock and dual-clock width conversion](spec/width_adapter.md) for burst preservation, split transfers, lane mapping and error behavior.

## Split policy

See [destination groups](spec/split_groups.md) for bounded bursts, protected regions and partial failure reporting.

## Parameterized pin checks

Added 6 optional [pin assertions and trigger covers](spec/wide_checks.md) for ahblite_wide_if. Runtime verification is deferred.

## Optional sparse storage

Enable the [sparse target](spec/sparse_target.md) for byte storage, protection checks and per-region wait cycles. The default reply API remains available.

## Byte burst policy

See [Plan narrow and fixed-length AHB byte bursts with BUSY insertion](spec/byte_policy.md). Runtime qualification remains NOT_RUN.

## Sparse byte runs

See [Split masked AHB byte writes into aligned enabled runs](spec/sparse_runs.md). Runtime qualification remains NOT_RUN.

## Error recovery

See [Resume AHB byte transfers after two cycle errors with per byte results](spec/byte_recovery.md). Runtime qualification remains NOT_RUN.

## Beat response rules

See [Schedule AHB target waits and errors by accepted beat controls](spec/sparse_rules.md). Runtime qualification remains NOT_RUN.

## Mixed burst lists

See [Run mixed AHB Lite bursts with one cycle budget and per burst outcomes](spec/burst_train.md). Runtime qualification remains NOT_RUN.

## Burst-aware sparse rules

See [Match AHB sparse response rules on burst lock and protection](spec/burst_rules.md). Runtime qualification remains NOT_RUN.

## Burst target consistency

See [Keep AHB Lite target selection stable across burst address phases](spec/burst_target.md). Runtime qualification remains NOT_RUN.

## Mixed sparse and external regions

See [Mixed sparse and external AHB-Lite regions](spec/mixed_regions.md). Runtime qualification remains NOT_RUN.

## Shared AHB-Lite bus

Pin-only round-robin arbitration for multiple managers, with grant retention through BUSY, locks and waits. See [shared bus integration](spec/shared_bus.md).

## Multi-layer AHB-Lite matrix

Route managers to independent target layers with per-target arbitration, preserved burst controls and two-cycle error propagation. See [multi-layer routing](spec/multi_layer.md).
