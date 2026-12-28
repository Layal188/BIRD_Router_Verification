// ============================================================
// BIRD local CRC sequence
// ============================================================

class bird_local_crc_sequence extends bird_base_seq;

  function new(string name = "seq"); super.new(name);
    
  endfunction

  virtual task body();
    bird_packet pkt;
    bird_cfg    local_cfg = new();
    local_cfg.set_local_defaults(8'd16); // Example payload length

    pkt = new();
    apply_policy(pkt);
    assert(pkt.randomize() with {
      traffic_type == 1'b0; // Local traffic
      payload_len == 16;
      frag_num == 1;
    });
    send(pkt);
    $display("[bird_local_crc_sequence] Sent local packet for CRC check: %s", pkt.sprint());
  endtask

endclass
