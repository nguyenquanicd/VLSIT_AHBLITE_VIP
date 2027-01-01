# AHB-Lite · Multi-target decode and dual-clock AHB-Lite transport

## Usage

Connect ahblite_targets downstream of ahblite_fabric or the [pin-only shared bus](shared_bus.md). Use base and mask per region. Miss and overlap return two-cycle ERROR. For independent clocks connect ahblite_async_target as a target, with ready_in driven by the global HREADY. Wire downstream HBURST to SINGLE and HMASTLOCK low. Reset both domains together.

## Integration

The bridge introduces latency and requires both clocks. CDC implementation signoff remains separate.

Use sim/ahblite_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/ahblite_profile.sv](../hdl/ahblite_profile.sv)

See [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Arm IHI 0033, single-manager AHB-Lite. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Dual-clock AHB-Lite burst and lock forwarding

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Wide AHB-Lite targets for shared and asynchronous paths

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.

## Burst target consistency

See [Keep AHB Lite target selection stable across burst address phases](burst_target.md). Runtime qualification remains NOT_RUN.
