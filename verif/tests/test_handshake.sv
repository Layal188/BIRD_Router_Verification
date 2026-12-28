// ============================================================
// Protocol handshakes — PROT_01, PROT_02, PROT_03, PROT_06, PROT_07
// ============================================================

class test_handshake extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "test_handshake";
  endfunction

  virtual function string get_type_name();
    return "test_handshake";
  endfunction

  virtual task setup_cfg();
    cfg.set_local_defaults(8'd1);
  endtask

  virtual task run_body();
    bird_packet           local_pkt;
    bird_remote_frag_info frags[$];
    bit                   saw_hs;

    scenario_begin("PROT_03 outputs idle when queues are empty");
    check_outputs_idle("PROT_03");

    scenario_begin("PROT_01 input in_rdy always asserted");
    fork
      begin
        check_in_rdy_always_one(80, "PROT_01");
      end
      begin
        bird_send_local_seq seq;
        seq = new("prot01_local");
        seq.use_directed       = 1'b1;
        seq.directed_payload   = '{8'hA5};
        seq.num_txn            = 1;
        seq.verbose            = verbose;
        seq.start(gen, cfg);
      end
    join
    wait_tx_idle();
    check_drop_cnt("PROT_01_after_local");

    scenario_reset();
    cfg.set_remote_defaults(5'd1, 5'd1, 8'd4);
    env.program_cfg(cfg);
    set_remote_rdy(1'b0);

    scenario_begin("PROT_07 remote transfer only when remote_vld && remote_rdy");
    begin_protocol_check();
    frags.delete();
    frags.push_back(make_remote_frag(1, 1, '{8'h11, 8'h22, 8'h33, 8'h44}));
    send_remote_frags(frags);
    saw_remote_handshake(8, saw_hs);
    if (saw_hs)
      $fatal(1, "[%s] PROT_07: remote handshake before remote_rdy release", get_type_name());
    set_remote_rdy(1'b1);
    begin
      logic [31:0] remote_words[$];
      collect_remote_handshakes(remote_words, 2);
      if (verbose)
        $display("[%s] PROT_07: collected %0d remote words", get_type_name(), remote_words.size());
    end
    wait_tx_idle();
    check_drop_cnt("PROT_07_after_remote_handshake");
    end_protocol_check();
    if (verbose)
      $display("[%s] PASS PROT_07", get_type_name());

    scenario_reset();
    setup_cfg();
    env.program_cfg(cfg);
    begin_manual_drive();
    begin_protocol_check();

    scenario_begin("PROT_02 input transfer only when in_vld && in_rdy");
    local_pkt = build_local_packet(cfg, '{8'h5A});
    begin
      byte unsigned exp_bytes[$];
      byte unsigned got_bytes[$];
      calc_local_exp_bytes(local_pkt, exp_bytes);
      fork
        collect_input_handshakes(got_bytes, exp_bytes.size());
        begin
          send_byte_with_cfg(local_pkt.payload[0], local_pkt.cfg_word);
          send_byte_data_only(local_pkt.crc[15:8]);
          send_byte_data_only(local_pkt.crc[7:0]);
        end
      join
      check_collected_bytes(exp_bytes, got_bytes, "PROT_02");
    end
    wait_tx_idle();
    if (verbose)
      $display("[%s] PASS PROT_02", get_type_name());

    scenario_reset();
    setup_cfg();
    env.program_cfg(cfg);
    begin_protocol_check();

    scenario_begin("PROT_06 local transfer only when local_vld && local_rdy");
    local_pkt = build_local_packet(cfg, '{8'h3C});
    set_local_rdy(1'b0);
    send_local_with_cfg_on_first_only(
      local_pkt.payload, local_pkt.cfg_word, policy_to_cfg_word(cfg));
    saw_local_handshake(8, saw_hs);
    if (saw_hs)
      $fatal(1, "[%s] PROT_06: local handshake before local_rdy release", get_type_name());
    begin
      byte unsigned exp_bytes[$];
      byte unsigned got_bytes[$];
      calc_local_exp_bytes(local_pkt, exp_bytes);
      fork
        collect_local_handshakes(got_bytes, exp_bytes.size());
        begin
          repeat (2) @(vif.mon_cb);
          set_local_rdy(1'b1);
        end
      join
      check_collected_bytes(exp_bytes, got_bytes, "PROT_06");
    end
    end_protocol_check();
    if (verbose)
      $display("[%s] PASS PROT_06", get_type_name());
  endtask
endclass
