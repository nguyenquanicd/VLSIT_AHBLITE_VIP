# AHB-Lite responder

AHB-Lite target with address/data pipeline, BUSY suppression, HMASTLOCK capture and two-cycle ERROR.

## Connection

Compile sim/ahblite_vip.f with UVM. Use ahblite_responder_if on the peer side and connect external pins by name. clk is the reference clock and rst_n is asynchronous active low. The ahblite_responder component in ahblite_vip_pkg is a separate active component. Do not attach another active driver to its outputs. For non-default interface parameters, call serve directly from the testbench instead of using the default-width component.

~~~systemverilog
// In the build phase of an environment that owns a virtual interface named bus
uvm_config_db #(virtual ahblite_responder_if)::set(this,"peer","vif",bus);
peer = ahblite_vip_pkg::ahblite_responder::type_id::create("peer",this);
~~~

Declare peer as ahblite_vip_pkg::ahblite_responder. The enclosing test owns phase objections. In UVM, subscribe to peer.observed. In direct mode, fork bus.serve() once and consume bus.requests directly. Do not use both consumers concurrently.

## Response policy

Use ahblite_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Queue contents persist across reset so the testbench must remove stale policy entries before deassertion.

Tie HREADY to HREADYOUT for a dedicated point-to-point target. Supply data before the falling edge of the data phase.

## Limits

The bridge introduces latency and requires both clocks. CDC implementation signoff remains separate. See [extension API](extensions.md) for details. No qualification results.

## Companion API

Set item.locked and configure busy_cycles on the initiator interface. BUSY cycles are inserted between beats only.

Use standalone interface tasks only with the corresponding driver quiescent, reset released and an external timeout. Do not run a second service loop on the same pins.


## Extended profile

[Round-robin grant and data-phase owner tracking](extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


## Arbitrated multi-manager AHB-Lite fabric

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Multi-target decode and dual-clock AHB-Lite transport

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Dual-clock AHB-Lite burst and lock forwarding

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Wide AHB-Lite targets for shared and asynchronous paths

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
