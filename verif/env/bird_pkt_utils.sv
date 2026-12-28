// ============================================================
// BIRD packet 
// ============================================================

typedef enum logic [2:0] {
  BIRD_DROP_REASON_NONE           = 3'd0,
  BIRD_DROP_REASON_SEQ_ZERO       = 3'd1,
  BIRD_DROP_REASON_FRAG_ZERO      = 3'd2,
  BIRD_DROP_REASON_PAYLOAD_ZERO   = 3'd3,
  BIRD_DROP_REASON_RESERVED_BITS  = 3'd4,
  BIRD_DROP_REASON_INVALID_CFG    = 3'd5
} bird_drop_reason_e;

function automatic logic [31:0] build_cfg(
  input bit          traffic_type,
  input logic [4:0]  seq_num,
  input logic [4:0]  frag_num,
  input logic [7:0]  payload_len,
  input logic [6:0]  rsv1 = 7'd0,
  input logic [2:0]  rsv2 = 3'd0,
  input logic [2:0]  rsv3 = 3'd0
);
  return {rsv3, seq_num, rsv2, frag_num, payload_len, rsv1, traffic_type};
endfunction

function automatic logic [31:0] pack_bird_cfg(
  input bit          traffic_type,
  input logic [4:0]  seq_num,
  input logic [4:0]  frag_num,
  input logic [7:0]  payload_len,
  input logic [6:0]  rsv1 = 7'd0,
  input logic [2:0]  rsv2 = 3'd0,
  input logic [2:0]  rsv3 = 3'd0
);
  return build_cfg(traffic_type, seq_num, frag_num, payload_len, rsv1, rsv2, rsv3);
endfunction

