// BIRD sequence package

package bird_pkt_seq_pkg;

  import bird_dv_pkg::*;
  import bird_dv_components_pkg::*;

  `include "bird_base_seq.sv"
  `include "bird_send_local_seq.sv"
  `include "bird_send_remote_seq.sv"
  `include "bird_send_invalid_seq.sv"
  `include "bird_payload_boundary_seq.sv"
  `include "bird_frag_boundary_seq.sv"
  `include "bird_seq_boundary_seq.sv"
  `include "bird_invalid_cfg_seq.sv"
  `include "bird_missing_fragment_seq.sv"
  `include "bird_local_basic_sequence.sv"
  `include "bird_local_crc_sequence.sv"
  `include "bird_local_max_sequence.sv"
  `include "bird_local_multiple_sequence.sv"
  `include "bird_local_order_sequence.sv"
  `include "bird_reset_mid_local_sequence.sv"
  `include "bird_reset_mid_remote_sequence.sv"
  `include "bird_reset_recovery_sequence.sv"
  `include "bird_reset_sequence.sv"
  `include "bird_remote_basic_sequence.sv"
  `include "bird_remote_max_sequence.sv"

endpackage
