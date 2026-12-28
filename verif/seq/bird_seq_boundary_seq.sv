// Seq boundary sequence
// Covers: CFG_07 (min seq=1), CFG_08 (max seq=31)

class seq_boundary_seq extends bird_base_seq;
  function new(string name = "seq_boundary_seq");
    super.new(name);
  endfunction

  virtual task body();
    bird_packet pkt;

    // CFG_07: minimum sequence number (1)
    pkt = build_remote_fragment(policy, 5'd1, 5'd1, '{8'hE1});
    send(pkt, "CFG_07");

    // CFG_08: maximum sequence number (31)
    pkt = build_remote_fragment(policy, 5'd31, 5'd1, '{8'hE2});
    send(pkt, "CFG_08");
  endtask
endclass