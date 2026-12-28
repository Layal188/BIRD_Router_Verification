// REM_02..REM_05, REM_07, REM_08 — multi-fragment reassembly (BIRD_spec §7)

class bird_test_04_remote_reassembly extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "test_remote_reassembly";
  endfunction

  virtual function string get_type_name();
    return "test_remote_reassembly";
  endfunction

  virtual task setup_cfg();
    cfg.set_remote_defaults(5'd1, 5'd1, 8'd2);
    cfg.frag_num_min = 5'd1;
    cfg.frag_num_max = 5'd31;
  endtask

  virtual task run_body();
    bird_remote_frag_info frags[$];

    // REM_02 — two fragments in order (seq=1, frag=1 then frag=2)
    scenario_begin("REM_02 two fragments ordered");
    frags.delete();
    frags.push_back(make_remote_frag(1, 1, '{8'hA1, 8'hA2}));
    frags.push_back(make_remote_frag(1, 2, '{8'hB1, 8'hB2}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("rem02");

    // REM_03 — two fragments reversed
    scenario_reset();
    scenario_begin("REM_03 two fragments reversed");
    frags.delete();
    frags.push_back(make_remote_frag(1, 2, '{8'hC1, 8'hC2}));
    frags.push_back(make_remote_frag(1, 1, '{8'hD1, 8'hD2}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("rem03");

    // REM_04 — three fragments random order
    scenario_reset();
    scenario_begin("REM_04 three fragments random order");
    frags.delete();
    frags.push_back(make_remote_frag(1, 3, '{8'hE1, 8'hE2}));
    frags.push_back(make_remote_frag(1, 1, '{8'hF1, 8'hF2}));
    frags.push_back(make_remote_frag(1, 2, '{8'h01, 8'h02}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("rem04");

    // REM_05 — four fragments random order
    scenario_reset();
    scenario_begin("REM_05 four fragments random order");
    frags.delete();
    frags.push_back(make_remote_frag(1, 4, '{8'h11, 8'h12}));
    frags.push_back(make_remote_frag(1, 2, '{8'h21, 8'h22}));
    frags.push_back(make_remote_frag(1, 1, '{8'h31, 8'h32}));
    frags.push_back(make_remote_frag(1, 3, '{8'h41, 8'h42}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("rem05");

    // REM_07 — fragments indexed by FRAG_NUM (out-of-order)
    scenario_reset();
    scenario_begin("REM_07 fragments indexed by FRAG_NUM");
    frags.delete();
    frags.push_back(make_remote_frag(1, 2, '{8'h55}));
    frags.push_back(make_remote_frag(1, 3, '{8'h66}));
    frags.push_back(make_remote_frag(1, 1, '{8'h77}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("rem07");

    // REM_08 — payload concatenation (distinct bytes per fragment)
    scenario_reset();
    scenario_begin("REM_08 payload concatenation");
    frags.delete();
    frags.push_back(make_remote_frag(1, 1, '{8'h10}));
    frags.push_back(make_remote_frag(1, 2, '{8'h20}));
    frags.push_back(make_remote_frag(1, 3, '{8'h30}));
    send_remote_frags(frags);
    wait_tx_idle();
    check_drop_cnt("rem08");
  endtask
endclass
