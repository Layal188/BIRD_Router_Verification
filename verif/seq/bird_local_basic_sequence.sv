
// ============================================================
// BIRD local basic sequence
// ============================================================

class bird_local_basic_sequence extends bird_base_seq;

  function new(string name = "bird_local_basic_sequence");
    super.new(name);
  endfunction

  virtual task body();
    bird_packet pkt;
    
    repeat(num_txn) begin
      pkt = new();
      apply_policy(pkt);
      if (!pkt.randomize() with {
        traffic_type == 1'b0; // Local
        payload_len == 8'd10;
        seq_num == 5'd1;
        frag_num == 5'd1;
      }) begin
        $fatal(1, "[%s] Randomization failed", name);
      end
      send(pkt);
    end
  endtask

endclass
