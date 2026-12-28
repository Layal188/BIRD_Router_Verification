// Invalid cfg test
// Covers: DROP_01 through DROP_06

class test_invalid_cfg extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    checkpoint_name = "test_invalid_cfg";
  endfunction

  virtual function string get_type_name();
    return "test_invalid_cfg";
  endfunction

  virtual task setup_cfg();
    cfg.set_local_defaults(8'd2);
    cfg.enable_invalid_cfg();
  endtask

  virtual task run_body();
    invalid_cfg_seq seq;
    seq = new("invalid_cfg_seq");
    seq.num_txn = 1;
    seq.verbose  = verbose;
    seq.start(gen, cfg);
    wait_tx_idle();
    check_drop_cnt("after_invalid_cfg");
  endtask
endclass