// ============================================================
// BIRD test_reset_mid_local — verifies reset during local packet
// ============================================================

import bird_dv_pkg::*;

class test_reset_mid_local extends bird_test_base;

  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_reset_mid_local";
  endfunction

  virtual task run_body();
    bird_local_basic_sequence local_seq = new("test_seq");
    bird_packet pkt;

    $display("[test_reset_mid_local] Sending first local packet");
    local_seq.start(gen, cfg); // Send a local packet

    // Wait for some bytes to be driven, then assert reset
    env.wait_tx_idle(5); // Wait for 5 cycles after packet starts

    $display("[test_reset_mid_local] Asserting reset mid-packet");
    vif.rst_n = 1'b0;
    #20ns; // Hold reset for 20ns
    vif.rst_n = 1'b1;
    $display("[test_reset_mid_local] Reset deasserted");

    // Send another local packet to verify recovery (RST_05)
    $display("[test_reset_mid_local] Sending second local packet to verify recovery");
    local_seq.start(gen, cfg);

    env.wait_tx_idle(10); // Wait for completion
  endtask

endclass
