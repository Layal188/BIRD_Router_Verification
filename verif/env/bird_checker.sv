class bird_checker;
  mailbox #(bird_packet) mb_exp;
  mailbox #(bird_obs)    mb_act;

  bird_cfg     cfg;
  int unsigned errors;
  int unsigned processed;
  bit          verbose;
  bit          stop_req;

  function new(mailbox #(bird_packet) mb_exp_i, mailbox #(bird_obs) mb_act_i);
    mb_exp    = mb_exp_i;
    mb_act    = mb_act_i;
    errors    = 0;
    processed = 0;
    verbose   = 0;
    stop_req  = 0;
    cfg       = null;
  endfunction

  function void stop();
    stop_req = 1'b1;
  endfunction

  function void reset_stop();
    stop_req = 1'b0;
  endfunction

  task run();
    reset_stop();
    while (!stop_req) begin
      bird_packet exp_pkt;
      if (mb_exp.try_get(exp_pkt))
        check_packet(exp_pkt);
      else
        #1ns;
    end
  endtask

  task automatic check_packet(input bird_packet exp_pkt);
    if (bird_cfg_invalid(exp_pkt.cfg_word)) begin
      check_invalid_packet(exp_pkt);
      return;
    end

    if (exp_pkt.traffic_type == 1'b0)
      check_local_packet(exp_pkt);
    else
      check_remote_packet(exp_pkt);
  endtask

  task automatic check_invalid_packet(input bird_packet exp_pkt);
    processed++;
    if (verbose)
      $display("[bird_checker] expect DROP for invalid cfg pkt=%s", exp_pkt.sprint());
  endtask

  task automatic check_local_packet(input bird_packet exp_pkt);
    int unsigned need;
    byte unsigned exp_bytes[$];

    calc_local_exp_bytes(exp_pkt, exp_bytes);
    need = exp_bytes.size();

    for (int i = 0; i < need; i++) begin
      bird_obs act;
      mb_act.get(act);

      if (act.kind !== BIRD_OBS_LOCAL_BYTE) begin
        errors++;
        $display("[bird_checker] ERROR expected LOCAL byte[%0d] got kind=%0d pkt=%s",
                 i, act.kind, exp_pkt.sprint());
        return;
      end

      if (act.local_byte !== exp_bytes[i]) begin
        errors++;
        $display("[bird_checker] ERROR byte[%0d] exp=%02h act=%02h pkt=%s",
                 i, exp_bytes[i], act.local_byte, exp_pkt.sprint());
        return;
      end

      if (verbose)
        $display("[bird_checker] OK local byte[%0d]=%02h", i, act.local_byte);
    end

    processed++;
    if (verbose)
      $display("[bird_checker] PASS local packet (%0d bytes)", need);
  endtask

  task automatic check_remote_packet(input bird_packet exp_pkt);
    logic [31:0]  exp_words[$];

    if (exp_pkt.frag_num != 5'd1) begin
      errors++;
      $display("[bird_checker] ERROR multi-fragment remote check not supported yet frag=%0d pkt=%s",
               exp_pkt.frag_num, exp_pkt.sprint());
      processed++;
      return;
    end

    calc_remote_exp_words_pkt(exp_pkt, exp_words);

    for (int i = 0; i < exp_words.size(); i++) begin
      bird_obs act;
      mb_act.get(act);

      if (act.kind !== BIRD_OBS_REMOTE_WORD) begin
        errors++;
        $display("[bird_checker] ERROR expected REMOTE word[%0d] got kind=%0d pkt=%s",
                 i, act.kind, exp_pkt.sprint());
        return;
      end

      if (act.remote_word !== exp_words[i]) begin
        errors++;
        $display("[bird_checker] ERROR remote word[%0d] exp=%08h act=%08h pkt=%s",
                 i, exp_words[i], act.remote_word, exp_pkt.sprint());
        return;
      end

      if (verbose)
        $display("[bird_checker] OK remote word[%0d]=%08h", i, act.remote_word);
    end

    processed++;
    if (verbose)
      $display("[bird_checker] PASS remote packet (%0d words)", exp_words.size());
  endtask

endclass
