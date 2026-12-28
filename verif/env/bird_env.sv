// ============================================================
// BIRD environment — wraps agent, program_cfg, run/stop
// ============================================================
typedef class bird_coverage;
  
class bird_env;
  virtual bird_if.TB vif;
  bird_agent agent;
  bird_coverage cov;
  
  function new(virtual bird_if.TB vif_i);
    vif   = vif_i;
    agent = new(vif);
    cov   = new(vif);
  endfunction

  task program_cfg(bird_cfg cfg);
    agent.program_cfg(cfg);
  endtask

  task wait_until_processed(int unsigned n);
    wait (agent.sb.processed >= n);
  endtask

  task wait_tx_idle(input int unsigned extra_cycles = 16);
    agent.wait_tx_idle(extra_cycles);
  endtask

  task run();
    fork
      agent.run();
      run_coverage();
    join_none
  endtask

  // Chap 9.4.1 Transactor pattern: parallel protocol + transaction sampling
  task run_coverage();
    fork
      forever begin
        @(vif.mon_cb);
        cov.sample_protocol();
      end

      forever begin
        wait (agent.gen.last_pkt != null);
        cov.sample_stimulus(agent.gen.last_pkt);
        agent.gen.last_pkt = null;
      end
    join
  endtask

  function void sample_stimulus(bird_packet pkt);
    cov.sample_stimulus(pkt);
  endfunction

  function void report_coverage();
    cov.report();
  endfunction

  function void stop();
    agent.stop();
  endfunction
endclass
