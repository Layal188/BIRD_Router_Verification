// ============================================================
// test_remote_max 
// ============================================================

import bird_dv_pkg::*;

class test_remote_max extends bird_test_base;

  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_remote_max";
  endfunction

  virtual task setup_cfg();
    cfg.set_remote_defaults(5'd1, 5'd1, 8'd255);
  endtask

  virtual task run_body();
    bird_remote_max_sequence seq = new("remote_max_seq");
    $display("[test_remote_max] Sending remote packet with maximum payload length");
    seq.start(gen, cfg);
    env.wait_tx_idle(32);
  endtask

endclass
