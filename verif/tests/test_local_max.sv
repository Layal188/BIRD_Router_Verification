// ============================================================
// BIRD test_local_max — verifies local packet with maximum payload length
// ============================================================

import bird_dv_pkg::*;

class test_local_max extends bird_test_base;

  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_local_max";
  endfunction

  virtual task run_body();
    bird_local_max_sequence local_max_seq = new("test_seq");

    $display("[test_local_max] Sending local packet with maximum payload length");
    local_max_seq.start(gen, cfg);

    env.wait_tx_idle(10); // Wait for completion
  endtask

endclass
