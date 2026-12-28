// ============================================================
// BIRD remote max sequence — single remote fragment, max payload
// ============================================================

class bird_remote_max_sequence extends bird_base_seq;

  function new(string name = "bird_remote_max_sequence");
    super.new(name);
  endfunction

  virtual task body();
    bird_packet     pkt;
    byte unsigned   payload[$];

    for (int i = 0; i < 255; i++)
      payload.push_back(i[7:0]);
    pkt = build_remote_fragment(policy, 5'd1, 5'd1, payload);
    send(pkt, "REM_max_payload");
  endtask

endclass
