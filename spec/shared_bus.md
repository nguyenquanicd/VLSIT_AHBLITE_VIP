# Shared AHB-Lite bus

Instantiate `ahblite_shared_bus #(N, AW, DW)` from `hdl/ahblite_profile.sv` to share a downstream AHB-Lite bus among `N` same-clock, same-width managers. Index the packed `s_*` ports by manager. Connect each manager's address, control and write data to its input lane and return that lane's `s_hready`, `s_hresp` and `s_hrdata`. A wide VIP source can connect directly. The wrapper derives requests from `HTRANS` and `HMASTLOCK`. Use the one-hot `grant` output to attribute address phases in a monitor.

Connect downstream address, control and write data to a single target or to the common side of `ahblite_targets`. Return global `HREADY`, `HRESP` and `HRDATA` to the wrapper. The fabric tracks the accepted address phase and routes write data and both cycles of an ERROR response to the corresponding manager. The selected manager sees downstream wait states. Unselected managers see ready while driving IDLE and wait when they offer an active transfer. An unselected manager must maintain its offered NONSEQ address phase until that phase is accepted.

Round-robin selection takes place at the initial request or after the current manager presents an unlocked IDLE on a rising edge with `HREADY` high. The grant stays with the same manager through BUSY, burst beats, locked sequences and downstream waits. Managers that need bounded arbitration latency must insert unlocked IDLE cycles between bounded groups of transfers. Back-to-back NONSEQ transfers without IDLE can retain the grant indefinitely. Use the existing [request/grant fabric](profiles.md) for setups that coordinate release through explicit sideband signals. Use the [asynchronous or width-converting adapters](width_adapter.md) at boundaries with another clock or data width.

Reference: [Arm AMBA 3 AHB-Lite Protocol Specification, IHI 0033A](https://documentation-service.arm.com/static/5f914801f86e16515cdc2a27), chapters 1 and 3.

Use the [multi-layer matrix](multi_layer.md) when managers need concurrent access to independent targets.
