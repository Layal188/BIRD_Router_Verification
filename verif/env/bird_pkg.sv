// ============================================================
// BIRD Verification Package
// ============================================================

package bird_pkg;


  // Pack cfg fields into the 32-bit word driven on the first packet byte.
  // Layout: {rsv[31:29], seq[28:24], rsv[23:21], frag[20:16],
  //          payload_len[15:8], rsv[7:1], traffic_type[0]}
  function automatic logic [31:0] pack_bird_cfg(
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

  function automatic logic [31:0] make_local_cfg(input int unsigned len);
    return pack_bird_cfg(1'b0, 5'd1, 5'd1, len[7:0]);
  endfunction

  function automatic logic [31:0] make_invalid_cfg(input int unsigned len);
    return pack_bird_cfg(1'b0, 5'd0, 5'd1, len[7:0]);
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

  `include "bird_cfg.sv"
  `include "bird_packet.sv"

  class bird_driver;
    virtual bird_if.TB vif;

    function new(input virtual bird_if.TB vif);
      this.vif = vif;
    endfunction

    task automatic send_byte(input logic [7:0] b, input bit first_payload,
                             input int unsigned payload_len,
                             input logic [31:0] cfg_word = '0,
                             input bit use_cfg = 0);
      @(vif.drv_cb);
      vif.drv_cb.in_vld  <= 1'b1;
      vif.drv_cb.data_in <= b;
      if (first_payload)
        vif.drv_cb.cfg <= use_cfg ? cfg_word : make_local_cfg(payload_len);
      @(vif.drv_cb);
      vif.drv_cb.in_vld  <= 1'b0;
      vif.drv_cb.data_in <= 8'h00;
    endtask

    task automatic send_packet(input bird_packet pkt);
      if (pkt.payload.size() == 0) return;
      send_byte(pkt.payload[0], 1'b1, pkt.payload.size(), pkt.cfg_word, 1'b1);
      for (int i = 1; i < pkt.payload.size(); i++)
        send_byte(pkt.payload[i], 1'b0, pkt.payload.size(), pkt.cfg_word, 1'b1);
      send_byte(pkt.crc[15:8], 1'b0, pkt.payload.size(), pkt.cfg_word, 1'b1);
      send_byte(pkt.crc[7:0],  1'b0, pkt.payload.size(), pkt.cfg_word, 1'b1);
    endtask

    task automatic send_local_packet(input byte unsigned payload[$],
                                     input logic [15:0] crc);
      if (payload.size() == 0) return;
      send_byte(payload[0], 1'b1, payload.size());
      for (int i = 1; i < payload.size(); i++)
        send_byte(payload[i], 1'b0, payload.size());
      send_byte(crc[15:8], 1'b0, payload.size());
      send_byte(crc[7:0],  1'b0, payload.size());
    endtask

    task automatic send_invalid_local_packet(input byte unsigned payload[$],
                                             input logic [15:0] crc);
      logic [31:0] bad_cfg;
      if (payload.size() == 0) return;
      bad_cfg = make_invalid_cfg(payload.size());
      send_byte(payload[0], 1'b1, payload.size(), bad_cfg, 1'b1);
      for (int i = 1; i < payload.size(); i++)
        send_byte(payload[i], 1'b0, payload.size(), bad_cfg, 1'b1);
      send_byte(crc[15:8], 1'b0, payload.size(), bad_cfg, 1'b1);
      send_byte(crc[7:0],  1'b0, payload.size(), bad_cfg, 1'b1);
    endtask
  endclass

  class bird_monitor;
    virtual bird_if.TB vif;
    byte unsigned local_q[$];

    function new(input virtual bird_if.TB vif);
      this.vif = vif;
    endfunction

    task run();
      forever begin
        @(vif.mon_cb);
        if (vif.mon_cb.local_vld && vif.mon_cb.local_rdy)
          local_q.push_back(vif.mon_cb.data_local);
      end
    endtask

    task wait_bytes(input int unsigned n, input int timeout = 1000);
      int cycles = 0;
      while (local_q.size() < n) begin
        @(vif.mon_cb);
        cycles++;
        if (cycles > timeout) begin
          $error("Monitor timeout: expected %0d bytes, got %0d", n, local_q.size());
          return;
        end
      end
    endtask

    function void check_bytes(input byte unsigned expected[$]);
      if (local_q.size() != expected.size()) begin
        $error("Byte count mismatch: got %0d, expected %0d",
               local_q.size(), expected.size());
        return;
      end
      foreach (expected[i]) begin
        if (local_q[i] !== expected[i]) begin
          $error("Byte[%0d] mismatch: got %02h, expected %02h",
                 i, local_q[i], expected[i]);
          return;
        end
      end
      $display("PASS: local output matches expected (payload + CRC)");
    endfunction

    function void clear();
      local_q.delete();
    endfunction
  endclass

endpackage
