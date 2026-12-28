// Send invalid packets

class bird_send_invalid_seq extends bird_base_seq;
  bird_drop_reason_e drop_reason = BIRD_DROP_REASON_SEQ_ZERO;
  byte unsigned      directed_payload[$];

  function new(string name = "send_invalid_seq");
    super.new(name);
  endfunction

  virtual task body();
    for (int unsigned i = 0; i < num_txn; i++) begin
      bird_packet pkt;
      pkt = build_invalid_packet(policy, drop_reason, directed_payload);
      if (verbose)
        $display("[%s] invalid stimulus reason=%s", name, drop_reason_str(drop_reason));
      send(pkt);
    end
  endtask
endclass
