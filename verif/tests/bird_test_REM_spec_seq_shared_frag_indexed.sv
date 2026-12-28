// REM_SPEC_SEQ_SHARED_FRAG_INDEXED_TEST
// Spec-correct remote reassembly: same SEQ_NUM, FRAG_NUM = fragment position.

class bird_test_REM_spec_seq_shared_frag_indexed extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "REM_SPEC_SEQ_SHARED_FRAG_INDEXED_TEST";
  endfunction

  virtual function string get_type_name();
    return "REM_SPEC_SEQ_SHARED_FRAG_INDEXED_TEST";
  endfunction

  virtual task setup_cfg();
    cfg.set_defaults();
    cfg.traffic_type    = 1'b1;
    cfg.seq_num_min     = 5'd5;
    cfg.seq_num_max     = 5'd5;
    cfg.frag_num_min    = 5'd1;
    cfg.frag_num_max    = 5'd31;
    cfg.payload_len_min = 8'd2;
    cfg.payload_len_max = 8'd2;
  endtask

  virtual task run_body();
    bird_remote_frag_info frags[$];
    byte unsigned         exp_merged[$];

    $display("[%s] Stimulus: 3 fragments, SEQ_NUM=5, FRAG_NUM=1..3", get_type_name());
    frags.push_back(make_remote_frag(5, 1, '{8'h11, 8'h12}));
    frags.push_back(make_remote_frag(5, 2, '{8'h21, 8'h22}));
    frags.push_back(make_remote_frag(5, 3, '{8'h31, 8'h32}));

    foreach (frags[i])
      foreach (frags[i].payload[j])
        exp_merged.push_back(frags[i].payload[j]);
    print_merged_payload(get_type_name(), exp_merged);

    send_remote_frags(frags);
    wait_tx_idle();
  endtask

  virtual task run();
    reset_dut();
    $display("\n============================================================");
    $display("[%s] START at time=%0t", get_type_name(), $time);
    $display("============================================================");

    env.agent.sb.verbose = verbose;
    setup_cfg();
    env.program_cfg(cfg);

    fork
      env.run();
      begin
        run_body();
        env.stop();
      end
    join

    if (env.agent.sb.errors == 0) begin
      $display("[%s] RESULT: PASS — remote reassembly matches BIRD_spec", get_type_name());
    end else begin
      $display("[bird_scoreboard] FAIL: remote reassembly does not match BIRD_spec.");
      $display("[bird_scoreboard] Spec requires same SEQ_NUM for all fragments and FRAG_NUM as fragment position.");
      $display("[%s] RESULT: FAIL — scoreboard errors=%0d", get_type_name(),
               env.agent.sb.errors);
    end
    $display("============================================================\n");
  endtask
endclass
