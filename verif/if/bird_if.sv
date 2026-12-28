// ============================================================
// BIRD Interface:interfaces, clocking blocks, modports
// ============================================================

interface bird_if (input logic clk);

  logic        rst_n;

  logic        in_vld;
  logic        in_rdy;
  logic [7:0]  data_in;
  logic [31:0] cfg;

  logic [15:0] drop_cnt;

  logic        local_vld;
  logic        local_rdy;
  logic [7:0]  data_local;

  logic        remote_vld;
  logic        remote_rdy;
  logic [31:0] data_remote;

  clocking drv_cb @(negedge clk);
    default input #1step output #0;
    input rst_n;
    output in_vld;
    output data_in;
    output cfg;

    input in_rdy;

 endclocking
  clocking mon_cb @(posedge clk);
    default input #1step output #0;
    input rst_n;
    input in_vld;
    input in_rdy;
    input data_in;
    input cfg;

    input local_vld;
    input local_rdy;
    input data_local;

    input remote_vld;
    input remote_rdy;
    input data_remote;

    input drop_cnt;

endclocking
  modport DUT (
    input  clk, rst_n,
    input  in_vld, data_in, cfg,
    output in_rdy,
    output drop_cnt,
    output local_vld, data_local,
    input  local_rdy,
    output remote_vld, data_remote,
    input  remote_rdy
  );

  modport TB (
    output rst_n,
    output local_rdy,
    output remote_rdy,
    input  in_rdy,
    clocking drv_cb,
    clocking mon_cb
  );

endinterface
