# Parameterized pin checks

Set the instance bit `strict_pins` before releasing reset. It defaults to zero. Reset or disabling checks aborts pending obligations.

```systemverilog
  logic clk,rst_n;
  ahblite_wide_if #(48,256) bus(clk,rst_n);
  initial bus.strict_pins=1;
```

The previous accepted address selects the data phase through wait states. The checker tracks write data stability, active address alignment, control stability during normal stalls and the second error cycle. IDLE and BUSY do not create data phases. Connect the selected slave response to the link.

| Assertion | Trigger cover |
| --- | --- |
| a_wide_control | c_wide_control |
| a_wide_request | c_wide_request |
| a_wide_response | c_wide_response |
| a_wide_error_tail | c_wide_error_tail |
| a_wide_data_hold | c_wide_data_hold |
| a_wide_address_hold | c_wide_address_hold |

Covers count antecedent occurrences only. Runtime verification status is NOT_RUN.
