// ============================================================
// BIRD tests package
// ============================================================

package bird_tests_pkg;

  import bird_dv_pkg::*;
  import bird_dv_components_pkg::*;
  import bird_test_base_pkg::*;
  import bird_pkt_seq_pkg::*;

  `include "bird_test_01_smoke_local.sv"
  `include "bird_test_02_drop_seq_zero.sv"
  `include "bird_test_03_remote_single.sv"
  `include "bird_test_04_remote_reassembly.sv"
  `include "bird_test_05_remote_max_frag.sv"
  `include "bird_test_06_remote_complete_only.sv"
  `include "bird_test_07_remote_crc.sv"
  `include "bird_test_REM_spec_seq_shared_frag_indexed.sv"
  `include "test_invalid_cfg.sv"
  `include "test_missing_fragment.sv"
  `include "test_drop_counter.sv"
  `include "test_drop_counter_once.sv"
  `include "test_drop_counter_wrap.sv"
  `include "test_payload_boundary.sv"
  `include "test_frag_boundary.sv"
  `include "test_seq_boundary.sv"
  `include "test_local_basic.sv"
  `include "test_cfg_sampling.sv"
  `include "test_handshake.sv"
  `include "test_input_stability.sv"
  `include "test_local_backpressure.sv"
  `include "test_remote_backpressure.sv"
  `include "test_local_crc.sv"
  `include "test_local_max.sv"
  `include "test_local_multiple.sv"
  `include "test_local_order.sv"
  `include "test_reset_mid_remote.sv"
  `include "test_reset_mid_local.sv"
  `include "test_reset_recovery.sv"
  `include "test_reset.sv"
  `include "test_remote_max.sv"

endpackage
