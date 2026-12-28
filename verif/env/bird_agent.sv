// ============================================================
// BIRD agent — mailboxes + generator/driver/monitor/checker
// ============================================================

class bird_agent;
  virtual bird_if.TB vif;

  mailbox #(bird_packet) mb_user;
  mailbox #(bird_packet) mb_drv;
  mailbox #(bird_packet) mb_chk;
  mailbox #(bird_obs)    mb_act;

  bird_generator  gen;
  bird_driver     drv;
  bird_monitor    mon;
  bird_scoreboard sb;
  bird_cfg_driver cfg_drv;

  bit stop_req;

  function new(virtual bird_if.TB vif_i);
    vif = vif_i;

    mb_user = new();
    mb_drv  = new();
    mb_chk  = new();
    mb_act  = new();

    gen     = new(mb_user);
    drv     = new(vif, mb_drv);
    mon     = new(vif, mb_act);
    sb      = new(mb_chk, mb_act, vif);
    cfg_drv = new(vif);

    stop_req = 1'b0;
  endfunction

  task program_cfg(bird_cfg cfg);
    cfg_drv.program_cfg(cfg);
    sb.cfg = cfg;
  endtask

  function void stop();
    stop_req = 1'b1;
    drv.stop();
    mon.stop();
    sb.stop();
  endfunction

  function void reset_stop();
    stop_req = 1'b0;
    drv.reset_stop();
    mon.reset_stop();
    sb.reset_stop();
  endfunction

  task run();
    reset_stop();
    fork
      passer();
      drv.run();
      mon.run();
      sb.run();
    join
    sb.report();
  endtask

  // Wait until stimulus mailboxes drain and driver finishes byte transfers.
  task wait_tx_idle(input int unsigned extra_cycles = 16);
    while (mb_user.num() > 0 || mb_drv.num() > 0 || drv.tx_busy)
      @(vif.mon_cb);
    repeat (extra_cycles) @(vif.mon_cb);
  endtask

  // Pull packets from generator mailbox, fan-out to driver and scoreboard.
  task passer();
    while (!stop_req) begin
      bird_packet pkt;
      if (mb_user.try_get(pkt)) begin
        mb_drv.put(pkt);
        mb_chk.put(pkt);
      end else begin
        #1ns;
      end
    end
  endtask

endclass
