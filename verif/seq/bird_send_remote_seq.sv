// Send one or more remote fragments

class bird_remote_frag_info;
  logic [4:0]   seq_num;
  logic [4:0]   frag_num;
  byte unsigned payload[$];
endclass

class bird_send_remote_seq extends bird_base_seq;
  bird_remote_frag_info frags[$];
  bit use_directed = 1'b0;

  function new(string name = "send_remote_seq");
    super.new(name);
  endfunction

  virtual task body();
    if (use_directed) begin
      foreach (frags[i]) begin
        bird_packet pkt;
        pkt = build_remote_fragment(policy, frags[i].seq_num,
                                    frags[i].frag_num, frags[i].payload);
        send(pkt);
      end
    end else begin
      for (int unsigned i = 0; i < num_txn; i++) begin
        bird_packet pkt;
        bird_cfg remote_policy = new();
        remote_policy.set_remote_defaults();
        pkt = new();
        pkt.policy = remote_policy;
        if (!pkt.randomize())
          $fatal(1, "[%s] randomize failed", name);
        send(pkt);
      end
    end
  endtask
endclass
