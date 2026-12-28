
// ============================================================
// BIRD test_local_basic
// ============================================================

import bird_dv_pkg::*;

class test_local_basic extends bird_test_base;

  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_local_basic";
  endfunction

  virtual task run_body();
    bird_local_basic_sequence local_seq = new("local_basic_seq");
    
    $display("[test_local_basic] Starting sequence via start(gen, policy)");
    local_seq.start(gen, cfg); // Using the start method from bird_base_seq

    env.wait_tx_idle(10);
  endtask

endclass
