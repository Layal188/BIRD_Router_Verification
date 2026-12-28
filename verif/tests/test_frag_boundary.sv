// Frag boundary test
// Covers: CFG_05, CFG_06

class test_frag_boundary extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    checkpoint_name = "test_frag_boundary";
  endfunction

  virtual function string get_type_name();
    return "test_frag_boundary";
  endfunction

  virtual task setup_cfg();
    cfg.set_remote_defaults();
  endtask

  virtual task run_body();
    frag_boundary_seq seq;
    seq = new("frag_boundary_seq");
    seq.num_txn = 1;
    seq.verbose  = verbose;
    seq.start(gen, cfg);
    wait_tx_idle();
    check_drop_cnt("after_frag_boundary");
  endtask
endclass