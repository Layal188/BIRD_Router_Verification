// Payload boundary sequence
// Covers: CFG_03/04 local + remote payload length min/range/max


class payload_boundary_seq extends bird_base_seq;
  function new(string name = "payload_boundary_seq");
    super.new(name);
  endfunction

  virtual task body();
    bird_packet pkt;
    byte unsigned max_payload[$];

    // CFG_03: minimum payload length (1 byte)
    pkt = build_local_packet(policy, '{8'h01});
    send(pkt, "CFG_03");

    // Mid-range payload (exercises cp_len b_range)
    begin
      byte unsigned mid_payload[$];
      for (int i = 0; i < 64; i++)
        mid_payload.push_back(i[7:0]);
      pkt = build_local_packet(policy, mid_payload);
      send(pkt, "CFG_03b");
    end

    // CFG_04: maximum payload length (255 bytes)
    for (int unsigned i = 0; i < 255; i++)
      max_payload.push_back(i[7:0]);
    pkt = build_local_packet(policy, max_payload);
    send(pkt, "CFG_04");

    // Remote payload boundaries (same test property: payload length limits)
    pkt = build_remote_fragment(policy, 5'd1, 5'd1, '{8'hA1});
    send(pkt, "CFG_04_remote_min");

    begin
      byte unsigned remote_mid[$];
      for (int i = 0; i < 64; i++)
        remote_mid.push_back(i[7:0]);
      pkt = build_remote_fragment(policy, 5'd2, 5'd1, remote_mid);
      send(pkt, "CFG_04_remote_range");
    end
  endtask
endclass