// ============================================================
// Remote backpressure — PROT_05
// ============================================================

class test_remote_backpressure extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "test_remote_backpressure";
  endfunction

  virtual function string get_type_name();
    return "test_remote_backpressure";
  endfunction

  virtual task setup_cfg();
    cfg.set_remote_defaults(5'd1, 5'd1, 8'd4);
  endtask

  virtual task run_body();
    bird_remote_frag_info frags[$];
    bit                   saw_hs;

    begin_protocol_check();

    scenario_begin("PROT_05 remote data stable under remote_rdy backpressure");
    set_remote_rdy(1'b0);
    frags.push_back(make_remote_frag(1, 1, '{8'hDE, 8'hAD, 8'hBE, 8'hEF}));
    begin
      bird_packet cov_pkt = build_remote_fragment(cfg, 5'd1, 5'd1, '{8'hDE, 8'hAD, 8'hBE, 8'hEF});
      sample_stimulus_cov(cov_pkt);
    end
    send_remote_frags(frags);
    check_stable_remote_during_stall(12, "PROT_05");
    saw_remote_handshake(8, saw_hs);
    if (saw_hs)
      $fatal(1, "[%s] PROT_05: remote handshake before remote_rdy release", get_type_name());
    set_remote_rdy(1'b1);
    begin
      logic [31:0] remote_words[$];
      collect_remote_handshakes(remote_words, 2);
      if (verbose)
        $display("[%s] PROT_05: collected %0d remote words", get_type_name(), remote_words.size());
    end
    wait_tx_idle();
    check_drop_cnt("PROT_05_after_remote_backpressure");
    end_protocol_check();
    if (verbose)
      $display("[%s] PASS PROT_05", get_type_name());
  endtask
endclass
