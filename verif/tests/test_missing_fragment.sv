// Missing fragment test
// Covers: DROP_07/08/09

class test_missing_fragment extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    checkpoint_name = "test_missing_fragment";
  endfunction

  virtual function string get_type_name();
    return "test_missing_fragment";
  endfunction

  virtual task setup_cfg();
    cfg.set_remote_defaults();
    cfg.enable_invalid_cfg();
  endtask

  virtual task run_body();
    missing_fragment_seq seq;
    seq = new("missing_fragment_seq");
    seq.num_txn = 1;
    seq.verbose  = verbose;
    seq.start(gen, cfg);
    wait_tx_idle();
    check_drop_cnt("after_missing_fragment");
  endtask
endclass