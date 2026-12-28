// Invalid cfg sequence
// Covers: DROP_01 (SEQ_NUM=0), DROP_02 (FRAG_NUM=0), DROP_03 (PAYLOAD_LEN=0)
//         DROP_04 (rsv1 non-zero), DROP_05 (rsv2 non-zero), DROP_06 (rsv3 non-zero)

class invalid_cfg_seq extends bird_base_seq;
  function new(string name = "invalid_cfg_seq");
    super.new(name);
  endfunction

  virtual task body();
    // DROP_01
    send_bad(5'd0, 5'd1, 8'd2, '{8'h10, 8'h11}, "DROP_01");

    // DROP_02
    send_bad(5'd1, 5'd0, 8'd2, '{8'h20, 8'h21}, "DROP_02");

    // DROP_03
    send_bad(5'd1, 5'd1, 8'd0, '{8'h30}, "DROP_03");

    // DROP_03 remote (invalid PAYLOAD_LEN=0 on remote path)
    send_bad_remote(5'd1, 5'd1, 8'd0, '{8'h31}, "DROP_03_remote");

    // DROP_04
    send_bad_rsv(5'd1, 5'd1, 8'd2, '{8'h40, 8'h41}, 7'h01, 3'd0, 3'd0, "DROP_04");

    // DROP_05
    send_bad_rsv(5'd1, 5'd1, 8'd2, '{8'h50, 8'h51}, 7'd0, 3'h1, 3'd0, "DROP_05");

    // DROP_06
    send_bad_rsv(5'd1, 5'd1, 8'd2, '{8'h60, 8'h61}, 7'd0, 3'd0, 3'h1, "DROP_06");
  endtask

  task send_bad(input logic [4:0] seq, input logic [4:0] frag,
                input logic [7:0] plen, input byte unsigned payload[$],
                input string tag);
    bird_packet pkt;
    pkt = build_invalid_packet(policy, BIRD_DROP_REASON_INVALID_CFG, payload);
    // Override
    pkt.seq_num     = seq;
    pkt.frag_num    = frag;
    pkt.payload_len = plen;
    if (plen == 0)
      pkt.payload = new[0];
    else begin
      pkt.payload = new[plen];
      foreach (payload[i])
        pkt.payload[i] = payload[i];
    end
    finalize_packet(pkt);
    send(pkt, tag);
  endtask

  task send_bad_remote(input logic [4:0] seq, input logic [4:0] frag,
                       input logic [7:0] plen, input byte unsigned payload[$],
                       input string tag);
    bird_packet pkt = new();
    pkt.policy       = policy;
    pkt.traffic_type = 1'b1;
    pkt.seq_num      = seq;
    pkt.frag_num     = frag;
    pkt.payload_len  = plen;
    pkt.rsv1         = 7'd0;
    pkt.rsv2         = 3'd0;
    pkt.rsv3         = 3'd0;
    if (plen == 0)
      pkt.payload = new[0];
    else begin
      pkt.payload = new[plen];
      foreach (payload[i])
        pkt.payload[i] = payload[i];
    end
    finalize_packet(pkt);
    send(pkt, tag);
  endtask

  task send_bad_rsv(input logic [4:0] seq, input logic [4:0] frag,
                    input logic [7:0] plen, input byte unsigned payload[$],
                    input logic [6:0] rsv1, input logic [2:0] rsv2,
                    input logic [2:0] rsv3, input string tag);
    bird_packet pkt;
    pkt = new();
    pkt.policy       = policy;
    pkt.traffic_type = 1'b0;
    pkt.seq_num      = seq;
    pkt.frag_num     = frag;
    pkt.payload_len  = plen;
    pkt.rsv1         = rsv1;
    pkt.rsv2         = rsv2;
    pkt.rsv3         = rsv3;
    pkt.payload      = new[payload.size()];
    foreach (payload[i])
      pkt.payload[i] = payload[i];
    finalize_packet(pkt);
    send(pkt, tag);
  endtask
endclass