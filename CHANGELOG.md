# Unreleased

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
