// ============================================================
// Local backpressure — PROT_04
// ============================================================

class test_local_backpressure extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "test_local_backpressure";
  endfunction

  virtual function string get_type_name();
    return "test_local_backpressure";
  endfunction

  virtual task setup_cfg();
    cfg.set_local_defaults(8'd2);
  endtask

  virtual task run_body();
    bird_packet     pkt;
    byte unsigned   exp_bytes[$];
    byte unsigned   got_bytes[$];
    bit             saw_hs;

    begin_manual_drive();
    begin_protocol_check();

    scenario_begin("PROT_04 local data stable under local_rdy backpressure");
    set_local_rdy(1'b0);
    pkt = build_local_packet(cfg, '{8'h55, 8'h66});
    sample_stimulus_cov(pkt);
    calc_local_exp_bytes(pkt, exp_bytes);
    send_local_with_cfg_on_first_only(
      pkt.payload, pkt.cfg_word, policy_to_cfg_word(cfg));
    check_stable_local_during_stall(12, "PROT_04");
    saw_local_handshake(8, saw_hs);
    if (saw_hs)
      $fatal(1, "[%s] PROT_04: local handshake before local_rdy release", get_type_name());
    fork
      collect_local_handshakes(got_bytes, exp_bytes.size());
      begin
        repeat (2) @(vif.mon_cb);
        set_local_rdy(1'b1);
      end
    join
    check_collected_bytes(exp_bytes, got_bytes, "PROT_04");
    check_drop_cnt("PROT_04_after_local_backpressure");
    end_protocol_check();
    if (verbose)
      $display("[%s] PASS PROT_04", get_type_name());
  endtask
endclass
