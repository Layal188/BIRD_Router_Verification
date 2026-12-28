// REM_06 — maximum FRAG_NUM=31 (BIRD_spec §7)

class bird_test_05_remote_max_frag extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b0;
    checkpoint_name = "test_remote_max_frag";
  endfunction

  virtual function string get_type_name();
    return "test_remote_max_frag";
  endfunction

  virtual task setup_cfg();
    cfg.set_remote_defaults(5'd1, 5'd1, 8'd1);
    cfg.frag_num_min = 5'd1;
    cfg.frag_num_max = 5'd31;
  endtask

  virtual task run_body();
    bird_remote_frag_info frags[$];
    for (int i = 1; i <= 31; i++) begin
      byte unsigned pl[$];
      pl.push_back(byte'(8'hA0 + i[7:0]));
      frags.push_back(make_remote_frag(1, i, pl));
    end
    send_remote_frags(frags);
    wait_tx_idle(32);
    check_drop_cnt("after_max_frag");
  endtask
endclass
