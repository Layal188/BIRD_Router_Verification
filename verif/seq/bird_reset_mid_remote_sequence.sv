
// ============================================================
// BIRD reset_mid_remote sequence
// ============================================================

class bird_reset_mid_remote_sequence extends bird_base_seq;

  function new(string name = "seq"); super.new(name);
    
  endfunction

  virtual task body();
    bird_packet pkt;
    pkt = new();
    apply_policy(pkt);
    pkt.policy.constrain_traffic_type = 1;
    pkt.policy.traffic_type = 1; // Remote packet
    pkt.policy.seq_num_min = 1;
    pkt.policy.seq_num_max = 1;
    pkt.policy.frag_num_min = 1;
    pkt.policy.frag_num_max = 5; // Multi-fragment
    pkt.policy.payload_len_min = 10;
    pkt.policy.payload_len_max = 10;
    assert(pkt.randomize()) else $fatal(1, "Packet randomization failed");

    $display("[bird_reset_mid_remote_sequence] Sending partial remote packet (fragment 1) before reset...");
    send(pkt);
  endtask

endclass
