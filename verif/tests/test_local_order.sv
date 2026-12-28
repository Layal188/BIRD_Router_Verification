// ============================================================
// BIRD test_local_order — verifies local packet ordering
// ============================================================

import bird_dv_pkg::*;

class test_local_order extends bird_test_base;

  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
  endfunction

  virtual function string get_type_name();
    return "test_local_order";
  endfunction

  virtual task run_body();
    bird_local_order_sequence local_order_seq = new("test_seq");

    $display("[test_local_order] Sending local packets in a specific order");
    local_order_seq.start(gen, cfg);

    env.wait_tx_idle(10); // Wait for completion
  endtask

endclass
