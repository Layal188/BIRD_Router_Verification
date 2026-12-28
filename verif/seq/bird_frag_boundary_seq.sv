// Frag boundary sequence
// Covers: CFG_05 (min frag=1), CFG_06 (max frag=31)

class frag_boundary_seq extends bird_base_seq;
  function new(string name = "frag_boundary_seq");
    super.new(name);
  endfunction

  virtual task body();
    bird_packet pkt;

    // CFG_05: minimum fragment number (1)
    pkt = build_remote_fragment(policy, 5'd1, 5'd1, '{8'hF1});
    send(pkt, "CFG_05");

    // CFG_06: maximum fragment number (31) 
    pkt = build_remote_fragment(policy, 5'd31, 5'd1, '{8'hF2});
    send(pkt, "CFG_06");
  endtask
endclass