// ============================================================
// BIRD functional coverage collector
// ============================================================

class bird_coverage;
  virtual bird_if.TB vif;

  covergroup cg_bird_stimulus with function sample(bird_packet p);
    type_option.comment = "BIRD test-plan stimulus: cfg fields per packet";
    option.name         = "BIRD_Stimulus_Coverage";
    option.per_instance = 0;

    cp_type: coverpoint p.traffic_type {
      bins b_local  = {0};
      bins b_remote = {1};
    }

    cp_len: coverpoint p.payload_len {
      bins b_zero  = {0};
      bins b_min   = {1};
      bins b_max   = {255};
      bins b_range = {[2:254]};
    }

    cp_seq: coverpoint p.seq_num {
      bins b_zero  = {0};
      bins b_range = {[1:31]};
    }

    cp_frag: coverpoint p.frag_num {
      bins b_zero  = {0};
      bins b_range = {[1:31]};
    }

    cross_type_len: cross cp_type, cp_len {
      type_option.comment = "Local/remote vs payload length corners";
    }
  endgroup

  covergroup cg_bird_protocol with function sample(
    bit local_stall,
    bit remote_stall
  );
    type_option.comment = "Output backpressure (PROT_04 local, PROT_05 remote)";
    option.name         = "BIRD_Protocol_Coverage";
    option.per_instance = 0;

    cp_local_stall: coverpoint local_stall {
      bins hit = {1};
    }

    cp_remote_stall: coverpoint remote_stall {
      bins hit = {1};
    }
  endgroup

  function new(virtual bird_if.TB vif_i);
    vif = vif_i;
    cg_bird_stimulus = new();
    cg_bird_protocol = new();
  endfunction

  function void sample_stimulus(bird_packet p);
    if (p == null) return;
    cg_bird_stimulus.sample(p);
  endfunction

  function void sample_protocol();
    bit local_stall;
    bit remote_stall;

    if (!vif.mon_cb.rst_n)
      return;

    local_stall  = (vif.mon_cb.local_vld  && !vif.mon_cb.local_rdy);
    remote_stall = (vif.mon_cb.remote_vld && !vif.mon_cb.remote_rdy);
    cg_bird_protocol.sample(local_stall, remote_stall);
  endfunction

  function real get_stimulus_coverage();
    return cg_bird_stimulus.get_coverage();
  endfunction

  function real get_protocol_coverage();
    return cg_bird_protocol.get_coverage();
  endfunction

  function real get_coverpoint_coverage(string cp_name);
    case (cp_name)
      "cp_type":         return cg_bird_stimulus.cp_type.get_coverage();
      "cp_len":          return cg_bird_stimulus.cp_len.get_coverage();
      "cp_seq":          return cg_bird_stimulus.cp_seq.get_coverage();
      "cp_frag":         return cg_bird_stimulus.cp_frag.get_coverage();
      "cross_type_len":  return cg_bird_stimulus.cross_type_len.get_coverage();
      "cp_local_stall":  return cg_bird_protocol.cp_local_stall.get_coverage();
      "cp_remote_stall": return cg_bird_protocol.cp_remote_stall.get_coverage();
      default:           return 0.0;
    endcase
  endfunction

  function void report();
    $display("[bird_coverage] ---- functional coverage summary ----");
    $display("[bird_coverage] BIRD_Stimulus_Coverage  = %0.2f%%", get_stimulus_coverage());
    $display("[bird_coverage]   cp_type        = %0.2f%%", get_coverpoint_coverage("cp_type"));
    $display("[bird_coverage]   cp_len         = %0.2f%%", get_coverpoint_coverage("cp_len"));
    $display("[bird_coverage]   cp_seq         = %0.2f%%", get_coverpoint_coverage("cp_seq"));
    $display("[bird_coverage]   cp_frag        = %0.2f%%", get_coverpoint_coverage("cp_frag"));
    $display("[bird_coverage]   cross_type_len = %0.2f%%", get_coverpoint_coverage("cross_type_len"));
    $display("[bird_coverage] BIRD_Protocol_Coverage  = %0.2f%%", get_protocol_coverage());
    $display("[bird_coverage]   cp_local_stall  = %0.2f%%", get_coverpoint_coverage("cp_local_stall"));
    $display("[bird_coverage]   cp_remote_stall = %0.2f%%", get_coverpoint_coverage("cp_remote_stall"));
    $display("[bird_coverage] -----------------------------------");
  endfunction
endclass
