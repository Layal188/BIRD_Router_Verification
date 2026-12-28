// ============================================================
// BIRD Testbench 
// ============================================================

`timescale 1ns/1ps
import bird_pkg::*;

module bird_tb;

  logic clk;
  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end
  bird_if bird_if_i(clk);

  bird dut (
    .clk        (clk),
    .rst_n      (bird_if_i.rst_n),
    .in_vld     (bird_if_i.in_vld),
    .in_rdy     (bird_if_i.in_rdy),
    .data_in    (bird_if_i.data_in),
    .cfg        (bird_if_i.cfg),
    .drop_cnt   (bird_if_i.drop_cnt),
    .local_vld  (bird_if_i.local_vld),
    .local_rdy  (bird_if_i.local_rdy),
    .data_local (bird_if_i.data_local),
    .remote_vld (bird_if_i.remote_vld),
    .remote_rdy (bird_if_i.remote_rdy),
    .data_remote(bird_if_i.data_remote)
  );

  bird_driver  drv;
  bird_monitor mon;

  task automatic check_reset_state();
    if (bird_if_i.local_vld !== 1'b0)
      $error("RST: local_vld should be 0");
    if (bird_if_i.remote_vld !== 1'b0)
      $error("RST: remote_vld should be 0");
    if (bird_if_i.drop_cnt !== 16'd0)
      $error("RST: drop_cnt should be 0, got %0d", bird_if_i.drop_cnt);
    else
      $display("PASS: reset state OK");
  endtask

  task automatic check_drop_cnt(input int unsigned expected);
    if (bird_if_i.drop_cnt !== expected[15:0]) begin
      $error("drop_cnt mismatch: got %0d, expected %0d",
             bird_if_i.drop_cnt, expected);
    end else begin
      $display("PASS: drop_cnt = %0d", expected);
    end
  endtask

  initial begin
    byte unsigned payload[$];
    byte unsigned expected[$];
    logic [7:0]   saved_data;

    $fsdbDumpfile("waves.fsdb");
    $fsdbDumpvars(0, bird_tb);

    bird_if_i.rst_n      = 1'b0;
    bird_if_i.in_vld     = 1'b0;
    bird_if_i.data_in    = 8'h00;
    bird_if_i.cfg        = 32'h0;
    bird_if_i.local_rdy  = 1'b1;
    bird_if_i.remote_rdy = 1'b1;

    drv = new(bird_if_i);
    mon = new(bird_if_i);
    fork mon.run(); join_none

    repeat (3) @(posedge clk);
    bird_if_i.rst_n = 1'b1;
    repeat (2) @(posedge clk);
    check_reset_state();

    // Local packet: 2 payload bytes + 2 CRC bytes
    payload = '{8'hAA, 8'hBB};
    expected = '{8'hAA, 8'hBB, 8'h12, 8'h34};
    drv.send_local_packet(payload, 16'h1234);
    mon.wait_bytes(4);
    mon.check_bytes(expected);

    if (bird_if_i.drop_cnt !== 0)
      $error("drop_cnt should be 0, got %0d", bird_if_i.drop_cnt);
    else
      $display("PASS: drop_cnt stayed 0");

    mon.clear();
    bird_if_i.local_rdy = 1'b1;
    drv.send_invalid_local_packet('{8'hDE, 8'hAD}, 16'hBEEF);
    repeat (20) @(posedge clk);
    check_drop_cnt(1);

    mon.clear();
    bird_if_i.local_rdy = 1'b0;
    bird_if_i.cfg = make_local_cfg(2);
    drv.send_local_packet('{8'h55, 8'h66}, 16'h7788);

    @(posedge bird_if_i.local_vld);
    @(posedge clk);
    if (bird_if_i.local_vld && !bird_if_i.local_rdy)
      saved_data = bird_if_i.data_local;
    else
      $error("PROT_04/05 FAILED: invalid valid/ready state");

    repeat (10) begin
      @(posedge clk);
      if (bird_if_i.local_vld && (bird_if_i.data_local !== saved_data))
        $error("PROT_04/05 FAILED: data changed during stall");
    end
    $display("PASS: PROT_04/05 local data remained stable during stall");

    bird_if_i.local_rdy = 1'b1;
    $finish;
  end

endmodule
