class ahblite_seq extends uvm_sequence #(ahblite_item);
  `uvm_object_utils(ahblite_seq)
  ahblite_item transaction;
  function new(string name="ahblite_seq"); super.new(name); endfunction
  task body();
    if(transaction==null) transaction=ahblite_item::type_id::create("transaction");
    start_item(transaction); finish_item(transaction);
  endtask
endclass
