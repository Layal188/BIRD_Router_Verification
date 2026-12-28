// CRC_02, CRC_03, CRC_04 — remote CRC regeneration

class bird_test_07_remote_crc extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "test_remote_crc";
  endfunction

  virtual function string get_type_name();
    return "test_remote_crc";
  endfunction

  virtual task setup_cfg();
    cfg.set_remote_defaults(5'd1, 5'd1, 8'd2);
    cfg.frag_num_min = 5'd1;
    cfg.frag_num_max = 5'd31;
  endtask

  virtual task run_body();
    bird_remote_frag_info frags[$];

    // CRC_02 — single fragment CRC regenerated on output
    scenario_begin("CRC_02 single fragment");
    frags.delete();
    frags.push_back(make_remote_frag(1, 1, '{8'h12, 8'h34}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("crc02");

    // CRC_03 — multi-fragment merged CRC (same SEQ_NUM, frag 1 then 2)
    scenario_reset();
    scenario_begin("CRC_03 multi-fragment");
    frags.delete();
    frags.push_back(make_remote_frag(1, 1, '{8'hDE, 8'hAD}));
    frags.push_back(make_remote_frag(1, 2, '{8'hBE, 8'hEF}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("crc03");

    // CRC_04 — different payloads => different merged CRC words
    scenario_reset();
    scenario_begin("CRC_04 different payloads");
    frags.delete();
    frags.push_back(make_remote_frag(1, 1, '{8'h01, 8'h02}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("crc04_pkt_a");

    scenario_reset();
    frags.delete();
    frags.push_back(make_remote_frag(1, 1, '{8'hFE, 8'hDC}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("crc04_pkt_b");
  endtask
endclass
