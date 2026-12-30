# AHB-Lite · Round-robin grant and data-phase owner tracking

## API

Place ahblite_rr_arbiter at the manager side of the integration. Index request, locked and burst_active by manager. Hold requests through acceptance. The grant is retained through wait states, lock and active bursts. Route the address phase by grant and the write-data phase by data_owner.

## Integration limits

One downstream target per fabric. Address decoding and any clock crossing belong in the system.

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
