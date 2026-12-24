# AnalogCircuitAI

**English** · [简体中文](./README.zh-CN.md)

Explore a 13 GHz quadrature PLL, two high-speed ADCs and a precision delta-sigma ADC. Each project includes Spectre netlists, testbenches, a design report and a ZIP archive. The ADC projects also include digital RTL.

## Circuit index

### Frequency synthesis

| Project | Architecture | Reference → Output | RMS jitter | Core power | Design files |
| --- | --- | --- | ---: | ---: | --- |
| [PLL13_R6](./PLL13_R6/README.en.md) | 28 nm dual-path charge-pump PLL with a series-resonant quadrature LC VCO | 250 MHz → 13 GHz | 13.85 fs | 58.49 mW | [Schematics](./PLL13_R6/02_Schematics/) · [Report](./PLL13_R6/04_Report/PLL13-R6-TT.pdf) · [Download ZIP](./PLL13_R6/PLL13_R6_Design.zip?raw=1) |

PLL results are schematic simulations at TT, 0.90 V and 27 °C. Jitter is integrated from 10 kHz to 100 MHz at the unloaded resonator outputs. The [verification script](./PLL13_R6/verify.py) checks the two netlists and reproduces the metrics without a PDK.

### Data converters

| Project | Architecture | Resolution | Sample rate | Process | Design files |
| --- | --- | ---: | ---: | --- | --- |
| [PS28_R5X](./PS28_R5X/) | Two-way time-interleaved, three-stage pipelined SAR | 12 bits | 4 GS/s | TSMC 28 nm HPC+ | [Report](./PS28_R5X/PS28_R5X_Design_Report.pdf) · [Download ZIP](./PS28_R5X/PS28_R5X_T28HPCplus.zip?raw=1) |
| [PL14_R7D](./PL14_R7D/) | Two-way time-interleaved, four-stage MDAC/flash pipeline | 14 bits | 2.5 GS/s | TSMC 28 nm HPC+ | [Report](./PL14_R7D/04_Report/PL14_R7D_Design_Report.pdf) · [Download ZIP](./PL14_R7D/PL14_R7D_Design.zip?raw=1) |
| [SDM32_SP](./SDM32_SP/) | Third-order switched-capacitor delta-sigma ADC, 1-bit feedback | 32-bit output | 10 kS/s | SMIC BC018 180 nm | [Report](./SDM32_SP/04_Report/SDM32_SP_Design_Report.pdf) · [Download ZIP](./SDM32_SP/SDM32_SP_Design.zip?raw=1) |

## Source files and tests

| Project | Top-level Spectre netlist | Circuit and logic | Testbenches |
| --- | --- | --- | --- |
| PLL13_R6 | [PLL13_SR_TT_R6.scs](./PLL13_R6/01_Netlist/PLL13_SR_TT_R6.scs) | [Transistor-level divider](./PLL13_R6/02_Schematics/sheets/06_divider.svg) · [Sampling and reset](./PLL13_R6/02_Schematics/sheets/07_timing.svg) | [PSS, PNoise and startup](./PLL13_R6/03_Testbenches/) · [Data](./PLL13_R6/05_Results/) |
| PS28_R5X | [adc4g_sync.scs](./PS28_R5X/circuit/adc4g_sync.scs) | [Top level](./PS28_R5X/rtl/adc_core.sv) · [Interleaving calibration](./PS28_R5X/rtl/ti_tracker.sv) · [Redundancy calibration (LMS)](./PS28_R5X/rtl/overlap_lms.sv) | [Full core and individual stages](./PS28_R5X/tests/spectre/) · [RTL replay and self-checks](./PS28_R5X/tests/rtl/) |
| PL14_R7D | [pl14.scs](./PL14_R7D/01_Netlist/pl14.scs) | [Flash encoder](./PL14_R7D/02_RTL/pl14_r7d_encoder.v) · [Alignment and code merging](./PL14_R7D/02_RTL/pl14_r7d_merge.v) | [Full ADC and input buffer](./PL14_R7D/03_Testbenches/) |
| SDM32_SP | [sdm32.scs](./SDM32_SP/01_Netlist/sdm32.scs) | [Fixed decimator](./SDM32_SP/02_RTL/sdm32_precise.v) · [Optional trim](./SDM32_SP/02_RTL/sdm32_trim.v) | [SFDR, DC, timing and power](./SDM32_SP/03_Testbenches/) |

## Reading the reports

- **PLL13_R6** shows the closed loop, detector and filter on page 1, the series-resonant oscillator and tuning on page 2, and noise, spurs, acquisition and quadrature on page 3. The [project notes](./PLL13_R6/README.en.md) document sensitivity to startup phase and the time step.

- **PS28_R5X** covers digital calibration on page 3, ViVA spectra and third-stage decision waveforms on pages 4–6, power consumption and process corners on page 7, and interfaces and simulation instructions on pages 8–9.
- **PL14_R7D** covers input buffering and digital code merging on pages 2–3, spectra, kickback, and buffer performance on pages 4–6, and test conditions and commands on page 7.
- **SDM32_SP** covers the sampler and modulator on pages 1-3, decimation and simulated performance on pages 4-6, and test coverage on page 7. The [project README](./SDM32_SP/) includes 64 output codes for reproducing the 123.86 dBc single-tone SFDR result without a PDK.

The reports cover schematic-level simulation and digital verification. They include no silicon measurements or post-layout simulations. Check the FFT length, calibration method, and circuits included in the power figures before comparing designs.

## Simulation environment

The netlists use Cadence Spectre. PLL13_R6 uses TSMC 28 nm HPC+ at `top_tt`. PS28_R5X and PL14_R7D use TSMC CRN28HPC+ v1.0 2p2a models. SDM32_SP uses SMIC BC018 BCD Epi v1.13 models. Transistor-level simulations require locally licensed models. See each project’s README for the model paths. The repository excludes PDK models, raw waveforms, and simulation logs.

The repository uses the [MIT License](./LICENSE). Process models are subject to their own license terms.
