// ============================================================
// Input stability — in_rdy stable; data_in/cfg stable per transfer
// ============================================================

class test_input_stability extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "test_input_stability";
  endfunction

  virtual function string get_type_name();
    return "test_input_stability";
  endfunction

  virtual task setup_cfg();
    cfg.set_local_defaults(8'd1);
  endtask

  virtual task run_body();
    bird_packet pkt;

    begin_manual_drive();

    scenario_begin("in_rdy stable while valid bytes are presented");
    pkt = build_local_packet(cfg, '{8'h77});
    fork
      begin
        check_in_rdy_always_one(80, "input_stability");
      end
      begin
        expect_pkt_scoreboard_only(pkt);
        send_local_with_cfg_on_first_only(
          pkt.payload, pkt.cfg_word, policy_to_cfg_word(cfg));
        wait_tx_idle();
      end
    join
    check_drop_cnt("after_input_stability");
    if (verbose)
      $display("[%s] PASS input stability", get_type_name());
  endtask
endclass
