# AHB-Lite responder

AHB-Lite target with address/data pipeline, BUSY suppression, HMASTLOCK capture and two-cycle ERROR.

## Connection

Compile sim/ahblite_vip.f with UVM. Use ahblite_responder_if on the peer side and connect external pins by name. clk is the reference clock and rst_n is asynchronous active low. The ahblite_responder component in ahblite_vip_pkg is a separate active component. Do not attach another active driver to its outputs. For non-default widths see the parameterized UVM integration guide.

~~~systemverilog
// In the build phase of an environment that owns a virtual interface named bus
uvm_config_db #(virtual ahblite_responder_if)::set(this,"peer","vif",bus);
peer = ahblite_vip_pkg::ahblite_responder::type_id::create("peer",this);
~~~

Declare peer as ahblite_vip_pkg::ahblite_responder. The enclosing test owns phase objections. In UVM, subscribe to peer.observed. In direct mode, fork bus.serve() once and consume bus.requests directly. Do not use both consumers concurrently.

## Response policy

Use ahblite_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Legacy queue contents persist by default. Set flush_on_reset to discard stale policy entries.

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


## Reactive data phase

HREADYOUT is held low while the policy is pending. Write data is sampled 1 ps after the falling edge to let synchronous drive updates settle. A ticket adds a falling-edge synchronization before the programmed delay. Use a half period longer than 1 ps.

Set bus.ticket_mode before starting serve. The default is FIFO. When ticket mode is enabled, respond once to each published packet whose needs_reply flag is set. Use the original handle delivered through peer.observed or bus.requests. Keep all published packets read-only. A missing reply waits until reset. A response submitted with post cannot resolve a ticket.

~~~systemverilog
// In a subscriber with access to peer and the observed request q
ahblite_responder_pkg::packet r = new();
r.data.push_back(32'h12);
if (q.needs_reply && !peer.reply_to(q,r))
  $warning("Stale or duplicate request");
~~~

reply_to returns zero for a foreign, duplicate, stale or unissued handle. It copies an accepted response before returning. Reset revokes outstanding tickets and their answers even when legacy queues persist. Direct interfaces provide the same reply_to function.

### Reset and ownership

Each observation is a packet snapshot with a monotonically increasing ticket and the current reset epoch. The UVM post method copies its argument. Configure flush_on_reset before service to discard pending requests and queued responses at an asserted reset during service. This includes any keyed policies, AXI read replies, UART mirror or USB endpoint queues present in this interface. Configuration tables and mapped storage remain separate. The default retains queued traffic. Direct users can call discard_queued while service is quiescent. Runtime qualification remains deferred.


## Parameterized UVM integration

AW and DW select the address and data widths. Write data and read replies use low-to-high 32-bit words. A narrow access uses the byte lanes selected by the transfer address and size. Connect HREADY to the selected target response.

See [interface types and example](typed_uvm.md).

## Optional sparse storage

Enable the [sparse target](sparse_target.md) for byte storage, protection checks and per-region wait cycles. The default reply API remains available.

## Mixed sparse and external regions

See [Mixed sparse and external AHB-Lite regions](mixed_regions.md). Runtime qualification remains NOT_RUN.
