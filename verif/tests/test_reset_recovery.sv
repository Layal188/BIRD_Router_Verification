// ============================================================
// BIRD test_reset_recovery — verifies reset recovery
// ============================================================

import bird_dv_pkg::*;

class test_reset_recovery extends bird_test_base;

  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_reset_recovery";
  endfunction

  virtual task run_body();
    bird_local_basic_sequence local_seq = new("test_seq");

    $display("[test_reset_recovery] Sending initial local packet");
    local_seq.start(gen, cfg);

    // Wait for some time before asserting reset
    env.wait_tx_idle(5); // Wait for 5 cycles after packet starts

    $display("[test_reset_recovery] Asserting reset");
    vif.rst_n = 1'b0;
    #20ns; // Hold reset for 20ns
    vif.rst_n = 1'b1;
    $display("[test_reset_recovery] Reset deasserted");

    // Send another local packet to verify recovery (RST_05)
    $display("[test_reset_recovery] Sending post-reset local packet to verify recovery");
    local_seq.start(gen, cfg);

    env.wait_tx_idle(10); // Wait for completion
  endtask

endclass
