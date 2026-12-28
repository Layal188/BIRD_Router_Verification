// ============================================================
// BIRD configuration driver
// ============================================================

class bird_cfg_driver;
  virtual bird_if.TB vif;
  bird_cfg             active_cfg;

  function new(virtual bird_if.TB vif_i);
    vif = vif_i;
    active_cfg = null;
  endfunction

  function bird_cfg get_active_cfg();
    return active_cfg;
  endfunction

  task drive_cfg_word(input logic [31:0] cfg_word);
    @(vif.drv_cb);
    vif.drv_cb.cfg <= cfg_word;
  endtask

  function automatic logic [31:0] policy_to_cfg_word(input bird_cfg cfg);
    return pack_bird_cfg(
      cfg.traffic_type,
      cfg.seq_num_min,
      cfg.frag_num_min,
      cfg.payload_len_min
    );
  endfunction

  task apply_idle_cfg();
    if (active_cfg == null)
      $fatal(1, "[bird_cfg_driver] active_cfg is null — call program_cfg first");
    drive_cfg_word(policy_to_cfg_word(active_cfg));
  endtask

  task program_cfg(bird_cfg cfg);
    active_cfg = cfg;
    apply_idle_cfg();
    $display("[bird_cfg_driver] programmed %s", cfg.sprint());
  endtask

endclass
