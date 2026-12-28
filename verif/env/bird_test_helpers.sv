// ============================================================
// BIRD test helpers
// ============================================================

virtual class bird_test_helpers extends bird_test_base;

  string       checkpoint_name  = "unset";
  int unsigned settle_cycles    = 3;

  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual task run();
    reset_dut();
    super.run();
  endtask

  task reset_dut(input int unsigned pre_cycles  = 3,
                 input int unsigned post_cycles = 2);
    vif.rst_n = 1'b0;
    @(vif.drv_cb);
    vif.drv_cb.in_vld  <= 1'b0;
    vif.drv_cb.data_in <= 8'h00;
    vif.drv_cb.cfg     <= 32'h0;
    repeat (pre_cycles) @(vif.mon_cb);
    vif.rst_n = 1'b1;
    repeat (post_cycles) @(vif.mon_cb);
    if (verbose)
      $display("[%s] reset_dut done", get_type_name());
  endtask

  task wait_cycles(input int unsigned n);
    repeat (n) @(vif.mon_cb);
  endtask

  function void sample_stimulus_cov(input bird_packet pkt);
    if (pkt != null)
      env.sample_stimulus(pkt);
  endfunction

  task send_packet(input bird_packet pkt);
    if (verbose)
      $display("[%s] send_packet %s", get_type_name(), pkt.sprint());
    gen.transmit(pkt);
  endtask

  task wait_until_processed(input int unsigned n);
    env.wait_until_processed(n);
  endtask

  task wait_tx_idle(input int unsigned extra_cycles = 16);
    env.wait_tx_idle(extra_cycles);
  endtask

  task check_drop_cnt(input string cp_name = "");
    logic [15:0] actual_drop_cnt;
    string       cp;
    int unsigned attempt;
    bit          matched;

    cp = (cp_name.len() > 0) ? cp_name : checkpoint_name;
    matched = 1'b0;

    for (attempt = 0; attempt < 64; attempt++) begin
      repeat (settle_cycles) @(vif.mon_cb);
      actual_drop_cnt = vif.mon_cb.drop_cnt;
      if (actual_drop_cnt === env.agent.sb.exp_drop_cnt) begin
        matched = 1'b1;
        break;
      end
    end

    if (!matched) begin
      actual_drop_cnt = vif.mon_cb.drop_cnt;
      $display("[%s] DROP_CNT MISMATCH at checkpoint '%s'", get_type_name(), cp);
      $display("  expected_drop_cnt = %0d", env.agent.sb.exp_drop_cnt);
      $display("  actual_drop_cnt   = %0d", actual_drop_cnt);
      $fatal(1, "[%s] drop_cnt mismatch at '%s'", get_type_name(), cp);
    end else if (verbose) begin
      $display("[%s] OK drop_cnt=%0d at '%s'", get_type_name(), actual_drop_cnt, cp);
    end
  endtask

  task expect_drop(input string cp_name = "");
    check_drop_cnt(cp_name);
  endtask

  function bird_remote_frag_info make_remote_frag(
    input int unsigned packet_seq,
    input int unsigned frag_pos,
    input byte unsigned payload[$]
  );
    bird_remote_frag_info info = new();
    info.seq_num  = packet_seq[4:0];
    info.frag_num = frag_pos[4:0];
    info.payload  = payload;
    return info;
  endfunction

  task send_remote_frags(bird_remote_frag_info frags[$]);
    bird_send_remote_seq seq;
    seq = new("remote_frags");
    seq.use_directed = 1'b1;
    seq.verbose      = verbose;
    seq.frags        = frags;
    seq.start(gen, cfg);
  endtask

  task scenario_begin(input string label);
    if (verbose)
      $display("\n[%s] === %s ===", get_type_name(), label);
  endtask

  task scenario_reset();
    reset_dut();
    env.agent.sb.reset_predictor();
    set_local_rdy(1'b1);
    set_remote_rdy(1'b1);
  endtask

  task check_no_remote_output(input string cp_name = "");
    if (env.agent.sb.stats.remote_words_checked != 0 ||
        env.agent.sb.exp_remote_q.size() != 0) begin
      $fatal(1, "[%s] unexpected remote output at '%s'", get_type_name(), cp_name);
    end else if (verbose) begin
      $display("[%s] OK no remote output at '%s'", get_type_name(), cp_name);
    end
  endtask

  function void print_merged_payload(input string tag, input byte unsigned merged[$]);
    $write("[%s] merged payload (%0d bytes):", tag, merged.size());
    foreach (merged[i]) $write(" %02h", merged[i]);
    $display("");
  endfunction

  // Protocol / handshake / sampling helpers 

  task set_local_rdy(input bit rdy);
    vif.local_rdy = rdy;
  endtask

  task set_remote_rdy(input bit rdy);
    vif.remote_rdy = rdy;
  endtask

  task expect_pkt_scoreboard_only(input bird_packet pkt);
    env.agent.mb_chk.put(pkt);
  endtask

  // Stop packet driver so manual drv_cb stimulus does not fight bird_driver.run().
  task begin_manual_drive();
    env.agent.drv.stop();
    repeat (2) @(vif.drv_cb);
    vif.drv_cb.in_vld  <= 1'b0;
    vif.drv_cb.data_in <= 8'h00;
  endtask

  // Protocol tests sample the bus directly; skip scoreboard byte/word matching.
  task begin_protocol_check();
    env.agent.sb.set_ignore_obs(1'b1);
    env.agent.sb.reset_predictor();
  endtask

  task end_protocol_check();
    bird_packet pkt;
    bird_obs    obs;
    while (env.agent.mb_act.try_get(obs)) ;
    while (env.agent.mb_chk.try_get(pkt)) ;
    env.agent.sb.reset_predictor();
    env.agent.sb.set_ignore_obs(1'b0);
  endtask

  task saw_local_handshake(input int unsigned cycles, output bit saw);
    saw = 1'b0;
    repeat (cycles) begin
      @(vif.mon_cb);
      if (vif.mon_cb.local_vld && vif.mon_cb.local_rdy) begin
        saw = 1'b1;
        return;
      end
    end
  endtask

  task saw_remote_handshake(input int unsigned cycles, output bit saw);
    saw = 1'b0;
    repeat (cycles) begin
      @(vif.mon_cb);
      if (vif.mon_cb.remote_vld && vif.mon_cb.remote_rdy) begin
        saw = 1'b1;
        return;
      end
    end
  endtask

  task collect_input_handshakes(ref byte unsigned got[$], input int unsigned n);
    got.delete();
    while (got.size() < n) begin
      @(vif.mon_cb);
      if (vif.mon_cb.in_vld && vif.mon_cb.in_rdy)
        got.push_back(vif.mon_cb.data_in);
    end
  endtask

  // Skip consecutive duplicate bytes on handshakes: bird.sv drives data_local
  // with blocking assigns, so the same byte can appear on back-to-back cycles.
  task collect_local_handshakes(ref byte unsigned got[$], input int unsigned n);
    byte unsigned b;
    got.delete();
    while (got.size() < n) begin
      @(vif.mon_cb);
      if (vif.mon_cb.local_vld && vif.mon_cb.local_rdy) begin
        b = vif.mon_cb.data_local;
        if (got.size() > 0 && b === got[got.size()-1])
          continue;
        got.push_back(b);
      end
    end
  endtask

  task collect_remote_handshakes(ref logic [31:0] got[$], input int unsigned n);
    got.delete();
    while (got.size() < n) begin
      @(vif.mon_cb);
      if (vif.mon_cb.remote_vld && vif.mon_cb.remote_rdy)
        got.push_back(vif.mon_cb.data_remote);
    end
  endtask

  task check_collected_bytes(input byte unsigned exp[$], input byte unsigned got[$],
                             input string tag = "");
    if (got.size() != exp.size())
      $fatal(1, "[%s] %s byte count exp=%0d got=%0d",
             get_type_name(), tag, exp.size(), got.size());
    foreach (exp[i]) begin
      if (got[i] !== exp[i])
        $fatal(1, "[%s] %s byte[%0d] exp=%02h got=%02h",
               get_type_name(), tag, i, exp[i], got[i]);
    end
    if (verbose)
      $display("[%s] OK %s collected %0d local bytes", get_type_name(), tag, got.size());
  endtask

  task drive_cfg_between_bytes(input logic [31:0] cfg_word);
    @(vif.drv_cb);
    vif.drv_cb.cfg <= cfg_word;
  endtask

  task send_byte_data_only(input logic [7:0] b);
    @(vif.drv_cb);
    vif.drv_cb.in_vld  <= 1'b1;
    vif.drv_cb.data_in <= b;
    @(vif.drv_cb);
    vif.drv_cb.in_vld  <= 1'b0;
    vif.drv_cb.data_in <= 8'h00;
  endtask

  task send_byte_with_cfg(input logic [7:0] b, input logic [31:0] cfg_word);
    @(vif.drv_cb);
    vif.drv_cb.in_vld  <= 1'b1;
    vif.drv_cb.data_in <= b;
    vif.drv_cb.cfg     <= cfg_word;
    @(vif.drv_cb);
    vif.drv_cb.in_vld  <= 1'b0;
    vif.drv_cb.data_in <= 8'h00;
  endtask

  task send_local_with_cfg_on_first_only(
    input byte unsigned payload[$],
    input logic [31:0]  first_cfg,
    input logic [31:0]  later_cfg
  );
    logic [15:0] crc;
    if (payload.size() == 0) return;
    crc = crc16_ccitt_bytes(payload);
    send_byte_with_cfg(payload[0], first_cfg);
    for (int i = 1; i < payload.size(); i++) begin
      drive_cfg_between_bytes(later_cfg);
      drive_cfg_between_bytes(first_cfg);
      send_byte_data_only(payload[i]);
    end
    drive_cfg_between_bytes(later_cfg);
    drive_cfg_between_bytes(first_cfg);
    send_byte_data_only(crc[15:8]);
    drive_cfg_between_bytes(later_cfg);
    drive_cfg_between_bytes(first_cfg);
    send_byte_data_only(crc[7:0]);
  endtask

  task send_local_spoof_crc_cfg(
    input byte unsigned payload[$],
    input logic [31:0]  first_cfg,
    input logic [15:0]  crc,
    input logic [31:0]  crc_cfg
  );
    if (payload.size() == 0) return;
    send_byte_with_cfg(payload[0], first_cfg);
    for (int i = 1; i < payload.size(); i++)
      send_byte_data_only(payload[i]);
    drive_cfg_between_bytes(crc_cfg);
    drive_cfg_between_bytes(first_cfg);
    send_byte_data_only(crc[15:8]);
    drive_cfg_between_bytes(crc_cfg);
    drive_cfg_between_bytes(first_cfg);
    send_byte_data_only(crc[7:0]);
  endtask

  task wait_local_bytes_checked(input int unsigned n);
    wait (env.agent.sb.stats.local_bytes_checked >= n);
    repeat (4) @(vif.mon_cb);
  endtask

  function automatic logic [31:0] policy_to_cfg_word(input bird_cfg policy);
    return pack_bird_cfg(
      policy.traffic_type,
      policy.seq_num_min,
      policy.frag_num_min,
      policy.payload_len_min
    );
  endfunction

  task wait_local_vld();
    do @(vif.mon_cb); while (!vif.mon_cb.local_vld);
  endtask

  task wait_remote_vld();
    do @(vif.mon_cb); while (!vif.mon_cb.remote_vld);
  endtask

  task check_in_rdy_always_one(input int unsigned cycles, input string tag = "PROT_01");
    repeat (cycles) begin
      @(vif.mon_cb);
      if (vif.mon_cb.in_rdy !== 1'b1)
        $fatal(1, "[%s] %s: in_rdy not 1 at time %0t", get_type_name(), tag, $time);
    end
    if (verbose)
      $display("[%s] OK %s: in_rdy stayed 1 for %0d cycles", get_type_name(), tag, cycles);
  endtask

  task check_outputs_idle(input string tag = "PROT_03");
    @(vif.mon_cb);
    if (vif.mon_cb.local_vld || vif.mon_cb.remote_vld)
      $fatal(1, "[%s] %s: output valid asserted while idle", get_type_name(), tag);
    if (verbose)
      $display("[%s] OK %s: local_vld and remote_vld deasserted", get_type_name(), tag);
  endtask

  task check_stable_local_during_stall(input int unsigned stall_cycles, input string tag = "PROT_04");
    logic [7:0] saved;
    wait_local_vld();
    @(vif.mon_cb);
    if (!(vif.mon_cb.local_vld && !vif.mon_cb.local_rdy))
      $fatal(1, "[%s] %s: expected local_vld && !local_rdy", get_type_name(), tag);
    saved = vif.mon_cb.data_local;
    repeat (stall_cycles) begin
      @(vif.mon_cb);
      if (vif.mon_cb.local_vld && vif.mon_cb.data_local !== saved)
        $fatal(1, "[%s] %s: data_local changed %02h -> %02h",
               get_type_name(), tag, saved, vif.mon_cb.data_local);
    end
    if (verbose)
      $display("[%s] OK %s: data_local stable at %02h", get_type_name(), tag, saved);
  endtask

  task check_stable_remote_during_stall(input int unsigned stall_cycles, input string tag = "PROT_05");
    logic [31:0] saved;
    wait_remote_vld();
    @(vif.mon_cb);
    if (!(vif.mon_cb.remote_vld && !vif.mon_cb.remote_rdy))
      $fatal(1, "[%s] %s: expected remote_vld && !remote_rdy", get_type_name(), tag);
    saved = vif.mon_cb.data_remote;
    repeat (stall_cycles) begin
      @(vif.mon_cb);
      if (vif.mon_cb.remote_vld && vif.mon_cb.data_remote !== saved)
        $fatal(1, "[%s] %s: data_remote changed %08h -> %08h",
               get_type_name(), tag, saved, vif.mon_cb.data_remote);
    end
    if (verbose)
      $display("[%s] OK %s: data_remote stable at %08h", get_type_name(), tag, saved);
  endtask

  task hold_input_stable(
    input logic [7:0]  data,
    input logic [31:0] cfg_word,
    input int unsigned hold_cycles,
    input string       tag = "input_stability"
  );
    logic [7:0]  last_data;
    logic [31:0] last_cfg;
    @(vif.drv_cb);
    vif.drv_cb.in_vld  <= 1'b1;
    vif.drv_cb.data_in <= data;
    vif.drv_cb.cfg     <= cfg_word;
    last_data = data;
    last_cfg  = cfg_word;
    repeat (hold_cycles) begin
      @(vif.mon_cb);
      if (vif.mon_cb.data_in !== last_data || vif.mon_cb.cfg !== last_cfg)
        $fatal(1, "[%s] %s: TB changed driven input while in_vld=1", get_type_name(), tag);
      if (vif.mon_cb.in_rdy !== 1'b1)
        $fatal(1, "[%s] %s: in_rdy deasserted while in_vld=1", get_type_name(), tag);
    end
    @(vif.drv_cb);
    vif.drv_cb.in_vld  <= 1'b0;
    vif.drv_cb.data_in <= 8'h00;
    if (verbose)
      $display("[%s] OK %s: held stable data=%02h cfg=%08h for %0d cycles",
               get_type_name(), tag, data, cfg_word, hold_cycles);
  endtask

endclass
