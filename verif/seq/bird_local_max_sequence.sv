
// ============================================================
// BIRD local max sequence
// ============================================================

class bird_local_max_sequence extends bird_base_seq;

  function new(string name = "bird_local_max_sequence");
    super.new(name);
  endfunction

  virtual task body();
    bird_packet pkt;
    pkt = new();
    apply_policy(pkt);
    if (!pkt.randomize() with {
      traffic_type == 1'b0;
      payload_len == 8'd255;
      seq_num == 5'd1;
      frag_num == 5'd1;
    }) $fatal(1, "[%s] Rand failed", name);
    send(pkt);
  endtask

endclass
