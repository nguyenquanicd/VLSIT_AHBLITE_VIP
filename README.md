# AHB-Lite · ahblite_vip

**Development preview · NOT_RUN · no approved gates**

Pipelined SINGLE, INCR, WRAP4/8/16 and INCR4/8/16 with narrow accesses, protection and error termination. See [current limits](spec/responder.md).

[Draft contract](spec/ahblite_vip_spec.md) · [Interface and transfer task](hdl/ahblite_if.sv) · [Active example](examples/quickstart/ahblite_quickstart.sv) · [Passive example](examples/passive/ahblite_passive.sv)

Compile UVM first and expose its macro headers. From this root use sim/quickstart.f or sim/passive.f. From an external directory use `python /path/to/sim/run.py quickstart vlog -sv +incdir+/path/to/uvm/src` with UVM mapped. Instantiate ahblite_if(clk,rst_n) in your top, connect the peer pins, create the example environment in your test and set its virtual interface using the vif key. The active example issues one default request. The passive environment relies on the enclosing test for phase duration.

The sample stream is agent.monitor.samples. The item test checks constructor defaults only. No simulation, interoperability, coverage closure or release claim.

[Checker](hdl/ahblite_checker.sv) · [Preview configuration](spec/vip_config.json) · [Parent catalog](https://github.com/nguyenquanicd/VLSIT_OPEN_VIP_CORE)

The preview configuration documents the source interface. It has not been approved as a flow input. The self-test covers item construction only. The shared base snapshot comes from VLSIT_ASIC_VIP_DESIGN_AI_FLOW d27f1da35e6d.

## Extended transfers

[Block API, protocol options and limitations](spec/block_api.md) · Development source, verification deferred.


## Responder extension

AHB-Lite target with address/data pipeline, BUSY suppression, HMASTLOCK capture and two-cycle ERROR. [Integration and limitations](spec/responder.md). Verification deferred.


Set item.locked and configure busy_cycles on the initiator interface. BUSY cycles are inserted between beats only.

**Current limits** — The bridge introduces latency and requires both clocks. CDC implementation signoff remains separate.


## Extended profile

[Round-robin grant and data-phase owner tracking](spec/extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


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

## Base pin checks

See the [property inventory](spec/pin_checks.md) for strict_pins configuration, signal assumptions and runtime status.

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
