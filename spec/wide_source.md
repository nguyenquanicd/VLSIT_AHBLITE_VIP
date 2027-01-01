# Wide AHB-Lite source and monitor

Use ahblite_wide_if #(AW,DW) on a manager port. AW ranges from 1 through 64, DW from 8 through 1024 in powers of two. Bind the matching virtual interface under vif on ahblite_wide_agent #(AW,DW). Set is_active to UVM_PASSIVE for observation only. Active mode provides sequencer and driver. Instantiate a single driver per port. The existing 32-bit interface and sequences remain available.

## Pipelined bursts

Call issue directly or populate ahblite_wide_seq.command. Set start_addr, wr, locked, protection, size and burst. Supply one full-width words entry per transfer, including placeholders for reads. Data occupies the physical byte lanes selected by the address. size is log2 of the number of bytes per beat.

| HBURST | Transfer count |
|---|---|
| 0 SINGLE | One |
| 1 INCR | Any positive count within the 1 KiB region |
| 2 / 3 WRAP4 / INCR4 | Four |
| 4 / 5 WRAP8 / INCR8 | Eight |
| 6 / 7 WRAP16 / INCR16 | Sixteen |

A nonempty gaps queue has one entry per beat. Entry zero must be zero. Each other entry inserts that many accepted BUSY slots before the corresponding SEQ. The driver holds write data through wait states. On the first ERROR cycle it cancels the speculative address phase with IDLE and waits for the response to complete.

## Byte ranges

Set byte_mode and populate bytes in ascending address order, or call issue_bytes. Read placeholders determine the count. The helper emits aligned little-endian SINGLE and INCR transfers, including narrow head and tail operations. Each burst stays in one 1 KiB region. An interval may span several regions. Lock applies to the individual generated bursts. The helper can insert idle cycles between bursts and does not guarantee atomicity across them. size, burst, words and gaps apply only to explicit burst mode.

## Results and observation

* budget covers the entire command in manager clock cycles. Status 0 indicates success, 1 invalid input, 2 a response error, 3 timeout and 4 reset. Inspect completed for the successful prefix in beats or bytes according to mode. responses is indexed by completed bus transfers and includes the terminal ERROR when present. A timeout cannot undo an accepted transfer.
* Subscribe to monitor.observed for one packed beat_t per data phase. The address and controls come from the accepted address phase. The record carries the full physical data, lanes, index, waits, busy_before and response. Inspect malformed for invalid sequencing and ERROR timing. An interrupted data phase sets aborted. These are passive records and do not drive a response.
* For multiple wide sources on a shared bus, use [the pin-only round-robin fabric](shared_bus.md). Connect the selected return path to hready, hresp and hrdata. The example below illustrates a single downstream target. Start its responder once and supply the clocks, reset and response policy.

## Example

The first command wraps a 256-bit bus at a 128-byte boundary. The second reads 101 bytes beginning three bytes before a 1 KiB boundary.

~~~systemverilog
  import ahblite_vip_pkg::*;
  logic clk,rst_n;
  ahblite_wide_if #(40,256) bus(clk,rst_n);
  ahblite_responder_if #(40,256) target(
    .clk,.rst_n,.hsel(bus.hsel),.hready(bus.hready),.hwrite(bus.hwrite),
    .hmastlock(bus.hmastlock),.htrans(bus.htrans),.hsize(bus.hsize),
    .hburst(bus.hburst),.hprot(bus.hprot),.haddr(bus.haddr),.hwdata(bus.hwdata),
    .hreadyout(bus.hready),.hresp(bus.hresp),.hrdata(bus.hrdata));
  task automatic read_wrap(ahblite_wide_agent #(40,256) src);
    ahblite_wide_seq #(40,256) seq=new();
    seq.command.start_addr=40'h01_0000_0060;
    seq.command.burst=2; seq.command.size=5;
    seq.command.gaps='{0,1,0,2};
    repeat(4) seq.command.words.push_back('0);
    seq.start(src.sequencer);
  endtask
  task automatic read_range(ahblite_wide_agent #(40,256) src);
    ahblite_wide_seq #(40,256) seq=new();
    seq.command.byte_mode=1;
    seq.command.start_addr=40'h01_0000_03fd;
    repeat(101) seq.command.bytes.push_back(0);
    seq.start(src.sequencer);
  endtask
~~~

Static compilation only. Runtime qualification is pending.

## Mixed data widths

See [single-clock and dual-clock width conversion](width_adapter.md) for burst preservation, split transfers, lane mapping and error behavior.

## Split policy

See [destination groups](split_groups.md) for bounded bursts, protected regions and partial failure reporting.

## Byte burst policy

See [Plan narrow and fixed-length AHB byte bursts with BUSY insertion](byte_policy.md). Runtime qualification remains NOT_RUN.

## Sparse byte runs

See [Split masked AHB byte writes into aligned enabled runs](sparse_runs.md). Runtime qualification remains NOT_RUN.

## Error recovery

See [Resume AHB byte transfers after two cycle errors with per byte results](byte_recovery.md). Runtime qualification remains NOT_RUN.

## Mixed burst lists

See [Run mixed AHB Lite bursts with one cycle budget and per burst outcomes](burst_train.md). Runtime qualification remains NOT_RUN.
