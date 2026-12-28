// ============================================================
// BIRD top testbench 
// ============================================================


import bird_dv_pkg::*;
import bird_dv_components_pkg::*;
import bird_test_base_pkg::*;
import bird_pkt_seq_pkg::*;
import bird_tests_pkg::*;

module bird_test;

  logic clk;
  initial clk = 1'b0;
  always #5 clk = ~clk;

  bird_if ifc(clk);

  bird dut (
    .clk        (clk),
    .rst_n      (ifc.rst_n),
    .in_vld     (ifc.in_vld),
    .in_rdy     (ifc.in_rdy),
    .data_in    (ifc.data_in),
    .cfg        (ifc.cfg),
    .drop_cnt   (ifc.drop_cnt),
    .local_vld  (ifc.local_vld),
    .local_rdy  (ifc.local_rdy),
    .data_local (ifc.data_local),
    .remote_vld (ifc.remote_vld),
    .remote_rdy (ifc.remote_rdy),
    .data_remote(ifc.data_remote)
  );

  initial begin
    int unsigned TEST_ID;

    if (!$value$plusargs("TEST_ID=%d", TEST_ID))
      TEST_ID = 0;

    $display("[bird_test] TEST_ID=%0d (0 = run all)", TEST_ID);

    ifc.rst_n      = 1'b0;
    ifc.in_vld     = 1'b0;
    ifc.data_in    = 8'h00;
    ifc.cfg        = 32'h0;
    ifc.local_rdy  = 1'b1;
    ifc.remote_rdy = 1'b1;

    repeat (3) @(posedge clk);
    ifc.rst_n = 1'b1;
    repeat (2) @(posedge clk);

    if (TEST_ID == 0 || TEST_ID == 1) begin
      bird_test_01_smoke_local t1 = new(ifc);
      t1.run();
    end

    if (TEST_ID == 0 || TEST_ID == 2) begin
      bird_test_02_drop_seq_zero t2 = new(ifc);
      t2.run();
    end

    if (TEST_ID == 0 || TEST_ID == 3) begin
      bird_test_03_remote_single t3 = new(ifc);
      t3.run();
    end

    if (TEST_ID == 0 || TEST_ID == 4) begin
      bird_test_04_remote_reassembly t4 = new(ifc);
      t4.run();
    end

    if (TEST_ID == 0 || TEST_ID == 5) begin
      bird_test_05_remote_max_frag t5 = new(ifc);
      t5.run();
    end

    if (TEST_ID == 0 || TEST_ID == 6) begin
      bird_test_06_remote_complete_only t6 = new(ifc);
      t6.run();
    end

    if (TEST_ID == 0 || TEST_ID == 7) begin
      bird_test_07_remote_crc t7 = new(ifc);
      t7.run();
    end

    if (TEST_ID == 0 || TEST_ID == 8) begin
      bird_test_REM_spec_seq_shared_frag_indexed t8 = new(ifc);
      t8.run();
    end

    if (TEST_ID == 0 || TEST_ID == 9) begin
      test_invalid_cfg t9 = new(ifc);
      t9.run();
    end

    if (TEST_ID == 0 || TEST_ID == 10) begin
      test_missing_fragment t10 = new(ifc);
      t10.run();
    end

    if (TEST_ID == 0 || TEST_ID == 11) begin
      test_drop_counter t11 = new(ifc);
      t11.run();
    end

    if (TEST_ID == 0 || TEST_ID == 12) begin
      test_drop_counter_once t12 = new(ifc);
      t12.run();
    end

    if (TEST_ID == 0 || TEST_ID == 13) begin
      test_drop_counter_wrap t13 = new(ifc);
      t13.run();
    end

    if (TEST_ID == 0 || TEST_ID == 14) begin
      test_payload_boundary t14 = new(ifc);
      t14.run();
    end

    if (TEST_ID == 0 || TEST_ID == 15) begin
      test_frag_boundary t15 = new(ifc);
      t15.run();
    end

    if (TEST_ID == 0 || TEST_ID == 16) begin
      test_seq_boundary t16 = new(ifc);
      t16.run();
    end

    if (TEST_ID == 0 || TEST_ID == 17) begin
      test_cfg_sampling t17 = new(ifc);
      t17.run();
    end

    if (TEST_ID == 0 || TEST_ID == 18) begin
      test_handshake t18 = new(ifc);
      t18.run();
    end

    if (TEST_ID == 0 || TEST_ID == 19) begin
      test_input_stability t19 = new(ifc);
      t19.run();
    end

    if (TEST_ID == 0 || TEST_ID == 20) begin
      test_local_backpressure t20 = new(ifc);
      t20.run();
    end

    if (TEST_ID == 0 || TEST_ID == 21) begin
      test_remote_backpressure t21 = new(ifc);
      t21.run();
    end

    if (TEST_ID == 0 || TEST_ID == 22) begin
      test_local_basic t22 = new(ifc);
      t22.run();
    end

    if (TEST_ID == 0 || TEST_ID == 23) begin
      test_local_crc t23 = new(ifc);
      t23.run();
    end

    if (TEST_ID == 0 || TEST_ID == 24) begin
      test_local_max t24 = new(ifc);
      t24.run();
    end

    if (TEST_ID == 0 || TEST_ID == 25) begin
      test_local_multiple t25 = new(ifc);
      t25.run();
    end

    if (TEST_ID == 0 || TEST_ID == 26) begin
      test_local_order t26 = new(ifc);
      t26.run();
    end

    if (TEST_ID == 0 || TEST_ID == 27) begin
      test_reset_mid_local t27 = new(ifc);
      t27.run();
    end

    if (TEST_ID == 0 || TEST_ID == 28) begin
      test_reset_mid_remote t28 = new(ifc);
      t28.run();
    end

    if (TEST_ID == 0 || TEST_ID == 29) begin
      test_reset_recovery t29 = new(ifc);
      t29.run();
    end

    if (TEST_ID == 0 || TEST_ID == 30) begin
      test_reset t30 = new(ifc);
      t30.run();
    end

    if (TEST_ID == 0 || TEST_ID == 31) begin
      test_remote_max t31 = new(ifc);
      t31.run();
    end

    $display("[bird_test] finished TEST_ID=%0d", TEST_ID);
    $finish;
  end

endmodule
