// ============================================================
// BIRD monitor — samples DUT outputs, builds bird_obs, mailbox put
// ============================================================

class bird_monitor;
  virtual bird_if.TB    vif;
  mailbox #(bird_obs)   mb_mon;
  bit                   stop_req;

  byte unsigned         local_q[$];

  function new(virtual bird_if.TB vif_i, mailbox #(bird_obs) mb_mon_i = null);
    vif      = vif_i;
    mb_mon   = mb_mon_i;
    stop_req = 1'b0;
  endfunction

  function void connect_mb(mailbox #(bird_obs) mb_mon_i);
    mb_mon = mb_mon_i;
  endfunction

  function void stop();
    stop_req = 1'b1;
  endfunction

  function void reset_stop();
    stop_req = 1'b0;
  endfunction

  task run();
    if (mb_mon == null)
      $fatal(1, "[bird_monitor] mailbox not connected — use new(vif, mb) or connect_mb()");

    reset_stop();
    wait (vif.mon_cb.rst_n === 1'b1);

    while (!stop_req) begin
      @(vif.mon_cb);
      sample_and_post();
    end
  endtask

  // Sample local/remote handshakes on mon_cb (posedge) and post bird_obs.
  task automatic sample_and_post();
    bird_obs obs;

    if (vif.mon_cb.local_vld && vif.mon_cb.local_rdy) begin
      obs = new();
      obs.kind       = BIRD_OBS_LOCAL_BYTE;
      obs.local_byte = vif.mon_cb.data_local;
      obs.remote_word = 32'h0;
      obs.drop_cnt   = vif.mon_cb.drop_cnt;
      mb_mon.put(obs);
      local_q.push_back(vif.mon_cb.data_local);
    end

    if (vif.mon_cb.remote_vld && vif.mon_cb.remote_rdy) begin
      obs = new();
      obs.kind        = BIRD_OBS_REMOTE_WORD;
      obs.local_byte  = 8'h00;
      obs.remote_word = vif.mon_cb.data_remote;
      obs.drop_cnt    = vif.mon_cb.drop_cnt;
      mb_mon.put(obs);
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
