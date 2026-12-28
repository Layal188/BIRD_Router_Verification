// ============================================================
// BIRD local multiple sequence
// ============================================================

class bird_local_multiple_sequence extends bird_base_seq;

  function new(string name = "seq"); super.new(name);
    
  endfunction

  virtual task body();
    bird_packet pkt;
    bird_cfg    local_cfg = new();

    $display("[bird_local_multiple_sequence] Sending 5 local packets with random payload lengths (1-20)");
    repeat (5) begin
      local_cfg.set_local_defaults();
      assert(local_cfg.randomize() with {
        local_cfg.payload_len_min inside {[1:20]};
        local_cfg.payload_len_max == local_cfg.payload_len_min;
      });

      pkt = new();
      apply_policy(pkt);
      assert(pkt.randomize() with {
        traffic_type == 1'b0; // Local traffic
        frag_num == 1;
      });
      send(pkt);
      $display("[bird_local_multiple_sequence] Sent local packet: %s", pkt.sprint());
    end
  endtask

endclass
