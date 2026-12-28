// ============================================================
// Sampling — SMP_01, SMP_02
// ============================================================

class test_cfg_sampling extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "test_cfg_sampling";
  endfunction

  virtual function string get_type_name();
    return "test_cfg_sampling";
  endfunction

  virtual task setup_cfg();
    cfg.set_local_defaults(8'd2);
  endtask

  virtual task run_body();
    bird_packet pkt;
    logic [31:0] spoof_cfg;

    begin_manual_drive();
    spoof_cfg = make_invalid_cfg(8'd2);

    scenario_begin("SMP_01 cfg latched on first payload byte only");
    pkt = build_local_packet(cfg, '{8'hCA, 8'hFE});
    expect_pkt_scoreboard_only(pkt);
    send_local_with_cfg_on_first_only(pkt.payload, pkt.cfg_word, spoof_cfg);
    set_local_rdy(1'b1);
    wait_tx_idle();
    wait_local_bytes_checked(4);
    check_drop_cnt("SMP_01_after_cfg_latch");
    if (verbose)
      $display("[%s] PASS SMP_01", get_type_name());

    scenario_reset();
    setup_cfg();
    env.program_cfg(cfg);

    scenario_begin("SMP_02 invalid cfg on CRC bytes does not re-route packet");
    pkt = build_local_packet(cfg, '{8'h12, 8'h34});
    expect_pkt_scoreboard_only(pkt);
    send_local_spoof_crc_cfg(pkt.payload, pkt.cfg_word, pkt.crc, spoof_cfg);
    wait_tx_idle();
    wait_local_bytes_checked(4);
    check_drop_cnt("SMP_02_after_crc_cfg_spoof");
    if (verbose)
      $display("[%s] PASS SMP_02", get_type_name());
  endtask
endclass
