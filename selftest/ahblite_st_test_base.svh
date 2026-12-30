class ahblite_st_test_base;
  static function void check_defaults();
    ahblite_item item=new();
    if (!ahblite_counterpart::matches(item)) $fatal(1,"Default request changed");
  endfunction
endclass
