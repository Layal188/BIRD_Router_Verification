// REM_01, CFG_02, CRC_02 — single remote fragment

class bird_test_03_remote_single extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "test_remote_single";
  endfunction

  virtual function string get_type_name();
    return "test_remote_single";
  endfunction

  virtual task setup_cfg();
    cfg.set_remote_defaults(5'd1, 5'd1, 8'd3);
  endtask

  virtual task run_body();
    bird_remote_frag_info frags[$];
    frags.push_back(make_remote_frag(1, 1, '{8'h11, 8'h22, 8'h33}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("after_single_remote");
  endtask
endclass
