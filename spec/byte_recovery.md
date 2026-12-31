# AHB-Lite byte recovery

Set byte_mode on the wide command. By default a failed transfer ends the command. With continue_on_error set, a two-cycle ERROR cancels the pipelined address phase and skips the failed transfer. The next enabled byte starts a new NONSEQ burst under the original cycle budget. The planner recomputes alignment, fixed lengths, BUSY insertion and 1 KiB boundaries. Failed reads preserve their placeholders. A failed write is never retried and prior writes remain visible.

Use issue_bytes_detailed directly with byte_codes and continue_on_error after status and before the optional width policy. Existing issue_bytes calls retain stop-on-error behavior.

| byte_codes value | Meaning |
|---|---|
| 0 | Successful byte |
| 2 | Byte in a transfer with a two-cycle ERROR |
| 5 | No classified completion, including unfinished work at timeout or reset |
| 6 | Disabled by byte_enable |
| 7 | Malformed response, recovery stopped |

Byte codes index the original payload. Completed counts all successful bytes across runs. Responses remain in bus order. Invalid input leaves byte_codes empty. A recovered command still reports status 2. A later timeout or reset takes precedence with status 3 or 4. Use recovery only where continuing past a failed access is appropriate.

~~~systemverilog
  import ahblite_vip_pkg::*;
  task automatic example(ahblite_wide_agent #(40,128) src);
    ahblite_wide_seq #(40,128) s=new();
    s.command.continue_on_error=1;
    s.command.byte_mode=1; s.command.wr=1;
    s.command.start_addr='h3fd;
    s.command.max_beat_bytes=4; s.command.prefer_fixed=1;
    s.command.busy_cycles=1;
    for(int i=0;i<40;i++) begin
      s.command.bytes.push_back(i);
      s.command.byte_enable.push_back(!(i inside {2,3,21}));
    end
    s.start(src.sequencer);
    foreach(s.command.byte_codes[i])
      if(s.command.byte_codes[i]==2) $display("Failed byte at %h",s.command.start_addr+i);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Beat response rules

See [Schedule AHB target waits and errors by accepted beat controls](sparse_rules.md). Runtime qualification remains NOT_RUN.

## Mixed burst lists

See [Run mixed AHB Lite bursts with one cycle budget and per burst outcomes](burst_train.md). Runtime qualification remains NOT_RUN.
