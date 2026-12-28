// ============================================================
// BIRD local order sequence
// ============================================================

class bird_local_order_sequence extends bird_base_seq;

  function new(string name = "seq"); super.new(name);
    
  endfunction

  virtual task body();
    bird_packet pkt1, pkt2;
    bird_cfg    local_cfg1 = new();
    bird_cfg    local_cfg2 = new();

    $display("[bird_local_order_sequence] Sending two local packets with different sequence numbers");

    // Packet 1
    local_cfg1.set_local_defaults(8'd10);
    pkt1 = new();
    pkt1.policy = local_cfg1;
    assert(pkt1.randomize() with {
      pkt1.traffic_type == 1'b0; // Local traffic
      pkt1.payload_len == 10;
      pkt1.frag_num == 1;
      pkt1.seq_num == 5'd1; // Specific sequence number
    });
    send(pkt1, "PKT1");
    $display("[bird_local_order_sequence] Sent local packet 1: %s", pkt1.sprint());

    // Packet 2
    local_cfg2.set_local_defaults(8'd12);
    pkt2 = new();
    pkt2.policy = local_cfg2;
    assert(pkt2.randomize() with {
      pkt2.traffic_type == 1'b0; // Local traffic
      pkt2.payload_len == 12;
      pkt2.frag_num == 1;
      pkt2.seq_num == 5'd2; // Specific sequence number
    });
    send(pkt2, "PKT2");
    $display("[bird_local_order_sequence] Sent local packet 2: %s", pkt2.sprint());
  endtask

endclass
