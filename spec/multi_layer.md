# Multi-layer AHB-Lite matrix

Instantiate `ahblite_matrix` from `hdl/ahblite_profile.sv` with the manager count, target count and a common address and data width. Connect every manager to one packed `s_*` lane. Connect each target to one packed `m_*` lane. Supply a single clock and reset. Wire the target's global HREADY input to `m_hready`, and its HREADYOUT, HRESP and HRDATA back to the same lane.

Configure a base and mask per target. Each address must match exactly one target. An unmapped, ambiguous or unknown decode completes locally with a two-cycle ERROR. A SEQ must use the same decoded target as its NONSEQ. BUSY retains the current burst route without starting a data phase.

Each target has an independent round-robin arbiter. Managers targeting distinct layers can transfer concurrently. A target wait state stalls only the affected manager and contenders for that layer. HWDATA follows the manager whose address was accepted on that target. The adapter adds wait states on the upstream manager interface. It sends the original address and controls downstream and inserts BUSY while awaiting later beats of an open burst. Returning ERROR is emitted upstream as a complete two-cycle response.

Keep a locked sequence on one target. The matrix holds that target grant across a locked IDLE and releases it when the sequence drives unlocked IDLE or changes to another valid route after releasing the lock. As with the shared bus, another manager's grant depends on the current manager releasing the target. Other targets can continue meanwhile. Use the target-indexed one-hot `grant` outputs for monitor attribution.

Use the [address map update controller](map_update.md) to stage new decode windows and apply them together once the matrix is idle.

[Arm AMBA 3 AHB-Lite Protocol Specification, §1.3 and §3.2](https://documentation-service.arm.com/static/64258237314e245d086bc8c6#page=22)
