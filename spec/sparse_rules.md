# Sparse AHB beat response rules

Use add_sparse_rule on ahblite_responder_if before serve with sparse_mode enabled. Each rule selects an inclusive byte address range and direction. A beat matches when any of its active byte lanes overlaps the range. Use beat_size to restrict the rule to an HSIZE value and transfer_kind to select NONSEQ (2) or SEQ (3). Both default to -1 for any value.

Matching happens once per accepted address phase, after the ordinary geometry and region checks. IDLE and BUSY never consume a match. A skip count ignores that many eligible beats and allows later rules to match them. The first remaining match wins. Limit caps the hit count, with zero allowing unlimited hits. The counters persist across reset. A hit records selection even if reset interrupts that beat.

The effective wait count is the maximum of the region waits and the rule minimum. A rule with error set then issues the normal two-cycle ERROR and suppresses the beat's storage effects. A wait-only rule retains ordinary data handling. Earlier successful beats in the burst remain committed. Inspect sparse_rules[i].hits for applied rules and sparse_errors for completed error responses.

The example delays reads in one range and injects one write ERROR on the second eligible four-byte SEQ beat in another range. Use the existing byte recovery API when the controller should continue from the next eligible byte.

~~~systemverilog
  task automatic configure(virtual ahblite_responder_if #(48,128) target);
    target.sparse_mode=1;
    target.add_sparse_region(0,4095,1,1,1);
    target.add_sparse_rule(48'h3e0,48'h3ff,1,1,4,.beat_size(2),
                           .transfer_kind(3),.skip(1),.limit(1));
    target.add_sparse_rule(48'h100,48'h13f,0,0,3);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Burst-aware sparse rules

See [Match AHB sparse response rules on burst lock and protection](burst_rules.md). Runtime qualification remains NOT_RUN.
