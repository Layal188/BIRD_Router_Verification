// Drop counter test 
// Covers: CNT_01, CNT_02, CNT_03

class test_drop_counter extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    checkpoint_name = "test_drop_counter";
  endfunction

  virtual function string get_type_name();
    return "test_drop_counter";
  endfunction

  virtual task setup_cfg();
    cfg.set_local_defaults(8'd2);
    cfg.enable_invalid_cfg();
  endtask

  virtual task run_body();
    invalid_cfg_seq       seq;
    bird_send_local_seq   valid_seq;

    seq = new("drop_counter_seq");
    seq.num_txn = 3;
    seq.verbose  = verbose;
    seq.start(gen, cfg);
    wait_tx_idle();
    check_drop_cnt("cnt_multiple_drops");

    // Send a valid local packet, should not increment drop_cnt
    valid_seq = new("valid_after_drops");
    valid_seq.num_txn      = 1;
    valid_seq.use_directed   = 1'b1;
    valid_seq.directed_payload = '{8'hAA, 8'hBB};
    valid_seq.verbose        = verbose;
    valid_seq.start(gen, cfg);
    wait_tx_idle();
    check_drop_cnt("cnt_valid_no_increment");
  endtask
endclass