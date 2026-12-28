// ============================================================
// BIRD virtual test base — env + generator + cfg policy
// ============================================================

virtual class bird_test_base;
  virtual bird_if.TB vif;
  bird_env       env;
  bird_generator gen;
  bird_cfg       cfg;
  bit            verbose = 0;

  function new(virtual bird_if.TB vif_i);
    vif = vif_i;
    env = new(vif);
    gen = env.agent.gen;
    cfg = new();
  endfunction

  virtual task setup_cfg(); endtask

  virtual task run_body(); endtask

  virtual function string get_pass_message();
    return $sformatf("[%s] DONE: PASS", get_type_name());
  endfunction

  virtual function string get_fail_message();
    return $sformatf("[%s] DONE: FAIL errors=%0d", get_type_name(), env.agent.sb.errors);
  endfunction

  virtual task run();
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

    env.report_coverage();

    if (env.agent.sb.errors == 0)
      $display("%s", get_pass_message());
    else
      $display("%s", get_fail_message());
    $display("============================================================\n");
  endtask

  function string get_type_name();
    return "bird_test";
  endfunction

endclass
