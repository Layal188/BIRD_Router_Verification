// ============================================================
// BIRD test_reset_mid_remote — verifies reset during remote packet
// ============================================================

import bird_dv_pkg::*;

class test_reset_mid_remote extends bird_test_base;

  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_reset_mid_remote";
  endfunction

  virtual task run_body();
    bird_remote_basic_sequence remote_seq = new("test_seq");

    $display("[test_reset_mid_remote] Sending first remote packet (fragments)");
    remote_seq.start(gen, cfg); // Send a remote packet (two fragments)

    // Wait for some bytes to be driven, then assert reset
    env.wait_tx_idle(10); // Wait for 10 cycles after packet starts

    $display("[test_reset_mid_remote] Asserting reset mid-packet");
    vif.rst_n = 1'b0;
    #20ns; // Hold reset for 20ns
    vif.rst_n = 1'b1;
    $display("[test_reset_mid_remote] Reset deasserted");

    // Send another remote packet to verify recovery (RST_05)
    $display("[test_reset_mid_remote] Sending second remote packet to verify recovery");
    remote_seq.start(gen, cfg);

    env.wait_tx_idle(20); // Wait for completion
  endtask

endclass
