# Burst-aware sparse rules

The optional arguments after `limit` in `add_sparse_rule` select `burst_kind`, `lock_kind`, `prot_mask` and `prot_value`. Use the three-bit HBURST encoding for burst and 0 or 1 for HMASTLOCK. A value of -1 leaves that selector unrestricted. HPROT bits selected by the mask must match the corresponding bits in the configured value. Zero mask leaves protection unrestricted.

These selectors combine with the address range, direction, HSIZE, HTRANS, skip and hit limit. Rules match an accepted active beat after the basic geometry and region checks. A beat with an unknown constrained field cannot consume a matching rule's skip count or hit limit. The first eligible rule still supplies the wait minimum and optional two-cycle ERROR.

A wait-only rule preserves the storage operation. An ERROR rule stops that beat before its storage effect. Earlier accepted beats retain their results. Configure rules before starting service. The example applies conditions to locked WRAP4 reads and to the second eligible SEQ write of an unlocked INCR4 burst.


~~~systemverilog

  task automatic configure(virtual ahblite_responder_if #(48,128) target);
    target.sparse_mode=1;
    target.add_sparse_region(0,4095,1,1,1);
    // Delay privileged, locked WRAP4 reads.
    target.add_sparse_rule(48'h100,48'h13f,0,0,3,2,-1,0,0,2,1,4'b0010,4'b0010);
    // Return an error on the second eligible unlocked INCR4 SEQ write.
    target.add_sparse_rule(48'h200,48'h23f,1,1,1,2,3,1,1,3,0);
  endtask

~~~


Runtime qualification remains NOT_RUN.
