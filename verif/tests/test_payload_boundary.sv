// Payload boundary test
// Covers: CFG_03, CFG_04 (local and remote payload length limits)

class test_payload_boundary extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    checkpoint_name = "test_payload_boundary";
  endfunction

  virtual function string get_type_name();
    return "test_payload_boundary";
  endfunction

  virtual task setup_cfg();
    cfg.set_defaults();
  endtask

  virtual task run_body();
    payload_boundary_seq seq;
    seq = new("payload_boundary_seq");
    seq.num_txn = 1;
    seq.verbose  = verbose;
    seq.start(gen, cfg);
    wait_tx_idle();
    check_drop_cnt("after_payload_boundary");
  endtask
endclass