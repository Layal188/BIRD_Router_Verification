// ============================================================
// BIRD generator — sequences put packets into mb_user
// ============================================================

class bird_generator;
  mailbox #(bird_packet) mb_user;
  bird_packet last_pkt; // held until coverage samples, then cleared by bird_env

  function new(mailbox #(bird_packet) mb_user_i);
    mb_user = mb_user_i;
  endfunction

  task transmit(input bird_packet pkt);
    last_pkt = pkt;
    mb_user.put(pkt);
    // Block until run_coverage() samples and clears last_pkt.
    wait (last_pkt == null);
  endtask

endclass
