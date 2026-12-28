// Missing fragment sequence
// Covers: DROP_07/DROP_08/DROP_09 (interrupted incomplete remote packet)

class missing_fragment_seq extends bird_base_seq;
  function new(string name = "missing_fragment_seq");
    super.new(name);
  endfunction

  virtual task body();
    bird_packet pkt;
    pkt = build_remote_fragment(policy, 5'd3, 5'd1, '{8'h31});
    send(pkt, "f1");
    pkt = build_remote_fragment(policy, 5'd3, 5'd2, '{8'h32});
    send(pkt, "f2");
    pkt = build_remote_fragment(policy, 5'd3, 5'd5, '{8'h35});
    send(pkt, "f5");
    pkt = build_remote_fragment(policy, 5'd3, 5'd4, '{8'h34});
    send(pkt, "f4");


    pkt = build_remote_fragment(policy, 5'd4, 5'd1, '{8'h41});
    send(pkt, "new_seq");
  endtask
endclass