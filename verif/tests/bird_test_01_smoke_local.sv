// ============================================================
// Smoke test — one directed local packet through full env
// ============================================================

class bird_test_01_smoke_local extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "bird_test_01_smoke_local";
  endfunction

  virtual function string get_type_name();
    return "bird_test_01_smoke_local";
  endfunction

  virtual task setup_cfg();
    cfg.set_local_defaults(8'd2);
  endtask

  virtual task run_body();
    bird_send_local_seq seq;
    seq = new("smoke_local");
    seq.num_txn        = 1;
    seq.use_directed   = 1'b1;
    seq.directed_payload = '{8'hAA, 8'hBB};
    seq.verbose        = verbose;
    seq.start(gen, cfg);
    wait_tx_idle();
    check_drop_cnt("after_valid_local");
  endtask
endclass
