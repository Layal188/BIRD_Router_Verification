// ============================================================
// Drop test — invalid SEQ_NUM increments drop_cnt
// ============================================================

class bird_test_02_drop_seq_zero extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose         = 1'b1;
    checkpoint_name = "bird_test_02_drop_seq_zero";
  endfunction

  virtual function string get_type_name();
    return "bird_test_02_drop_seq_zero";
  endfunction

  virtual task setup_cfg();
    cfg.set_local_defaults(8'd2);
  endtask

  virtual task run_body();
    bird_send_invalid_seq seq;
    seq = new("drop_seq_zero");
    seq.num_txn      = 1;
    seq.drop_reason  = BIRD_DROP_REASON_SEQ_ZERO;
    seq.directed_payload = '{8'hDE, 8'hAD};
    seq.verbose = verbose;
    seq.start(gen, cfg);
    wait_tx_idle();
    expect_drop("after_seq_zero_drop");
  endtask
endclass

class bird_test_drop_cfg_base extends bird_test_helpers;
  function new(virtual bird_if.TB vif_i);
    super.new(vif_i);
    verbose = 1'b0;
  endfunction

  virtual task setup_cfg();
    cfg.set_local_defaults(8'd2);
    cfg.enable_invalid_cfg();
  endtask

  function automatic bird_packet make_pkt(
    input bit          traffic_type,
    input logic [4:0]  seq_num,
    input logic [4:0]  frag_num,
    input logic [7:0]  payload_len,
    input byte unsigned payload[$],
    input logic [6:0]  rsv1 = 7'd0,
    input logic [2:0]  rsv2 = 3'd0,
    input logic [2:0]  rsv3 = 3'd0
  );
    bird_packet pkt;
    pkt = new();
    pkt.policy       = cfg;
    pkt.traffic_type = traffic_type;
    pkt.seq_num      = seq_num;
    pkt.frag_num     = frag_num;
    pkt.payload_len  = payload_len;
    pkt.rsv1         = rsv1;
    pkt.rsv2         = rsv2;
    pkt.rsv3         = rsv3;
    pkt.payload      = new[payload.size()];
    foreach (payload[i])
      pkt.payload[i] = payload[i];
    finalize_packet(pkt);
    return pkt;
  endfunction

  task send_pkt(
    input bit          traffic_type,
    input logic [4:0]  seq_num,
    input logic [4:0]  frag_num,
    input logic [7:0]  payload_len,
    input byte unsigned payload[$],
    input logic [6:0]  rsv1 = 7'd0,
    input logic [2:0]  rsv2 = 3'd0,
    input logic [2:0]  rsv3 = 3'd0
  );
    send_packet(make_pkt(traffic_type, seq_num, frag_num, payload_len,
                         payload, rsv1, rsv2, rsv3));
  endtask
endclass

