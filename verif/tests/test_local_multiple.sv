// ============================================================
// BIRD test_local_multiple — verifies multiple local packet transmissions
// ============================================================

import bird_dv_pkg::*;

class test_local_multiple extends bird_test_base;

  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_local_multiple";
  endfunction

  virtual task run_body();
    bird_local_multiple_sequence local_multiple_seq = new("test_seq");

    $display("[test_local_multiple] Sending multiple local packets");
    local_multiple_seq.start(gen, cfg);

    env.wait_tx_idle(20); // Wait for completion
  endtask

endclass
