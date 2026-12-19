# AnalogCircuitAI

**English** · [简体中文](./README.zh-CN.md)

A collection of analog and mixed-signal circuit designs. Explore two high-speed analog-to-digital converters (ADCs) through their Spectre netlists, digital RTL, testbenches, and design reports. Each project is also available as a ZIP archive.

## Circuit index

| Project | Architecture | Resolution | Sample rate | Process | Design files |
| --- | --- | ---: | ---: | --- | --- |
| [PS28_R5X](./PS28_R5X/) | Two-way time-interleaved, three-stage pipelined SAR | 12 bits | 4 GS/s | TSMC 28 nm HPC+ | [Report](./PS28_R5X/PS28_R5X_Design_Report.pdf) · [Download ZIP](./PS28_R5X/PS28_R5X_T28HPCplus.zip?raw=1) |
| [PL14_R7D](./PL14_R7D/) | Two-way time-interleaved, four-stage MDAC/flash pipeline | 14 bits | 2.5 GS/s | TSMC 28 nm HPC+ | [Report](./PL14_R7D/04_Report/PL14_R7D_Design_Report.pdf) · [Download ZIP](./PL14_R7D/PL14_R7D_Design.zip?raw=1) |

## Source files and tests

| Project | Top-level Spectre netlist | Digital logic | Testbenches |
| --- | --- | --- | --- |
| PS28_R5X | [adc4g_sync.scs](./PS28_R5X/circuit/adc4g_sync.scs) | [Top level](./PS28_R5X/rtl/adc_core.sv) · [Interleaving calibration](./PS28_R5X/rtl/ti_tracker.sv) · [Redundancy calibration (LMS)](./PS28_R5X/rtl/overlap_lms.sv) | [Full core and individual stages](./PS28_R5X/tests/spectre/) · [RTL replay and self-checks](./PS28_R5X/tests/rtl/) |
| PL14_R7D | [pl14.scs](./PL14_R7D/01_Netlist/pl14.scs) | [Flash encoder](./PL14_R7D/02_RTL/pl14_r7d_encoder.v) · [Alignment and code merging](./PL14_R7D/02_RTL/pl14_r7d_merge.v) | [Full ADC and input buffer](./PL14_R7D/03_Testbenches/) |

## Reading the reports

- **PS28_R5X** covers digital calibration on page 3, ViVA spectra and third-stage decision waveforms on pages 4–6, power consumption and process corners on page 7, and interfaces and simulation instructions on pages 8–9.
- **PL14_R7D** covers input buffering and digital code merging on pages 2–3, spectra, kickback, and buffer performance on pages 4–6, and test conditions and commands on page 7.

Both reports cover schematic-level simulation and digital verification. They include no silicon measurements or post-layout simulations. Check the FFT length, calibration method, and circuits included in the power figures before comparing the two designs.

## Simulation environment

The netlists use Cadence Spectre and TSMC CRN28HPC+ v1.0 2p2a models. Transistor-level simulations require a locally licensed copy of the models. See each project’s README for the model paths. The repository excludes PDK models, raw waveforms, and simulation logs.

The repository uses the [MIT License](./LICENSE). Process models are subject to their own license terms.
