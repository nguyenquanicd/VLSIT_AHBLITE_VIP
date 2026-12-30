# AHB-Lite block API

Pipelined SINGLE, INCR, WRAP4/8/16 and INCR4/8/16 with narrow accesses, protection and error termination. Reference profile — Arm IHI 0033, AHB-Lite.

Create a ahblite_seq and assign transaction = ahblite_item::type_id::create("request") on that sequence. Set transaction.extended_mode to 1. Fill transaction.words and optional masks using push_back before starting on the active sequencer. Each entry is a 32-bit four-state value. Set the scalar options explicitly as needed. These options are independent of the original single-request fields.

One bus-lane-aligned word per beat. Use HBURST encodings 0–7 and HSIZE 0–2. Reads replace words. Responses hold HRESP in order.

| Transaction field | Initial value |
|---|---|
| opt_addr | 0 |
| opt_write | 0 |
| opt_size | 2 |
| opt_burst | 1 |
| opt_prot | 3 |

Status 0 indicates task completion, 1 rejects an invalid option or length, 2 reports a bus or frame error, 3 reports busy or arbitration loss, and 4 reports reset or watchdog expiry. Inspect responses and words after the sequence finishes. A partial result following reset is invalid. Increase cfg.max_cycles for long transfers.

The initial single-role scope is extended below. This is an unqualified source extension. Pin samples are available through monitor.samples. They do not constitute a protocol decoder or compliance evidence.


## Updated scope

AHB-Lite pipelined target, locked bursts and BUSY insertion. Set item.locked and configure busy_cycles on the initiator interface. BUSY cycles are inserted between beats only.

The bridge introduces latency and requires both clocks. CDC implementation signoff remains separate. See [responder usage](responder.md).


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


## Wide manager port

See [pipelined bursts, exact byte ranges and passive records](wide_source.md).

## UVM register layer

See [wide register access](registers.md) for map geometry, byte enables and error handling.
