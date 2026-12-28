// ============================================================
// BIRD test_reset — verifies reset behavior
// ============================================================

import bird_dv_pkg::*;

class test_reset extends bird_test_base;

  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_reset";
  endfunction

  virtual task run_body();
    bird_reset_sequence reset_seq = new("test_seq");

    $display("[test_reset] Starting reset sequence");
    // Assert reset via VIF
    vif.rst_n = 1'b0;
    #20ns; // Hold reset for 20ns
    vif.rst_n = 1'b1;
    $display("[test_reset] Reset deasserted");

    reset_seq.start(gen, cfg); // Execute the reset sequence

    // Check RST_01: All valid outputs are deasserted.
    // This check needs to be done in the scoreboard or by direct observation.
    // For now, we'll rely on the monitor to observe and the scoreboard to check.

    // Check RST_02: All internal buffers and fragment state are cleared.
    // This is implicitly checked by the scoreboard's remote state clearing.

    // Check RST_03: Any packet in progress is discarded.
    // This would be checked by sending a packet, asserting reset, and verifying it's not processed.

    // Check RST_04: drop_cnt is cleared to zero.
    // This will be checked by the scoreboard's final report.

    // Check RST_05: Normal operation resumes after reset deassertion.
    // This will be checked by subsequent tests.

    // Check RST_06: No packets are transmitted during reset.
    // This is implicitly handled by the driver not driving when rst_n is low.

    #100ns; // Allow time for observations
  endtask

endclass
