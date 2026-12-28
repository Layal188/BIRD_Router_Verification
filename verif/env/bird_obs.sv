// ============================================================
// BIRD monitor observation — one object per interface sample
// ============================================================

typedef enum logic [1:0] {
  BIRD_OBS_LOCAL_BYTE  = 2'd0,
  BIRD_OBS_REMOTE_WORD = 2'd1
} bird_obs_kind_e;

class bird_obs;
  bird_obs_kind_e kind;
  logic [7:0]     local_byte;
  logic [31:0]    remote_word;
  logic [15:0]    drop_cnt;

  function string sprint();
    if (kind == BIRD_OBS_LOCAL_BYTE)
      return $sformatf("obs[LOCAL byte=%02h drop_cnt=%0d]", local_byte, drop_cnt);
  else
      return $sformatf("obs[REMOTE word=%08h drop_cnt=%0d]", remote_word, drop_cnt);
  endfunction
endclass
