// Send valid local packets

class bird_send_local_seq extends bird_base_seq;
  byte unsigned directed_payload[$];
  bit           use_directed = 1'b0;

  function new(string name = "send_local_seq");
    super.new(name);
  endfunction

  virtual task body();
    for (int unsigned i = 0; i < num_txn; i++) begin
      bird_packet pkt;
      if (use_directed)
        pkt = build_local_packet(policy, directed_payload);
      else begin
        bird_cfg local_policy = new();
        local_policy.set_local_defaults();
        pkt = new();
        pkt.policy = local_policy;
        if (!pkt.randomize())
          $fatal(1, "[%s] randomize failed", name);
      end
      send(pkt);
    end
  endtask
endclass
