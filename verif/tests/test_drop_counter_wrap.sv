// Drop counter wrap test 
// Covers: CNT_05

class test_drop_counter_wrap extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_drop_counter_wrap";
  endfunction

  virtual task setup_cfg();
    cfg.set_local_defaults(8'd1);
    cfg.enable_invalid_cfg();
  endtask

  virtual task run_body();
    bird_packet pkt;

    // Generate 65535 drops to fill the 16-bit counter to 0xFFFF
    for (int unsigned i = 0; i < 65535; i++) begin
      pkt = build_invalid_packet(cfg, BIRD_DROP_REASON_SEQ_ZERO, '{8'hFF});
      send_packet(pkt);
    end
    wait_tx_idle(64);
    check_drop_cnt("cnt_at_ffff");

    // One more drop should wrap counter to 0x0000
    pkt = build_invalid_packet(cfg, BIRD_DROP_REASON_SEQ_ZERO, '{8'hFF});
    send_packet(pkt);
    wait_tx_idle(64);
    check_drop_cnt("cnt_wrap");
  endtask
endclass