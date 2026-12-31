# Sparse byte writes

Set byte_mode and wr on a wide command and leave masked_write clear. The optional byte_enable queue has one bit per byte starting at start_addr. It is also the final argument of issue_bytes. Empty means all bytes. Nonempty masks on reads or masks of the wrong length return status 1.

The source skips disabled bytes without accessing the target. Each contiguous enabled run uses the [burst policy](byte_policy.md) with aligned widths, 1 KiB boundaries, length limits, fixed INCR selection and inserted BUSY cycles. No read-modify-write is needed. Lock scope stays per burst and the cycle budget covers the entire request.

Completed counts successful enabled bytes only. On a failure, map that prefix through the set bits of byte_enable to recover the addresses. Responses count issued beats with captured responses. An all-disabled valid request succeeds with zero completed bytes and no bus activity.

~~~systemverilog
  import ahblite_vip_pkg::*;
  task automatic example(ahblite_wide_agent #(40,128) src);
    ahblite_wide_seq #(40,128) s=new();
    s.command.byte_mode=1; s.command.wr=1;
    s.command.start_addr='h3fd;
    s.command.max_beat_bytes=4; s.command.prefer_fixed=1;
    s.command.busy_cycles=1;
    for(int i=0;i<40;i++) begin
      s.command.bytes.push_back(i);
      s.command.byte_enable.push_back(!(i inside {2,3,21}));
    end
    s.start(src.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Error recovery

See [Resume AHB byte transfers after two cycle errors with per byte results](byte_recovery.md). Runtime qualification remains NOT_RUN.
