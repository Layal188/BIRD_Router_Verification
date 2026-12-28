// ============================================================
// BIRD driver — pulls bird_packet from mailbox, drives interface
// ============================================================

class bird_driver;
  virtual bird_if.TB       vif;
  mailbox #(bird_packet)   mb_drv;
  bit                      stop_req;
  bit                      tx_busy;

  function new(virtual bird_if.TB vif_i, mailbox #(bird_packet) mb_drv_i = null);
    vif    = vif_i;
    mb_drv = mb_drv_i;
    stop_req = 1'b0;
    tx_busy  = 1'b0;
  endfunction

  function void connect_mb(mailbox #(bird_packet) mb_drv_i);
    mb_drv = mb_drv_i;
  endfunction

  function void stop();
    stop_req = 1'b1;
  endfunction

  function void reset_stop();
    stop_req = 1'b0;
  endfunction

  task run();
    bird_packet pkt;

    if (mb_drv == null)
      $fatal(1, "[bird_driver] mailbox not connected — use new(vif, mb) or connect_mb()");

    reset_stop();

    @(vif.drv_cb);
    vif.drv_cb.in_vld  <= 1'b0;
    vif.drv_cb.data_in <= 8'h00;

    while (!stop_req) begin
      @(vif.drv_cb);
      if (mb_drv.try_get(pkt)) begin
        tx_busy = 1'b1;
        drive_packet(pkt);
        tx_busy = 1'b0;
      end
    end

    @(vif.drv_cb);
    vif.drv_cb.in_vld  <= 1'b0;
    vif.drv_cb.data_in <= 8'h00;
  endtask

  task automatic drive_packet(input bird_packet pkt);
    if (pkt.payload.size() == 0) return;
    send_byte(pkt.payload[0], 1'b1, pkt.payload.size(), pkt.cfg_word, 1'b1);
    for (int i = 1; i < pkt.payload.size(); i++)
      send_byte(pkt.payload[i], 1'b0, pkt.payload.size(), pkt.cfg_word, 1'b1);
    send_byte(pkt.crc[15:8], 1'b0, pkt.payload.size(), pkt.cfg_word, 1'b1);
    send_byte(pkt.crc[7:0],  1'b0, pkt.payload.size(), pkt.cfg_word, 1'b1);
  endtask

  task automatic send_packet(input bird_packet pkt);
    drive_packet(pkt);
  endtask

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
