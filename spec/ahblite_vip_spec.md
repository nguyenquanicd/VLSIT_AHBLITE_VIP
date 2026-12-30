# AHB-Lite legacy single-request contract

Single NONSEQ 32-bit read/write with wait states. Single-request API excludes Pipelined bursts, locks, narrow transfers.

Drive pins (name and optional width) — hsel htrans:2 haddr:32 hwrite hsize:3 hburst:3 hwdata:32 hprot:4. Sense pins — hready hresp hrdata:32.
Request fields — addr:32 data:32 write. Default example — `addr=0; data=1; write=1;`.

Supply clk and active-low rst_n. The active driver begins on falling edges. One tick is one clk period. Configure serial timing through clk and the fields above. Use one clock period per CAN or USB bit and two per SPI or I2S bit. Connect split output enables to external pad logic. A low-drive request on an open-drain bus pulls the line low, otherwise release it. Bind passive observations to the corresponding interface pins externally.

The sequence retains the request object. Inspect its aborted flag and 32-bit result after completion. The result holds read samples for implemented read paths. Unsupported responses are outside this draft. The monitor publishes one sample per rising edge outside reset. Coverage samples the low bit of hsel and hready. The assertion in requirements.csv is a proposed check only.

No approved baseline. Specification intake, protocol and independent DUT research, trace planning, architecture review and qualification remain pending.

See [block transfers](block_api.md) for extended behavior.
