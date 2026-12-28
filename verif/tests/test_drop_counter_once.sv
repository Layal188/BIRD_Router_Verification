// Drop counter once test 
// Covers: CNT_04

class test_drop_counter_once extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_drop_counter_once";
  endfunction

  virtual task setup_cfg();
    cfg.set_remote_defaults();
    cfg.enable_invalid_cfg();
  endtask

  virtual task run_body();
    missing_fragment_seq seq;
    seq = new("drop_counter_once_seq");
    seq.num_txn = 1;
    seq.verbose  = verbose;
    seq.start(gen, cfg);
    wait_tx_idle();
    check_drop_cnt("cnt_multifrag_drop_once");
  endtask
endclass