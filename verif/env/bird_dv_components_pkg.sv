// ============================================================
// BIRD DV components package — agent, driver, monitor, checker, env
// ============================================================

package bird_dv_components_pkg;

  import bird_dv_pkg::*;

  `include "bird_obs.sv"
  `include "bird_generator.sv"
  `include "bird_driver.sv"
  `include "bird_cfg_driver.sv"
  `include "bird_monitor.sv"
  `include "bird_checker.sv"
  `include "bird_scoreboard.sv"
  `include "bird_coverage.sv"
  `include "bird_agent.sv"
  `include "bird_env.sv"

endpackage
