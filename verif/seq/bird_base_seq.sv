virtual class bird_base_seq;
  bird_generator gen;
  bird_cfg       policy;
  string         name;
  int unsigned   num_txn = 1;
  bit            verbose = 1'b0;

  function new(string name = "bird_base_seq");
    this.name = name;
  endfunction

  virtual function void apply_policy(bird_packet pkt);
    if (policy == null)
      $fatal(1, "[%s] policy is null — call start(gen, policy) first", name);
    pkt.policy = policy;
  endfunction

  virtual task send(bird_packet pkt, string tag = "TX");
    if (verbose)
      $display("[%s][%s] %s", name, tag, pkt.sprint());
    gen.transmit(pkt);
  endtask

  virtual task start(bird_generator gen_i, bird_cfg policy_i);
    gen    = gen_i;
    policy = policy_i;
    body();
  endtask

  virtual task body(); endtask
endclass
