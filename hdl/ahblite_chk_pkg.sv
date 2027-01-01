`include "ahblite_defines.svh"
package ahblite_chk_pkg;
  timeunit 1ns; timeprecision 1ps;
  localparam string CHECK_ID = `AHBLITE_VIP_CHECK_ID;
  localparam string FAULT_ID="AHBLITE_OVERSIZE";
  function automatic int unsigned physical_byte_lane(input int unsigned offset,bus_bytes,
      input bit word_invariant_be);
    if(!word_invariant_be) return offset;
    return offset ^ ((bus_bytes<4 ? bus_bytes : 4)-1);
  endfunction
endpackage
