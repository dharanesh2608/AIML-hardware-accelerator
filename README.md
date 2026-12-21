# AI/ML Hardware Accelerator (4-MAC Parallel Architecture)

A modular, FPGA-compatible **AI/ML Hardware Accelerator** written in Verilog HDL and verified in **AMD Vivado 2026.1**.  
Designed from the ground up with clean, single-purpose modules, it computes a 4-neuron neural network layer in parallel:

$$Y = \text{ReLU}(W \cdot X + B)$$

- **Arithmetic:** 8-bit signed fixed-point inputs ($X$), $4\times4$ weights ($W$), and biases ($B$); 24-bit signed accumulation ($Y$)
- **Parallelism:** 4 Multiply-Accumulate (MAC) units + combinational adder tree
- **Latency:** **12 clock cycles** for a full 4-neuron layer ($4\times4$ matrix-vector multiply + bias + ReLU)

---

## Architecture & Design

```mermaid
flowchart LR
    CTRL["Control Unit (5-State FSM)"] -->|mac_clear, mac_en| MAC["4-MAC Parallel Array + Adder Tree"]
    CTRL -->|row_sel, y_wr_en, y_wr_idx| REG["Local Register File (X, W, B, Y)"]
    REG -->|x_vec, w_row_vec| MAC
    MAC -->|sum_out| ADD(("+ Bias"))
    REG -->|b_val| ADD
    ADD --> RELU["Activation Unit (ReLU)"]
    RELU -->|y_wr_data| REG
```

### Module Breakdown

| Module | File | Role |
| :--- | :--- | :--- |
| **`accelerator`** | `accelerator.v` | Top-level integration of control, storage, compute, and activation |
| **`control_unit`** | `control_unit.v` | 5-state FSM (`IDLE → CLEAR → COMPUTE → STORE → DONE`) |
| **`reg_file`** | `reg_file.v` | Local storage for $X[0..3]$, $W[0..3][0..3]$, $B[0..3]$, and $Y[0..3]$ |
| **`mac_array`** | `mac_array.v` | Instantiates 4 parallel `mac_unit`s and sums them via an adder tree |
| **`mac_unit`** | `mac_unit.v` | 8-bit signed multiplier + 24-bit signed accumulator |
| **`activation_relu`** | `activation_relu.v` | Combinational ReLU ($\max(0, x)$) with bypass control (`relu_en`) |

---

## RTL Architecture Diagram

![RTL Architecture](docs/rtl_schematic.png)

---

## Simulation & Functional Verification

All modules were verified independently and end-to-end using self-checking Verilog testbenches in **Vivado Simulator (`xsim` 2026.1)**:

| Testbench | Scope | Status |
| :--- | :--- | :--- |
| `tb_mac_unit.v` | Reset, signed accumulation, hold (`en=0`), clear, `-128 × 127` boundary | Passed |
| `tb_mac_array.v` | 4-lane parallel dot product, multi-cycle accumulation, negative values | Passed |
| `tb_reg_file.v` | Loading $X$, $W$ ($4\times4$), $B$, parallel readback, and $Y$ storage | Passed |
| `tb_accelerator.v` | Full $Y = \text{ReLU}(W \cdot X + B)$ and raw $W \cdot X + B$ verification | Passed |

### End-to-End Test Output (`tb_accelerator`)

Test inputs:
- $X = [1, 2, 3, 4]$
- $W = \begin{bmatrix} 1 & 2 & 3 & 4 \\ -1 & -2 & -3 & -4 \\ 2 & -1 & 0 & 3 \\ 0 & 0 & 0 & 0 \end{bmatrix}$, $B = [5, 2, -4, -10]$

```text
=== Test 1: Y = ReLU(W*X + B) ===
Computation finished in 12 clock cycles after start.
[PASS] Y[0] = 35
[PASS] Y[1] = 0
[PASS] Y[2] = 8
[PASS] Y[3] = 0
=== Test 2: Y = W*X + B (No ReLU) ===
Computation finished in 12 clock cycles after start.
[PASS] Y[0] = 35
[PASS] Y[1] = -28
[PASS] Y[2] = 8
[PASS] Y[3] = -10
--------------------------------------------------
ALL ACCELERATOR TESTS PASSED!
--------------------------------------------------
```

---

## Simulation Waveforms

![Behavioral Simulation Waveform](docs/simulation_waveform.png)

---

## How to Run in Vivado

1. Open `Hardware accelerator.xpr` in **AMD Vivado**.
2. In **Simulation Sources**, set `tb_accelerator.v` as the top module.
3. Click **Run Behavioral Simulation** in the Flow Navigator.
4. Check the **Tcl Console** for `ALL ACCELERATOR TESTS PASSED!` and switch multi-bit waveform signals to **Signed Decimal** radix to inspect results.

---

## Repository Structure

```text
├── Hardware accelerator.xpr
├── Hardware accelerator.srcs/
│   ├── sources_1/new/
│   │   ├── accelerator.v
│   │   ├── control_unit.v
│   │   ├── reg_file.v
│   │   ├── mac_array.v
│   │   ├── mac_unit.v
│   │   └── activation_relu.v
│   └── sim_1/new/
│       ├── tb_accelerator.v
│       ├── tb_mac_array.v
│       ├── tb_mac_unit.v
│       └── tb_reg_file.v
├── docs/
│   ├── rtl_schematic.png
│   └── simulation_waveform.png
├── .gitignore
└── README.md
```
