# Parallel 4-MAC AI/ML Hardware Accelerator (Verilog)

A modular, FPGA-compatible Verilog hardware accelerator that computes a 4-neuron neural network layer:

$$Y = \text{ReLU}(W \cdot X + B)$$

- **Data format:** 8-bit signed fixed-point inputs ($X$), $4\times 4$ weights ($W$), and biases ($B$); 24-bit signed accumulation ($Y$)
- **Parallelism:** 4 MAC units executing simultaneously with an adder tree (12 clock cycles per 4-neuron layer)
- **Target tool:** AMD Vivado 2026.1

## Architecture & Modules

| Module | File | Description |
| :--- | :--- | :--- |
| `accelerator` | `Hardware accelerator.srcs/sources_1/new/accelerator.v` | Top-level integration |
| `control_unit` | `Hardware accelerator.srcs/sources_1/new/control_unit.v` | 5-state FSM (`IDLE → CLEAR → COMPUTE → STORE → DONE`) |
| `reg_file` | `Hardware accelerator.srcs/sources_1/new/reg_file.v` | Local storage for $X$, $W$, $B$, and $Y$ |
| `mac_array` | `Hardware accelerator.srcs/sources_1/new/mac_array.v` | 4 parallel MAC units + combinational adder tree |
| `mac_unit` | `Hardware accelerator.srcs/sources_1/new/mac_unit.v` | Single 8-bit signed multiply-accumulate unit |
| `activation_relu` | `Hardware accelerator.srcs/sources_1/new/activation_relu.v` | Combinational ReLU ($\max(0, x)$) with bypass (`relu_en`) |

## Verification

Self-checking testbenches are located in `Hardware accelerator.srcs/sim_1/new/`:
- `tb_mac_unit.v` — Single MAC unit verification
- `tb_mac_array.v` — 4-lane parallel dot product & multi-cycle accumulation
- `tb_reg_file.v` — Register file load & parallel readback
- `tb_accelerator.v` — End-to-end $Y = W X + B$ verification (with and without ReLU)

### Running in Vivado
1. Open `Hardware accelerator.xpr` in Vivado.
2. Set `tb_accelerator` as the simulation top module.
3. Click **Run Behavioral Simulation** to verify `ALL ACCELERATOR TESTS PASSED!`.
