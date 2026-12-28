// ============================================================
// BIRD scoreboard
// ============================================================

class bird_scoreboard;

  virtual bird_if.TB    vif;
  mailbox #(bird_packet) mb_exp;
  mailbox #(bird_obs)    mb_act;

  bird_cfg cfg;
  bit      verbose;
  bit      stop_req;
  bit      ignore_obs;

  // Expected vs actual drop counter.
  logic [15:0] exp_drop_cnt;
  logic [15:0] act_drop_cnt;

  byte unsigned    exp_local_q[$];
  logic [31:0]     exp_remote_q[$];

  bit          remote_active;
  int unsigned active_seq;
  int unsigned active_max_frag;
  bit          frag_seen[1:31];
  byte unsigned frag_payload[1:31][$];

  int unsigned errors;
  int unsigned processed;

  typedef struct {
    int unsigned packets_received;
    int unsigned packets_checked;
    int unsigned local_packets;
    int unsigned remote_packets;
    int unsigned packets_dropped;
    int unsigned local_bytes_checked;
    int unsigned remote_words_checked;
    int unsigned unexpected_output;
    int unsigned drop_cnt_mismatches;
    int unsigned data_mismatches;
  } bird_sb_stats_t;

  bird_sb_stats_t stats;

  function new(mailbox #(bird_packet) mb_exp_i,
               mailbox #(bird_obs)    mb_act_i,
               virtual bird_if.TB     vif_i);
    mb_exp = mb_exp_i;
    mb_act = mb_act_i;
    vif    = vif_i;
    cfg    = null;
    verbose  = 0;
    stop_req   = 0;
    ignore_obs = 0;
    errors     = 0;
    processed  = 0;
    exp_drop_cnt = 16'd0;
    act_drop_cnt = 16'd0;
    clear_remote_state();
    reset_stats();
  endfunction

  function void reset_stats();
    stats.packets_received     = 0;
    stats.packets_checked      = 0;
    stats.local_packets        = 0;
    stats.remote_packets       = 0;
    stats.packets_dropped      = 0;
    stats.local_bytes_checked  = 0;
    stats.remote_words_checked = 0;
    stats.unexpected_output    = 0;
    stats.drop_cnt_mismatches  = 0;
    stats.data_mismatches      = 0;
  endfunction

  function void stop();
    stop_req = 1'b1;
  endfunction

  function void reset_stop();
    stop_req = 1'b0;
  endfunction

  task run();
    reset_stop();
    fork
      consume_expected();
      consume_observations();
    join
  endtask

  
  
  task consume_expected();
    bird_packet pkt;
    while (!stop_req) begin
      if (mb_exp.try_get(pkt))
        process_expected(pkt);
      else
        #1ns;
    end
    while (mb_exp.try_get(pkt))
      process_expected(pkt);
    try_complete_remote_packet();
  endtask

  
  function void set_ignore_obs(input bit v);
    ignore_obs = v;
  endfunction

  task consume_observations();
    while (!stop_req) begin
      bird_obs obs;
      if (mb_act.try_get(obs)) begin
        if (!ignore_obs)
          check_observation(obs);
      end else
        #1ns;
    end
  endtask


 
  function void process_expected(input bird_packet pkt);
    stats.packets_received++;

    if (verbose)
      $display("[bird_scoreboard] EXPECT %s", pkt.sprint());

    if (bird_cfg_invalid(pkt.cfg_word)) begin
      expect_packet_drop(pkt, "invalid cfg");
      return;
    end

    if (pkt.traffic_type == 1'b0)
      expect_local_packet(pkt);
    else
      expect_remote_fragment(pkt);
  endfunction

  function void expect_packet_drop(input bird_packet pkt, input string reason);
    inc_exp_drop();
    processed++;
    stats.packets_checked++;
    if (verbose)
      $display("[bird_scoreboard] predict DROP (%s) %s", reason, pkt.sprint());
  endfunction

  function void expect_local_packet(input bird_packet pkt);
    byte unsigned exp_bytes[$];
    calc_local_exp_bytes(pkt, exp_bytes);
    foreach (exp_bytes[i])
      exp_local_q.push_back(exp_bytes[i]);
    stats.local_packets++;
    if (verbose)
      $display("[bird_scoreboard] queued %0d local bytes", exp_bytes.size());
  endfunction

  function void expect_remote_fragment(input bird_packet pkt);
    int unsigned pkt_seq  = pkt.seq_num;
    int unsigned frag_pos = pkt.frag_num;

    if (!remote_active) begin
      start_remote_packet(pkt_seq);
      store_remote_fragment(frag_pos, pkt.payload);
      update_active_max_frag(frag_pos);
      try_complete_remote_packet();
      return;
    end

    if (pkt_seq != active_seq) begin
      if (frag_pos == 1) begin
        drop_remote_accumulated("frag_num==1 with new seq while packet incomplete");
        start_remote_packet(pkt_seq);
        store_remote_fragment(frag_pos, pkt.payload);
        update_active_max_frag(frag_pos);
        try_complete_remote_packet();
      end else begin
        expect_packet_drop(pkt, "mismatched seq_num");
      end
      return;
    end

    store_remote_fragment(frag_pos, pkt.payload);
    update_active_max_frag(frag_pos);
    try_complete_remote_packet();
  endfunction

  function void start_remote_packet(input int unsigned pkt_seq);
    clear_remote_state();
    remote_active   = 1'b1;
    active_seq      = pkt_seq;
    active_max_frag = 0;
  endfunction

  function void update_active_max_frag(input int unsigned frag_pos);
    if (frag_pos > active_max_frag)
      active_max_frag = frag_pos;
  endfunction

  function void store_remote_fragment(input int unsigned frag_idx, input byte unsigned payload[$]);
    frag_seen[frag_idx] = 1'b1;
    frag_payload[frag_idx].delete();
    foreach (payload[i])
      frag_payload[frag_idx].push_back(payload[i]);
  endfunction

  function void reset_predictor();
    clear_remote_state();
    exp_local_q.delete();
    exp_remote_q.delete();
    exp_drop_cnt = 16'd0;
    act_drop_cnt = 16'd0;
    processed    = 0;
    errors       = 0;
    reset_stats();
  endfunction

  function void try_complete_remote_packet();
    if (!remote_active)
      return;
    if (!all_frags_ready(active_max_frag))
      return;
    queue_remote_merged_output();
  endfunction

  function bit all_frags_ready(input int unsigned n);
    if (n == 0)
      return 0;
    for (int f = 1; f <= n; f++)
      if (!frag_seen[f])
        return 0;
    return 1;
  endfunction

  function void queue_remote_merged_output();
    byte unsigned merged[$];
    logic [31:0] words[$];

    merged.delete();
    for (int f = 1; f <= active_max_frag; f++) begin
      if (!frag_seen[f]) begin
        drop_remote_accumulated("missing required fragment");
        return;
      end
      foreach (frag_payload[f][i])
        merged.push_back(frag_payload[f][i]);
    end

    calc_remote_exp_words(merged, words);
    foreach (words[i])
      exp_remote_q.push_back(words[i]);

    stats.remote_packets++;
    clear_remote_state();

    if (verbose)
      $display("[bird_scoreboard] queued %0d remote words (merged packet seq complete)",
               words.size());
  endfunction

  function void drop_remote_accumulated(input string reason);
    if (remote_active) begin
      inc_exp_drop();
      if (verbose)
        $display("[bird_scoreboard] predict DROP remote accumulation (%s)", reason);
    end
    clear_remote_state();
  endfunction

  function void clear_remote_state();
    remote_active   = 1'b0;
    active_seq      = 0;
    active_max_frag = 0;
    for (int f = 1; f <= 31; f++) begin
      frag_seen[f] = 0;
      frag_payload[f].delete();
    end
  endfunction

  function void inc_exp_drop();
    exp_drop_cnt = exp_drop_cnt + 16'd1;
    stats.packets_dropped++;
  endfunction


  // Observation checking
  
  function void check_observation(input bird_obs obs);
    unique case (obs.kind)
      BIRD_OBS_LOCAL_BYTE:  check_local_obs(obs);
      BIRD_OBS_REMOTE_WORD: check_remote_obs(obs);
      default: begin
        errors++;
        $display("[bird_scoreboard] ERROR unknown observation kind=%0d", obs.kind);
      end
    endcase
  endfunction

  function void verify_final_drop_cnt();
    act_drop_cnt = vif.mon_cb.drop_cnt;
    if (act_drop_cnt !== exp_drop_cnt) begin
      errors++;
      stats.drop_cnt_mismatches++;
      $display("[bird_scoreboard] ERROR final drop_cnt mismatch exp=%0d act=%0d",
               exp_drop_cnt, act_drop_cnt);
    end else if (verbose) begin
      $display("[bird_scoreboard] OK final drop_cnt=%0d", act_drop_cnt);
    end
  endfunction

  function void check_local_obs(input bird_obs obs);
    byte unsigned exp_byte;

    if (exp_local_q.size() == 0) begin
      report_unexpected_output(obs, "local byte");
      return;
    end

    exp_byte = exp_local_q.pop_front();
    stats.local_bytes_checked++;

    if (obs.local_byte !== exp_byte) begin
      errors++;
      stats.data_mismatches++;
      $display("[bird_scoreboard] ERROR local byte exp=%02h act=%02h (%s)",
               exp_byte, obs.local_byte, obs.sprint());
      return;
    end

    if (verbose)
      $display("[bird_scoreboard] OK local byte=%02h", obs.local_byte);

    if (exp_local_q.size() == 0) begin
      stats.packets_checked++;
      processed++;
      if (verbose)
        $display("[bird_scoreboard] PASS local packet");
    end
  endfunction

  function void check_remote_obs(input bird_obs obs);
    logic [31:0] exp_word;

    if (exp_remote_q.size() == 0) begin
      report_unexpected_output(obs, "remote word");
      return;
    end

    exp_word = exp_remote_q.pop_front();
    stats.remote_words_checked++;

    if (obs.remote_word !== exp_word) begin
      errors++;
      stats.data_mismatches++;
      $display("[bird_scoreboard] ERROR remote word exp=%08h act=%08h (%s)",
               exp_word, obs.remote_word, obs.sprint());
      return;
    end

    if (verbose)
      $display("[bird_scoreboard] OK remote word=%08h", obs.remote_word);

    if (exp_remote_q.size() == 0) begin
      stats.packets_checked++;
      processed++;
      if (verbose)
        $display("[bird_scoreboard] PASS remote packet");
    end
  endfunction

  function void report_unexpected_output(input bird_obs obs, input string kind);
    errors++;
    stats.unexpected_output++;
    $display("[bird_scoreboard] ERROR unexpected %s (%s)", kind, obs.sprint());
  endfunction

  function void report();
    verify_final_drop_cnt();

    if (exp_local_q.size() != 0 || exp_remote_q.size() != 0) begin
      errors++;
      $display("[bird_scoreboard] ERROR pending expected output local=%0d remote=%0d",
               exp_local_q.size(), exp_remote_q.size());
    end

    if (remote_active) begin
      errors++;
      $display("[bird_scoreboard] ERROR incomplete remote accumulation (seq=%0d)",
               active_seq);
    end

    $display("\n------------------------------------------------------------");
    $display("[bird_scoreboard] SUMMARY");
    $display("  packets_received     = %0d", stats.packets_received);
    $display("  packets_checked      = %0d", stats.packets_checked);
    $display("  local_packets        = %0d", stats.local_packets);
    $display("  remote_packets       = %0d", stats.remote_packets);
    $display("  packets_dropped(exp) = %0d", stats.packets_dropped);
    $display("  local_bytes_checked  = %0d", stats.local_bytes_checked);
    $display("  remote_words_checked = %0d", stats.remote_words_checked);
    $display("  unexpected_output    = %0d", stats.unexpected_output);
    $display("  drop_cnt_mismatches  = %0d", stats.drop_cnt_mismatches);
    $display("  data_mismatches      = %0d", stats.data_mismatches);
    $display("  errors               = %0d", errors);
    $display("  exp_drop_cnt         = %0d", exp_drop_cnt);
    $display("  act_drop_cnt         = %0d", act_drop_cnt);
    $display("  pending_local_bytes  = %0d", exp_local_q.size());
    $display("  pending_remote_words = %0d", exp_remote_q.size());
    $display("  remote_active        = %0b", remote_active);
    $display("------------------------------------------------------------\n");
  endfunction

endclass
