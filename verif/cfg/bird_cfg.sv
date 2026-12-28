// ============================================================
// Birzeit University — ENCS5337 Chip Design Verification
// BIRD test-level configuration policy
//
// the 32-bit cfg word is driven on
// the first byte of each packet. This class holds test/sequence
// policy (defaults, random ranges, negative-test knobs) shared
// with bird_packet and the checker
// ============================================================

class bird_cfg;

  // Default traffic class for this test (0=local, 1=remote)
  rand bit traffic_type;

  // Randomization ranges used by bird_packet when generating traffic
  rand logic [4:0] seq_num_min;
  rand logic [4:0] seq_num_max;
  rand logic [4:0] frag_num_min;
  rand logic [4:0] frag_num_max;
  rand logic [7:0] payload_len_min;
  rand logic [7:0] payload_len_max;

  // When 1, bird_packet.traffic_type must match this policy
  bit constrain_traffic_type = 1'b1;

  // set by directed tests, not randomized
  bit allow_seq_zero          = 1'b0;
  bit allow_frag_zero         = 1'b0;
  bit allow_payload_len_zero  = 1'b0;
  bit allow_reserved_bits     = 1'b0;

  constraint c_seq_range {
    seq_num_min <= seq_num_max;
    if (!allow_seq_zero)
      seq_num_min >= 5'd1;
    seq_num_max inside {[5'd1:5'd31]};
  }

  constraint c_frag_range {
    frag_num_min <= frag_num_max;
    if (!allow_frag_zero)
      frag_num_min >= 5'd1;
    frag_num_max inside {[5'd1:5'd31]};
  }

  constraint c_payload_range {
    payload_len_min <= payload_len_max;
    if (!allow_payload_len_zero)
      payload_len_min >= 8'd1;
    payload_len_max <= 8'd255;
  }

  constraint c_local_policy {
    if (traffic_type == 1'b0 && !allow_seq_zero && !allow_frag_zero) {
      seq_num_min == 5'd1;
      seq_num_max == 5'd1;
      frag_num_min == 5'd1;
      frag_num_max == 5'd1;
    }
  }

  function new();
    set_defaults();
  endfunction

  function void set_defaults();
    traffic_type            = 1'b0;   // local by default
    seq_num_min             = 5'd1;
    seq_num_max             = 5'd31;
    frag_num_min            = 5'd1;
    frag_num_max            = 5'd31;
    payload_len_min         = 8'd1;
    payload_len_max         = 8'd255;
    constrain_traffic_type  = 1'b1;
    allow_seq_zero          = 1'b0;
    allow_frag_zero         = 1'b0;
    allow_payload_len_zero  = 1'b0;
    allow_reserved_bits     = 1'b0;
  endfunction

  function void set_local_defaults(input logic [7:0] len = 8'd1);
    set_defaults();
    traffic_type    = 1'b0;
    seq_num_min     = 5'd1;
    seq_num_max     = 5'd1;
    frag_num_min    = 5'd1;
    frag_num_max    = 5'd1;
    payload_len_min = len;
    payload_len_max = len;
  endfunction

  function void set_remote_defaults(
    input logic [4:0] seq = 5'd1,
    input logic [4:0] frag = 5'd1,
    input logic [7:0] len = 8'd1
  );
    set_defaults();
    traffic_type    = 1'b1;
    seq_num_min     = seq;
    seq_num_max     = seq;
    frag_num_min    = frag;
    frag_num_max    = frag;
    payload_len_min = len;
    payload_len_max = len;
  endfunction

  function void enable_invalid_cfg();
    allow_seq_zero         = 1'b1;
    allow_frag_zero        = 1'b1;
    allow_payload_len_zero = 1'b1;
    allow_reserved_bits    = 1'b1;
    seq_num_min            = 5'd0;
    frag_num_min           = 5'd0;
    payload_len_min        = 8'd0;
  endfunction

  function string sprint();
    return $sformatf(
      "policy[type=%0b seq=%0d:%0d frag=%0d:%0d plen=%0d:%0d allow_zero(seq=%0b frag=%0b plen=%0b rsv=%0b)]",
      traffic_type,
      seq_num_min, seq_num_max,
      frag_num_min, frag_num_max,
      payload_len_min, payload_len_max,
      allow_seq_zero, allow_frag_zero, allow_payload_len_zero, allow_reserved_bits
    );
  endfunction

endclass