function automatic bit bird_cfg_invalid(input logic [31:0] c);
  if (c[7:1]   != 7'd0)   return 1'b1;
  if (c[23:21] != 3'd0)   return 1'b1;
  if (c[31:29] != 3'd0)   return 1'b1;
  if (c[15:8]  == 8'd0)   return 1'b1;
  if (c[0] == 1'b0) begin
    if (c[28:24] != 5'd1) return 1'b1;
    if (c[20:16] != 5'd1) return 1'b1;
  end else begin
    if (c[28:24] == 5'd0) return 1'b1;
    if (c[20:16] == 5'd0) return 1'b1;
  end
  return 1'b0;
endfunction

function automatic string classify_invalid_cfg(input logic [31:0] c);
  if (c[28:24] == 5'd0) return "SEQ_NUM == 0";
  if (c[20:16] == 5'd0) return "FRAG_NUM == 0";
  if (c[15:8]  == 8'd0) return "PAYLOAD_LEN == 0";
  if (c[7:1] != 7'd0 || c[23:21] != 3'd0 || c[31:29] != 3'd0)
    return "reserved bits non-zero";
  if (c[0] == 1'b0) begin
    if (c[28:24] != 5'd1) return "local SEQ_NUM != 1";
    if (c[20:16] != 5'd1) return "local FRAG_NUM != 1";
  end
  return "invalid cfg";
endfunction

function automatic logic [31:0] make_local_cfg(input int unsigned len);
  return build_cfg(1'b0, 5'd1, 5'd1, len[7:0]);
endfunction

function automatic logic [31:0] make_invalid_cfg(input int unsigned len);
  return build_cfg(1'b0, 5'd0, 5'd1, len[7:0]);
endfunction

function automatic logic [15:0] calc_crc(input byte unsigned bytes[$]);
  return crc16_ccitt_bytes(bytes);
endfunction

function automatic logic [15:0] crc16_ccitt_bytes(input byte unsigned bytes[$]);
  logic [15:0] crc;
  crc = 16'hFFFF;
  foreach (bytes[i]) begin
    crc ^= {bytes[i], 8'h00};
    for (int b = 0; b < 8; b++) begin
      if (crc[15]) crc = (crc << 1) ^ 16'h1021;
      else         crc = (crc << 1);
    end
  end
  return crc;
endfunction

function automatic void pack_bytes_to_words(
  input  byte unsigned bytes[$],
  ref    logic [31:0]  wq[$]
);
  int i;
  i = 0;
  wq.delete();
  while (i < bytes.size()) begin
    logic [31:0] w;
    w = 32'h0;
    for (int k = 0; k < 4; k++) begin
      if (i < bytes.size()) begin
        w[8*k +: 8] = bytes[i];
        i++;
      end
    end
    wq.push_back(w);
  end
endfunction

function automatic void calc_remote_exp_words(
  input  byte unsigned merged[$],
  ref    logic [31:0]  exp_wq[$]
);
  logic [15:0] crc;
  exp_wq.delete();
  crc = crc16_ccitt_bytes(merged);
  pack_bytes_to_words(merged, exp_wq);
  exp_wq.push_back({16'h0000, crc});
endfunction

function automatic void finalize_packet(ref bird_packet pkt);
  pkt.cfg_word = pkt.pack_cfg();
  pkt.crc      = crc16_ccitt_bytes(pkt.payload);
endfunction

function automatic bird_packet build_local_packet(
  input bird_cfg       policy,
  input byte unsigned  payload[$]
);
  int unsigned plen;
  bird_packet pkt = new();
  plen            = payload.size();
  pkt.policy      = policy;
  pkt.traffic_type = 1'b0;
  pkt.seq_num     = 5'd1;
  pkt.frag_num    = 5'd1;
  pkt.rsv1        = 7'd0;
  pkt.rsv2        = 3'd0;
  pkt.rsv3        = 3'd0;
  pkt.payload_len = plen[7:0];
  pkt.payload     = new[plen];
  foreach (payload[i])
    pkt.payload[i] = payload[i];
  finalize_packet(pkt);
  return pkt;
endfunction

function automatic bird_packet build_remote_fragment(
  input bird_cfg       policy,
  input logic [4:0]    seq_num,
  input logic [4:0]    frag_num,
  input byte unsigned  payload[$]
);
  int unsigned plen;
  bird_packet pkt = new();
  plen             = payload.size();
  pkt.policy       = policy;
  pkt.traffic_type = 1'b1;
  pkt.seq_num      = seq_num;
  pkt.frag_num     = frag_num;
  pkt.rsv1         = 7'd0;
  pkt.rsv2         = 3'd0;
  pkt.rsv3         = 3'd0;
  pkt.payload_len  = plen[7:0];
  pkt.payload      = new[plen];
  foreach (payload[i])
    pkt.payload[i] = payload[i];
  finalize_packet(pkt);
  return pkt;
endfunction

function automatic bird_packet build_invalid_packet(
  input bird_cfg          policy,
  input bird_drop_reason_e reason,
  input byte unsigned     payload[$] = '{8'hDE, 8'hAD}
);
  int unsigned plen;
  bird_packet pkt = new();
  plen             = payload.size();
  pkt.policy       = policy;
  pkt.traffic_type = 1'b0;
  pkt.seq_num      = 5'd1;
  pkt.frag_num     = 5'd1;
  pkt.rsv1         = 7'd0;
  pkt.rsv2         = 3'd0;
  pkt.rsv3         = 3'd0;
  pkt.payload_len  = plen[7:0];
  pkt.payload      = new[plen];
  foreach (payload[i])
    pkt.payload[i] = payload[i];

  unique case (reason)
    BIRD_DROP_REASON_SEQ_ZERO:      pkt.seq_num = 5'd0;
    BIRD_DROP_REASON_FRAG_ZERO:     pkt.frag_num = 5'd0;
    BIRD_DROP_REASON_PAYLOAD_ZERO: begin
      pkt.payload_len = 8'd0;
      pkt.payload     = new[0];
    end
    BIRD_DROP_REASON_RESERVED_BITS: pkt.rsv1 = 7'h7F;
    default:                        pkt.seq_num = 5'd0;
  endcase

  if (pkt.payload.size() == 0 && reason != BIRD_DROP_REASON_PAYLOAD_ZERO) begin
    pkt.payload = new[2];
    pkt.payload[0] = 8'hDE;
    pkt.payload[1] = 8'hAD;
    pkt.payload_len = 8'd2;
  end

  finalize_packet(pkt);
  return pkt;
endfunction

function automatic string drop_reason_str(input bird_drop_reason_e reason);
  unique case (reason)
    BIRD_DROP_REASON_SEQ_ZERO:      return "SEQ_NUM == 0";
    BIRD_DROP_REASON_FRAG_ZERO:     return "FRAG_NUM == 0";
    BIRD_DROP_REASON_PAYLOAD_ZERO:  return "PAYLOAD_LEN == 0";
    BIRD_DROP_REASON_RESERVED_BITS: return "reserved bits non-zero";
    BIRD_DROP_REASON_INVALID_CFG:   return "invalid cfg";
    default:                        return "none";
  endcase
endfunction

function automatic bird_route_e calc_route(input bird_packet pkt);
  if (bird_cfg_invalid(pkt.cfg_word))
    return BIRD_ROUTE_DROP;
  if (pkt.traffic_type == 1'b0)
    return BIRD_ROUTE_LOCAL;
  return BIRD_ROUTE_REMOTE;
endfunction

function automatic bit calc_expect_drop(input bird_packet pkt);
  return bird_cfg_invalid(pkt.cfg_word);
endfunction

function automatic void calc_local_exp_bytes(
  input  bird_packet pkt,
  ref    byte unsigned exp_bytes[$]
);
  exp_bytes.delete();
  if (bird_cfg_invalid(pkt.cfg_word))
    return;
  foreach (pkt.payload[i])
    exp_bytes.push_back(pkt.payload[i]);
  exp_bytes.push_back(pkt.crc[15:8]);
  exp_bytes.push_back(pkt.crc[7:0]);
endfunction

function automatic void calc_remote_exp_words_pkt(
  input  bird_packet pkt,
  ref    logic [31:0]  exp_wq[$]
);
  byte unsigned merged[$];
  merged.delete();
  if (bird_cfg_invalid(pkt.cfg_word) || pkt.frag_num != 5'd1)
    return;
  foreach (pkt.payload[i])
    merged.push_back(pkt.payload[i]);
  calc_remote_exp_words(merged, exp_wq);
endfunction
