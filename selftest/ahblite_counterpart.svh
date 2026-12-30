// Expected constructor values only. No DUT behavior.
class ahblite_counterpart;
  static function bit matches(input ahblite_item item);
    return {item.addr, item.data, item.write} === 65'd3;
  endfunction
endclass
