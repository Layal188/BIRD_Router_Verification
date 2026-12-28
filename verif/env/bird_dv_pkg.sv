// ============================================================
// BIRD DV package — types, cfg, packet, utils
// ============================================================

package bird_dv_pkg;

  typedef enum logic [1:0] {
    BIRD_ROUTE_DROP   = 2'd0,
    BIRD_ROUTE_LOCAL  = 2'd1,
    BIRD_ROUTE_REMOTE = 2'd2
  } bird_route_e;

  `include "bird_cfg.sv"
  `include "bird_packet.sv"
  `include "bird_pkt_utils.sv"

endpackage
