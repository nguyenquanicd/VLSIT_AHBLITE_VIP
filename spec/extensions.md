# AHB-Lite · Round-robin grant and data-phase owner tracking

## API

Place ahblite_rr_arbiter at the manager side of the integration. Index request, locked and burst_active by manager. Hold requests through acceptance. The grant is retained through wait states, lock and active bursts. Route the address phase by grant and the write-data phase by data_owner.

## Integration limits

The bridge introduces latency and requires both clocks. CDC implementation signoff remains separate.

Use the updated sim/ahblite_vip.f from the repository root with UVM compiled first. Additional standalone interfaces and modules require explicit instantiation. The default UVM agent does not automatically enable them. Run standalone tasks only while their pins have no other active driver. Provide external reset and timeout handling.

## Source map

- [hdl/ahblite_advanced.sv](../hdl/ahblite_advanced.sv)
- [hdl/ahblite_responder_if.sv](../hdl/ahblite_responder_if.sv)
- [hdl/ahblite_if.sv](../hdl/ahblite_if.sv)
- [hdl/ahblite_block.svh](../hdl/ahblite_block.svh)

## Reference and evidence

Design reference — Arm IHI 0033, single-manager AHB-Lite. Development source only. Simulation, conformance, coverage, mutation and independent RTL qualification are NOT_RUN. Never substitute these stimulus utilities for a separately sourced RTL DUT.


## Arbitrated multi-manager AHB-Lite fabric

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Multi-target decode and dual-clock AHB-Lite transport

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Dual-clock AHB-Lite burst and lock forwarding

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Wide AHB-Lite targets for shared and asynchronous paths

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
