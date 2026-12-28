// REM_09 — remote output only after complete packet (BIRD_spec §7.2)

class bird_test_06_remote_complete_only extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "test_remote_complete_only";
  endfunction

  virtual function string get_type_name();
    return "test_remote_complete_only";
  endfunction

  virtual task setup_cfg();
    cfg.set_remote_defaults(5'd1, 5'd1, 8'd2);
    cfg.frag_num_min = 5'd1;
    cfg.frag_num_max = 5'd31;
  endtask

  virtual task run_body();
    bird_remote_frag_info partial[$];
    bird_remote_frag_info last[$];

    scenario_begin("REM_09 incomplete then complete");
    partial.push_back(make_remote_frag(1, 2, '{8'hAA, 8'hBB}));
    partial.push_back(make_remote_frag(1, 3, '{8'hCC, 8'hDD}));
    send_remote_frags(partial);
    wait_tx_idle();
    check_no_remote_output("after_partial_frags");

    last.push_back(make_remote_frag(1, 1, '{8'h11, 8'h22}));
    send_remote_frags(last);
    wait_tx_idle();
    check_drop_cnt("after_complete_packet");
  endtask
endclass
