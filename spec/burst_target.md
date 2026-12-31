# Burst target consistency

Set `ENFORCE_BURST_TARGET=1` on `ahblite_targets` to require each active SEQ address to decode to the slave selected by the accepted NONSEQ. The router separately tracks the slave that owns the current data response. This keeps mask decoding, the burst anchor and data-phase wait states distinct.

BUSY keeps the burst anchor without accepting a new data phase. IDLE or a new NONSEQ ends the previous anchor. If an active SEQ would switch targets, has an ambiguous or missing match, or has no preceding accepted NONSEQ, the router suppresses target selection and produces the existing two-cycle ERROR. The manager can start another burst with NONSEQ.

A selected address with unknown bits that influence a configured decode cannot choose a leaf. Leave the option clear for the previous per-address selection behavior. Continue to configure nonoverlapping address windows and valid burst geometry. This guard applies with synchronous slaves, sparse responders and asynchronous adapters connected downstream.

The example uses a 48-bit address and a 128-bit data path with two masked windows.


~~~systemverilog

  logic clk,rst_n,hsel;
  logic [1:0] htrans;
  logic [47:0] haddr;
  logic [1:0][47:0] base,mask;
  logic [1:0] ready,resp,select_target;
  logic [1:0][127:0] data;
  logic hready,hresp;
  logic [127:0] hrdata;
  ahblite_targets #(.N(2),.AW(48),.DW(128),.ENFORCE_BURST_TARGET(1)) fabric (.*);
  assign base='{48'h0,48'h800};
  assign mask='{48'hffff_ffff_f800,48'hffff_ffff_f800};

~~~


Runtime qualification remains NOT_RUN.
