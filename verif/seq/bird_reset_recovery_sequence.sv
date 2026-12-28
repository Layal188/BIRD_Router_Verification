
// ============================================================
// BIRD reset recovery sequence
// ============================================================

class bird_reset_recovery_sequence extends bird_base_seq;

  function new(string name = "bird_reset_recovery_sequence");
    super.new(name);
  endfunction

  virtual task body();
    bird_packet pkt;
    
    // 1. Send Local Packet after reset
    pkt = new();
    apply_policy(pkt);
    if (!pkt.randomize() with {
      traffic_type == 1'b0; 
      seq_num == 5'd1;
      frag_num == 5'd1;
    }) $fatal(1, "[%s] Rand failed", name);
    send(pkt, "LOCAL_RECOVERY");

    // 2. Send Remote Packet after reset
    pkt = new();
    apply_policy(pkt);
    if (!pkt.randomize() with {
      traffic_type == 1'b1;
      seq_num == 5'd2;
      frag_num == 5'd1;
    }) $fatal(1, "[%s] Rand failed", name);
    send(pkt, "REMOTE_RECOVERY");
  endtask

endclass
