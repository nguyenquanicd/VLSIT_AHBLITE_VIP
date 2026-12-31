# Pin checker inventory

The [requirements table](requirements.csv) lists the concurrent assertions and cover properties in the [base checker](../hdl/ahblite_checker.sv). Each row includes the property label, expression and disable condition. The first two columns retain the original baseline IDs and kinds. Status records runtime execution only. All entries remain NOT_RUN.

Enable the additional checks before releasing reset by setting the checker instance's strict_pins bit to one. For a base interface instance named bus use the following in the surrounding testbench.

~~~systemverilog
initial bus.u_checker.strict_pins = 1'b1;
~~~

Leave the bit clear for the original configuration and intentional fault injection. All properties sample on the rising reference clock. A trigger cover counts opportunities for a conditional check. It cannot establish successful completion of the consequent. These properties apply to the base interface instance. Compile-time alternatives and wide interfaces need their own signal mappings.

Assume a single selected target with a valid data_phase indication. The extra hold rule checks HSEL, HTRANS, HBURST and HPROT through normal waits. The two-cycle error rule starts only on an error wait.

| Additional assertion | Trigger | Required result |
|---|---|---|
| a_ahblite_control | `(hsel && htrans[1])` | Same sample `(!$isunknown({haddr,hsize,hwrite,hburst,hprot}))` |
| a_ahblite_response | `(data_phase)` | Same sample `(!$isunknown({hresp,hready}))` |
| a_ahblite_alignment | `(hsel && htrans[1] && hsize<=2)` | Same sample `((haddr & ((32'd1<<hsize)-1))==0)` |
| a_ahblite_error_tail | `(data_phase && hresp && !hready)` | Next sample `(hresp && hready)` |
| a_ahblite_extra_hold | `(!hready && !hresp && hsel && htrans[1])` | Next sample `(hsel && $stable({htrans,hburst,hprot}))` |
