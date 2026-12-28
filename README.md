# BIRD Router Verification

A class-based SystemVerilog testbench for **BIRD (Birzeit Integrated Router Design)**. The [router model](design/bird.sv) accepts an 8-bit input stream and samples a 32-bit configuration word on the first payload byte. Local traffic leaves as bytes with a CRC. Remote traffic is reassembled from fragments and sent as 32-bit words. Invalid packets increment a drop counter.

## Verification approach

The testbench uses directed scenarios and constrained-random packets. The driver sends transactions through the [interface](verif/if/bird_if.sv). The [scoreboard](verif/env/bird_scoreboard.sv) predicts the expected output from the input transactions and compares it with transfers captured by the monitor.

For example, [test 20](verif/tests/test_local_backpressure.sv) holds `local_rdy` low while a packet is pending. It checks that output data stays stable and no transfer occurs during the stall. After releasing the stall, it compares the received bytes with the expected payload and CRC and checks the drop counter.

The [functional coverage model](verif/env/bird_coverage.sv) tracks traffic type, payload length, sequence and fragment numbers, the cross of traffic type and length, and stalls on both outputs.

## Test selection

The [testbench entry point](verif/tb/bird_test.sv) selects one of 31 [tests](verif/tests) using `+TEST_ID`. The [test plan](TestPlan.xlsx) maps requirements to scenarios.

| ID | Area | Examples |
|----|------|----------|
| 1–2 | Local / drop | smoke local, seq=0 drop |
| 3–8 | Remote | single fragment, reassembly, max frags, CRC |
| 9–13 | Invalid cfg / drop counter | DROP_01–06, counter wrap |
| 14–16 | Boundaries | payload, frag, seq |
| 17–21 | Protocol | cfg sampling, handshake, backpressure |
| 22–26 | Local traffic | basic, CRC, max, multiple, order |
| 27–30 | Reset | mid-packet, recovery |
| 31 | Remote max payload | 255-byte remote fragment |

## How to run (VCS)

Run all commands from the **repository root** (folder with `flist.f`).

### 1. Compile

```bash
vcs -full64 -sverilog -debug_access+all -timescale=1ns/1ps -f flist.f -o simv \
    -cm line+cond+fsm+tgl+branch+assert
```

### 2. Run one test

```bash
./simv +TEST_ID=1
```

Use `TEST_ID=1` … `31` for a single test, or `TEST_ID=0` to run all tests in one simulation.

### 3. Run all 31 tests (for coverage merge)

```bash
for i in $(seq 1 31); do
  echo "========== TEST_ID=$i =========="
  ./simv +TEST_ID=$i -cm line+cond+fsm+tgl+branch+assert -cm_name test_$i
done
```

### 4. Coverage report

```bash
urg -dir simv.vdb -report coverage_report
```

### 5. View in Verdi

```bash
verdi -cov -covdir simv.vdb &
```
