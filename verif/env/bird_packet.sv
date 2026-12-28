// ============================================================
// Birzeit University — ENCS5337 Chip Design Verification
// BIRD packet transaction (cfg + payload + CRC)
//
// One object per packet. Randomized fields map to the 32-bit cfg
// word sampled on the first payload byte. policy (bird_cfg) sets
// valid ranges and negative-test allowances for this packet.
// ============================================================

class bird_packet;

  bird_cfg policy;

  rand bit          traffic_type;
  rand logic [4:0]  seq_num;
  rand logic [4:0]  frag_num;
  rand logic [6:0]  rsv1;   // cfg[7:1]
  rand logic [2:0]  rsv2;   // cfg[23:21]
  rand logic [2:0]  rsv3;   // cfg[31:29]
  rand logic [7:0]  payload_len;
  rand byte unsigned payload[];

  logic [15:0] crc;
  logic [31:0] cfg_word;

  constraint c_policy_handle {
    policy != null;
  }

  constraint c_traffic_from_policy {
    if (policy.constrain_traffic_type)
      traffic_type == policy.traffic_type;
  }

  constraint c_seq_num {
    if (policy.allow_seq_zero)
      seq_num inside {[5'd0:policy.seq_num_max]};
    else
      seq_num inside {[policy.seq_num_min:policy.seq_num_max]};
  }

  constraint c_frag_num {
    if (policy.allow_frag_zero)
      frag_num inside {[5'd0:policy.frag_num_max]};
    else
      frag_num inside {[policy.frag_num_min:policy.frag_num_max]};
  }

  constraint c_payload_len {
    payload_len inside {[policy.payload_len_min:policy.payload_len_max]};
    if (!policy.allow_payload_len_zero)
      payload_len inside {[8'd1:8'd255]};
  }

  constraint c_reserved {
    if (!policy.allow_reserved_bits){
      rsv1 == 7'd0;
      rsv2 == 3'd0;
      rsv3 == 3'd0;
    }
  }

  constraint c_local_rules {
    if (traffic_type == 1'b0 && !policy.allow_seq_zero)
      seq_num == 5'd1;
    if (traffic_type == 1'b0 && !policy.allow_frag_zero)
      frag_num == 5'd1;
  }

  constraint c_remote_rules {
    if (traffic_type == 1'b1 && !policy.allow_seq_zero)
      seq_num inside {[5'd1:5'd31]};
    if (traffic_type == 1'b1 && !policy.allow_frag_zero)
      frag_num inside {[5'd1:5'd31]};
  }

  constraint c_payload_size {
    payload.size() == payload_len;
  }

  function void post_randomize();
    byte unsigned b;
    payload = new[payload_len];
    foreach (payload[i]) begin
      void'(std::randomize(b));
      payload[i] = b;
    end
    cfg_word = pack_cfg();
    crc      = crc16_ccitt_bytes(payload);
  endfunction

  function automatic logic [31:0] pack_cfg();
    return {rsv3, seq_num, rsv2, frag_num, payload_len, rsv1, traffic_type};
  endfunction

  function automatic bit is_cfg_valid();
    return !bird_cfg_invalid(cfg_word);
  endfunction

  function automatic bit is_valid_packet();
    return is_cfg_valid();
  endfunction

  function string sprint();
    return $sformatf(
      "pkt[type=%0b seq=%0d frag=%0d plen=%0d cfg=%08h crc=%04h rsv=%0d%0d%0d policy={%s}]",
      traffic_type, seq_num, frag_num, payload_len, cfg_word, crc,
      rsv3, rsv2, rsv1, policy.sprint()
    );
  endfunction

endclass
