# AHB-Lite · Arbitrated multi-manager AHB-Lite fabric

## Usage

Instantiate ahblite_fabric #(N,AW,DW). Connect request and grant per manager and return HREADY, HRESP and HRDATA from the downstream target. Hold address controls during waits. Write data follows the previous owner. Use locked and burst_active to retain ownership.

## Integration

The bridge introduces latency and requires both clocks. CDC implementation signoff remains separate.

Use sim/ahblite_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/ahblite_profile.sv](../hdl/ahblite_profile.sv)

See [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Arm IHI 0033, single-manager AHB-Lite. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Multi-target decode and dual-clock AHB-Lite transport

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Dual-clock AHB-Lite burst and lock forwarding

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Wide AHB-Lite targets for shared and asynchronous paths

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.

## Mixed data widths

See [single-clock and dual-clock width conversion](width_adapter.md) for burst preservation, split transfers, lane mapping and error behavior.

## Burst target consistency

See [Keep AHB Lite target selection stable across burst address phases](burst_target.md). Runtime qualification remains NOT_RUN.
