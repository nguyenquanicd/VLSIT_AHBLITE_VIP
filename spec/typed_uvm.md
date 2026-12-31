# AHBLITE parameterized UVM integration

AW and DW select the address and data widths. Write data and read replies use low-to-high 32-bit words. A narrow access uses the byte lanes selected by the transfer address and size. Connect HREADY to the selected target response.

Import uvm_pkg. Set the exact same parameter tuple on the interface, virtual interface and responder. Call connect_peer during build. The existing unparameterized responder class retains its factory name and default dimensions. The typed wrapper exposes the same observed and response policy methods.

## Integration example

~~~systemverilog
typedef ahblite_vip_pkg::ahblite_typed_responder #(40,256) peer_t;
typedef virtual ahblite_responder_if #(40,256) bus_t;
peer_t peer;
function void connect_peer(uvm_component env,bus_t bus);
  uvm_config_db #(bus_t)::set(env,"peer","vif",bus);
  peer=peer_t::type_id::create("peer",env);
endfunction
~~~

The example is a compilation reference. Runtime qualification is deferred.


## Wide manager port

See [pipelined bursts, exact byte ranges and passive records](wide_source.md).

## UVM register layer

See [wide register access](registers.md) for map geometry, byte enables and error handling.

## Explicit prediction

See [passive register prediction](prediction.md) for wide monitor connections, byte handling and error filtering.

## Mixed data widths

See [single-clock and dual-clock width conversion](width_adapter.md) for burst preservation, split transfers, lane mapping and error behavior.

## Byte burst policy

See [Plan narrow and fixed-length AHB byte bursts with BUSY insertion](byte_policy.md). Runtime qualification remains NOT_RUN.
