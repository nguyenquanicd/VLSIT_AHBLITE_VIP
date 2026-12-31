# AHB-Lite byte burst policy

Use byte_mode on [ahblite_wide_seq](wide_source.md) or supply the following trailing arguments to issue_bytes. Existing calls default to full bus width, no additional length cap, SINGLE or unspecified-length INCR and no injected BUSY cycles.

| Field | Selection |
| --- | --- |
| max_beat_bytes | Zero for bus width or a power of two up to DW/8. The planner selects smaller aligned head and tail accesses as needed. |
| max_beats | Zero for the maximum fitting the current 1 KiB region or a positive bound per burst. |
| prefer_fixed | Select the largest fitting INCR16, INCR8 or INCR4 on each iteration. One remaining beat uses SINGLE and two or three use INCR. |
| busy_cycles | Number of accepted BUSY slots before every SEQ within each burst. No BUSY precedes NONSEQ. |

Reads and writes use ascending byte addresses. When the transfer is narrower than the bus the selected physical lanes rotate on successive beats. A new burst starts at each region boundary. A lock applies to each generated burst independently. Budget covers the entire command including BUSY and waits. On an error completed gives the successful prefix in bytes and responses includes the error beat when captured.

The example starts 32 bytes before a 1 KiB boundary. With four bytes per beat and a limit of eight beats the planned bursts are INCR8, INCR8 and INCR4.

~~~systemverilog
  import ahblite_vip_pkg::*;
  task automatic example(ahblite_wide_agent #(40,128) src);
    ahblite_wide_seq #(40,128) s=new();
    s.command.byte_mode=1;
    s.command.start_addr='h3e0;
    s.command.wr=0;
    s.command.max_beat_bytes=4;
    s.command.max_beats=8;
    s.command.prefer_fixed=1;
    s.command.busy_cycles=2;
    repeat(80) s.command.bytes.push_back(0);
    s.start(src.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Sparse byte runs

See [Split masked AHB byte writes into aligned enabled runs](sparse_runs.md). Runtime qualification remains NOT_RUN.

## Error recovery

See [Resume AHB byte transfers after two cycle errors with per byte results](byte_recovery.md). Runtime qualification remains NOT_RUN.

## Mixed burst lists

See [Run mixed AHB Lite bursts with one cycle budget and per burst outcomes](burst_train.md). Runtime qualification remains NOT_RUN.
