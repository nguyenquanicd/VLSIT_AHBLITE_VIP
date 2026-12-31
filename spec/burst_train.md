# Mixed burst lists

Use `ahblite_wide_if.issue_train` or populate the `train` queue in an `ahblite_wide_item`. Each descriptor carries its own starting address, read or write direction, lock and protection controls, transfer size, burst encoding, optional BUSY schedule, and data queue. For reads, the input queue length supplies the requested beat count and the returned queue supplies the collected data. A list can mix read and write bursts with different geometry.

The source validates all burst geometry and BUSY schedules before dispatch. A single cycle budget applies to the whole list. For each descriptor the source records the completed beat count, sampled responses, status, and whether it observed a complete two-cycle ERROR response. Descriptors skipped before dispatch retain status 5. The item-level completed count is the sum of each descriptor's completed beats.

Enable `continue_on_error` to proceed with the next descriptor after a complete two-cycle ERROR. The failed descriptor retains its partial results, and the next burst starts with NONSEQ. The list reports status 2 when it reaches the end after recovering from at least one such error. A malformed ERROR, reset, or exhausted budget terminates dispatch. Byte-mode and masked-write requests use their respective APIs separately from this descriptor queue.


~~~systemverilog
  import ahblite_vip_pkg::*;
  task automatic example(ahblite_wide_agent #(40,128) agent);
    ahblite_wide_seq #(40,128) seq=new();
    ahblite_wide_item #(40,128)::burst_t wr,rd;
    wr.address='h108; wr.write_en=1; wr.locked=1;
    wr.protection=4'b0011; wr.size=2; wr.burst=2;
    wr.words='{128'h12_00000000_00000000,128'h34_00000000_00000000_00000000,1,2};
    wr.gaps='{0,1,0,2};
    rd.address='h100; rd.size=2; rd.burst=3;
    repeat(4) rd.words.push_back(0);
    seq.command.train='{wr,rd};
    seq.command.continue_on_error=1;
    seq.start(agent.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Burst-aware sparse rules

See [Match AHB sparse response rules on burst lock and protection](burst_rules.md). Runtime qualification remains NOT_RUN.

## Burst target consistency

See [Keep AHB Lite target selection stable across burst address phases](burst_target.md). Runtime qualification remains NOT_RUN.
