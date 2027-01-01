# AHB-Lite matrix address map updates

Use `ahblite_map_update` with `ahblite_matrix` when a test changes the complete address map at run time, such as switching a boot address range from ROM to RAM. Connect the map controller's `base` and `mask` outputs to the matrix decode inputs and attach the indicated manager and target signals to the same matrix. The map controller and matrix share HCLK and reset.

The controller captures the proposed base and mask arrays on an `update_valid && update_ready` handshake. Each entry uses the existing matrix masked-address comparison. An unknown bit or an overlapping pair of patterns causes rejection, including overlaps between noncontiguous masks. The old map continues to decode traffic while an accepted proposal is pending.

~~~systemverilog
ahblite_map_update #(
  .MANAGERS(2), .TARGETS(2), .AW(32),
  // Index 0 is ROM and index 1 is RAM.
  .RESET_BASE({32'h1000_0000,32'h0000_0000}),
  .RESET_MASK({32'hFFFF_0000,32'hFFFF_0000}),
  .MAX_WAIT(512)
) remap (
  .clk(clk), .rst_n(rst_n),
  .update_valid(update_valid), .update_ready(update_ready),
  .proposed_base(proposed_base), .proposed_mask(proposed_mask),
  .pending(pending), .applied(applied), .rejected(rejected),
  .timed_out(timed_out), .map_version(map_version),
  .base(base), .mask(mask),
  .s_htrans(s_htrans), .s_hmastlock(s_hmastlock),
  .s_hready(s_hready), .s_hresp(s_hresp),
  .m_htrans(m_htrans), .m_hmastlock(m_hmastlock), .m_hready(m_hready), .grant(grant)
);
~~~

To switch the two decode windows in this example, propose `{32'h0000_0000,32'h1000_0000}` as the base array and keep the masks. The helper changes target selection for subsequent addresses. Each target still sees the original HADDR and can translate it according to its own mapping.

The controller applies the staged map after two consecutive sampled idle cycles across the matrix. It requires IDLE on every manager and target, completion on HREADY, no manager error response, no held master lock and no target grant. Have the managers finish their bursts and locks, then hold unlocked IDLE until the result arrives. Transfers can run normally while the proposal is pending. A remap updates both arrays on the same clock edge.

| Signal | Meaning |
| --- | --- |
| `pending` | A validated map is queued. The controller can stage one map at a time. |
| `applied` | One-cycle pulse when the new map becomes active. |
| `rejected` | One-cycle pulse for invalid configuration or a wait timeout. |
| `timed_out` | Qualifies a rejection that exceeded `MAX_WAIT` sampling cycles. Zero `MAX_WAIT` waits indefinitely. |
| `map_version` | Increments on each applied map and resets to zero with the reset map. |

Reset cancels pending updates and restores the configured reset map. For multiple targets, provide nonoverlapping reset patterns. Runtime qualification remains NOT_RUN.

[Arm AMBA 3 AHB-Lite Protocol Specification, decoder signals and transfer phases](https://documentation-service.arm.com/static/64258237314e245d086bc8c6#page=28)
