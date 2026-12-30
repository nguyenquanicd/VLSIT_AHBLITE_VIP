class ahblite_monitor extends uvm_monitor;
  `uvm_component_utils(ahblite_monitor)
  ahblite_cfg cfg;
  uvm_analysis_port #(ahblite_sample) samples;
  function new(string name,uvm_component parent);
    super.new(name,parent); samples=new("samples",this);
  endfunction
  task run_phase(uvm_phase phase);
    ahblite_sample pkt;
    forever begin
      @(cfg.vif.mon);
      if(cfg.vif.mon.rst_n!==1) continue;
      pkt=ahblite_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.hsel=cfg.vif.mon.hsel;
      pkt.htrans=cfg.vif.mon.htrans;
      pkt.haddr=cfg.vif.mon.haddr;
      pkt.hwrite=cfg.vif.mon.hwrite;
      pkt.hsize=cfg.vif.mon.hsize;
      pkt.hburst=cfg.vif.mon.hburst;
      pkt.hwdata=cfg.vif.mon.hwdata;
      pkt.hprot=cfg.vif.mon.hprot;
      pkt.hready=cfg.vif.mon.hready;
      pkt.hresp=cfg.vif.mon.hresp;
      pkt.hrdata=cfg.vif.mon.hrdata;
      samples.write(pkt);
    end
  endtask
endclass
