# AMBA AXI4-Lite Slave IP & SystemVerilog Verification Environment

A synthesizable **AMBA AXI4-Lite Slave** peripheral implemented in **SystemVerilog** with a **self-checking verification testbench** (golden reference memory model and automated scoreboard). Verified via behavioral simulation in **Xilinx Vivado 2025.2 (XSim)**—passing all directed read/write transactions with **0 errors**—and synthesized targeting **Xilinx Artix-7 (`xc7a12ticsg325-1L`)**.

---

## Table of Contents
1. [Project Overview](#project-overview)
2. [Architecture & Protocol Specification](#architecture--protocol-specification)
3. [Register Map & Reset Behavior](#register-map--reset-behavior)
4. [Verification Results](#verification-results)
5. [Synthesis Utilization & Timing Metrics](#synthesis-utilization--timing-metrics)
6. [Simulation, Schematic & Floorplan Views](#simulation-schematic--floorplan-views)
7. [Directory Structure](#directory-structure)
8. [How to Run](#how-to-run)
9. [Tools Used](#tools-used)
10. [Future Work](#future-work)

---

## Project Overview
The **AMBA AXI4-Lite** protocol is a lightweight, single-beat subset of AXI4 commonly used in System-on-Chip (SoC) designs to configure memory-mapped control and status registers.

- **Parameterizable RTL:** Configurable `ADDR_WIDTH` (default `4`) and `DATA_WIDTH` (default `32`) in `axi4_lite_slave.sv`.
- **Full 5-Channel Interface:** Implements independent Write Address (`AW`), Write Data (`W`), Write Response (`B`), Read Address (`AR`), and Read Data (`R`) channels using standard `VALID`/`READY` handshaking.
- **Byte-Level Write Masking:** Supports the 4-bit `WSTRB` strobe bus to selectively update individual 8-bit lanes inside 32-bit slave registers without overwriting adjacent bytes.
- **Self-Checking Verification:** Includes reusable `axi_write` and `axi_read` tasks, a golden reference memory model (`ref_mem`), and an automatic error-counting scoreboard in `tb_axi4_lite.sv`.
- **Complete Front-End Profiling:** Includes behavioral simulation waveforms, elaborated RTL schematic (`215 Cells`, `92 I/O Ports`, `643 Nets`), post-synthesis resource utilization, timing summary, and target device floorplan.

---

## Architecture & Protocol Specification

### 5-Channel AXI4-Lite Interface
- **Write Address (`AW`):** `AWADDR[ADDR_WIDTH-1:0]` (Input), `AWVALID` (Input), `AWREADY` (Output) — carries target write address and address-phase handshake.
- **Write Data (`W`):** `WDATA[DATA_WIDTH-1:0]` (Input), `WSTRB[3:0]` (Input), `WVALID` (Input), `WREADY` (Output) — transfers 32-bit write data with active-high byte-enable strobes (`WSTRB[b]` enables bits `[b*8 +: 8]`).
- **Write Response (`B`):** `BRESP[1:0]` (Output), `BVALID` (Output), `BREADY` (Input) — returns write transaction status (`2'b00` = `OKAY`).
- **Read Address (`AR`):** `ARADDR[ADDR_WIDTH-1:0]` (Input), `ARVALID` (Input), `ARREADY` (Output) — carries target read address and read address handshake.
- **Read Data (`R`):** `RDATA[DATA_WIDTH-1:0]` (Output), `RRESP[1:0]` (Output), `RVALID` (Output), `RREADY` (Input) — returns 32-bit read data and response status (`2'b00` = `OKAY`).

### Handshake Operation
- **Write Path:** On `posedge ACLK`, when `~AWREADY && AWVALID && WVALID && ~BVALID`, the slave asserts `AWREADY` and `WREADY` for one cycle, indexes `slv_reg[AWADDR[3:2]]`, updates enabled byte lanes per `WSTRB`, drives `BRESP <= 2'b00`, and asserts `BVALID`. Once `BVALID && BREADY` is true, `BVALID` clears.
- **Read Path:** Independently of writes, when `~ARREADY && ARVALID && ~RVALID`, the slave asserts `ARREADY` for one cycle, latches `slv_reg[ARADDR[3:2]]` onto `RDATA`, drives `RRESP <= 2'b00`, and asserts `RVALID`. Once `RVALID && RREADY` is true, `RVALID` clears.

---

## Register Map & Reset Behavior
- **`0x0` (`slv_reg[0]`):** 32-bit Read/Write general-purpose register (bytes `0x0`–`0x3`).
- **`0x4` (`slv_reg[1]`):** 32-bit Read/Write general-purpose register (bytes `0x4`–`0x7`).
- **`0x8` (`slv_reg[2]`):** 32-bit Read/Write general-purpose register (bytes `0x8`–`0xB`).
- **`0xC` (`slv_reg[3]`):** 32-bit Read/Write general-purpose register (bytes `0xC`–`0xF`).
- **Reset:** Active-low asynchronous reset (`ARESETn`) clears all four registers and `RDATA` to `32'd0`, sets `BRESP`/`RRESP` to `2'b00`, and deasserts `AWREADY`, `WREADY`, `BVALID`, `ARREADY`, and `RVALID`.

---

## Verification Results

### Testbench (`tb_axi4_lite.sv`)
- Generates a 100 MHz clock (`ACLK`, 10 ns period) and holds `ARESETn` low for 3 cycles before starting transactions.
- `axi_write(addr, data)` performs full write address, write data, and write response handshaking, then updates `ref_mem[addr[3:2]] = data`.
- `axi_read(addr)` performs read address and read data handshaking, compares `RDATA` against `ref_mem[addr[3:2]]` using strict 4-state equality (`!==`), and increments `errors` on any mismatch.
- Dumps `axi4_lite.vcd` for optional external waveform inspection.

### Directed Test Results (Vivado XSim)
| Address | Written Data | Read Data | `BRESP` / `RRESP` | Status |
| :---: | :---: | :---: | :---: | :---: |
| `0x0` | `0xDEAD_0000` | `0xDEAD_0000` | `OKAY` (`2'b00`) | PASS |
| `0x4` | `0xDEAD_0001` | `0xDEAD_0001` | `OKAY` (`2'b00`) | PASS |
| `0x8` | `0xDEAD_0002` | `0xDEAD_0002` | `OKAY` (`2'b00`) | PASS |
| `0xC` | `0xDEAD_0003` | `0xDEAD_0003` | `OKAY` (`2'b00`) | PASS |

```text
==== AXI4-LITE VERIFICATION PASSED (0 ERRORS) ====
$finish called at time : 345 ns
```

---

## Synthesis Utilization & Timing Metrics

**Target Device:** Xilinx Artix-7 (`xc7a12ticsg325-1L`) | **EDA Tool:** Xilinx Vivado 2025.2

### Post-Synthesis Resource Utilization

| Resource | Used | Available | Utilization |
| :--- | :---: | :---: | :---: |
| Slice LUTs | 52 | 8000 | ~1% |
| Slice Registers (Flip-Flops) | 164 | 16000 | ~1% |
| Bonded IOB | 88 | 150 | ~59% |
| BUFGCTRL | 1 | 32 | ~3% |

### Post-Synthesis Timing Summary

| Metric | Setup | Hold |
| :--- | :---: | :---: |
| Worst Slack (WNS / WHS) | `inf` (unconstrained) | `inf` (unconstrained) |
| Total Negative Slack (TNS / THS) | `0.000 ns` | `0.000 ns` |
| Failing Endpoints | 0 | 0 |
| Total Endpoints | 525 | 525 |

> No user-specified XDC clock constraints were applied during this synthesis run.

---

## Simulation, Schematic & Floorplan Views

### Behavioral Simulation Waveform
![Behavioral Simulation Waveform](docs/waveform.png)

### Elaborated RTL Schematic (215 Cells, 92 I/O Ports, 643 Nets)
![Elaborated RTL Schematic](docs/schematic.png)

### Target Device Floorplan (`xc7a12ticsg325-1L`)
![Target Device Floorplan](docs/device_floorplan.png)

---

## Directory Structure

```text
AXI4-Lite-Slave-SV-Verification/
├── axi4_lite_slave.sv
├── tb_axi4_lite.sv
├── docs/
│   ├── waveform.png
│   ├── schematic.png
│   └── device_floorplan.png
└── README.md
```

- `axi4_lite_slave.sv` — Synthesizable AMBA AXI4-Lite Slave RTL in SystemVerilog.
- `tb_axi4_lite.sv` — Self-checking SystemVerilog verification testbench with reference model and scoreboard.
- `docs/waveform.png` — Vivado XSim behavioral simulation waveform.
- `docs/schematic.png` — Vivado elaborated RTL schematic (215 Cells, 92 I/O Ports, 643 Nets).
- `docs/device_floorplan.png` — Artix-7 target device floorplan view.
- `README.md` — Project documentation.

---

## How to Run

1. Launch **Xilinx Vivado 2025.2** and click **Create Project**.
2. Name the project `axi4_lite_verification`, choose **RTL Project**, and select target part `xc7a12ticsg325-1L` (Artix-7).
3. Add `axi4_lite_slave.sv` under **Design Sources** with file type **SystemVerilog**.
4. Add `tb_axi4_lite.sv` under **Simulation Sources (`sim_1`)** with file type **SystemVerilog**.
5. In **Flow Navigator**, click **Run Simulation → Run Behavioral Simulation**.
6. Check the **Tcl Console** for:
   ```text
   ==== AXI4-LITE VERIFICATION PASSED (0 ERRORS) ====
   $finish called at time : 345 ns
   ```
7. Optionally run **RTL Analysis → Open Elaborated Design → Schematic**, **Synthesis → Run Synthesis → Open Synthesized Design → Report Utilization / Report Timing Summary**, and **Window → Device** to inspect the schematic, metrics, and floorplan.

---

## Tools Used

- **HDL / Verification Language:** SystemVerilog
- **EDA Tool:** Xilinx Vivado 2025.2 (XSim Behavioral Simulator, Elaborated RTL Analysis, Synthesis)
- **Target Device:** Xilinx Artix-7 (`xc7a12ticsg325-1L`)
- **Version Control & Documentation:** Git, GitHub, Markdown

---

## Future Work

- Add SystemVerilog Assertions (SVA) to check AXI4-Lite protocol rules (`VALID` and payload stability until `READY`, reset behavior, and response encodings).
- Add constrained-random stimulus and functional coverage (`covergroup`) covering randomized addresses, data, partial `WSTRB` masks, and `BREADY`/`RREADY` backpressure.
- Add XDC clock constraints (`create_clock`) to extract post-synthesis WNS, critical path delay, and maximum operating frequency ($F_{\max}$).
- Extend address decoding to return `SLVERR` (`2'b10`) for unmapped or out-of-range accesses.
