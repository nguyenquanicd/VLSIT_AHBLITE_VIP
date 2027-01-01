# AHB-Lite · Dual-clock AHB-Lite burst and lock forwarding

## Usage

Use ahblite_async_burst instead of the single-transfer bridge for burst traffic. Wire upstream burst and locked to the new inputs and route dburst and dlocked downstream. Controls are latched alongside the transfer and the adapter inserts BUSY while waiting between beats. Release an indefinite sequence with IDLE. Connect ready_in to the upstream global ready and use a shared reset.

## Integration

The bridge introduces latency and requires both clocks. CDC implementation signoff remains separate.

Use sim/ahblite_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/ahblite_profile.sv](../hdl/ahblite_profile.sv)

See [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Arm IHI 0033, single-manager AHB-Lite. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Wide AHB-Lite targets for shared and asynchronous paths

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.

## Mixed data widths

See [single-clock and dual-clock width conversion](width_adapter.md) for burst preservation, split transfers, lane mapping and error behavior.

## Split policy

See [destination groups](split_groups.md) for bounded bursts, protected regions and partial failure reporting.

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

## Mixed sparse and external regions

See [Mixed sparse and external AHB-Lite regions](mixed_regions.md). Runtime qualification remains NOT_RUN.
