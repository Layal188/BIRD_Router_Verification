// ============================================================
// BIRD remote basic sequence
// ============================================================

class bird_remote_basic_sequence extends bird_base_seq;

  function new(string name = "seq"); super.new(name);
    
  endfunction

  virtual task body();
    bird_packet pkt;
    bird_cfg    remote_cfg = new();
    remote_cfg.set_remote_defaults(5'd1, 5'd1, 8'd10); // Seq 1, Frag 1, 10-byte payload

    pkt = new();
    apply_policy(pkt);
    assert(pkt.randomize() with {
      traffic_type == 1'b1; // Remote traffic
      seq_num == 1;
      frag_num == 1;
      payload_len == 10;
    });
    send(pkt);
    $display("[bird_remote_basic_sequence] Sent remote basic packet (fragment 1): %s", pkt.sprint());

    // Send a second fragment for the same packet
    remote_cfg.set_remote_defaults(5'd1, 5'd2, 8'd10); // Seq 1, Frag 2, 10-byte payload
    pkt = new();
    apply_policy(pkt);
    assert(pkt.randomize() with {
      traffic_type == 1'b1; // Remote traffic
      seq_num == 1;
      frag_num == 2;
      payload_len == 10;
    });
    send(pkt);
    $display("[bird_remote_basic_sequence] Sent remote basic packet (fragment 2): %s", pkt.sprint());
  endtask

endclass
