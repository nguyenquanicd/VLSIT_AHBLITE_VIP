# AHB-Lite · Wide AHB-Lite targets for shared and asynchronous paths

## Usage

Instantiate ahblite_responder_if #(AW,DW) for each downstream target. q.address carries the address and q.count the transfer size in bytes. The data queue holds the entire bus in low-first 32-bit words with physical lane position preserved. Return read data in the same packing and set code bit zero for a two-cycle ERROR response.

## Integration

Select AW 1–64 and power-of-two DW 8–1024, consistent with the connected bridge.

Use sim/ahblite_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/ahblite_responder_if.sv](../hdl/ahblite_responder_if.sv)

See [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Arm IHI 0033, single-manager AHB-Lite. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Wide manager port

See [pipelined bursts, exact byte ranges and passive records](wide_source.md).

## Mixed data widths

See [single-clock and dual-clock width conversion](width_adapter.md) for burst preservation, split transfers, lane mapping and error behavior.

## Optional sparse storage

Enable the [sparse target](sparse_target.md) for byte storage, protection checks and per-region wait cycles. The default reply API remains available.
