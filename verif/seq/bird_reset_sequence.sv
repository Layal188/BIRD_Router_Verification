// ============================================================
// BIRD reset sequence
// ============================================================

class bird_reset_sequence extends bird_base_seq;

  function new(string name = "seq"); super.new(name);
    
  endfunction

  virtual task body();
    $display("[bird_reset_sequence] Executing reset sequence (no packets sent)");
    #10ns; 
  endtask

endclass
