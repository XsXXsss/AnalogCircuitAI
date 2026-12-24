# AnalogCircuitAI

[English](./README.md) · **简体中文**

模拟与混合信号电路设计库，收录一款 13 GHz 正交锁相环、两款高速 ADC 和一款精密 ΣΔ ADC。每个项目提供 Spectre 网表、仿真测试台、设计报告和 ZIP 设计包。三个 ADC 项目另附数字 RTL。

## 电路索引

### 频率合成

| 项目 | 架构 | 参考 → 输出 | RMS 抖动 | 核心功耗 | 设计资料 |
| --- | --- | --- | ---: | ---: | --- |
| [PLL13_R6](./PLL13_R6/) | 28 nm 双路径电荷泵 PLL，串联谐振正交 LC 振荡器 | 250 MHz → 13 GHz | 13.85 fs | 58.49 mW | [电路图](./PLL13_R6/02_Schematics/) · [报告](./PLL13_R6/04_Report/PLL13-R6-TT.pdf) · [下载 ZIP](./PLL13_R6/PLL13_R6_Design.zip?raw=1) |

PLL 数据来自 TT、0.90 V、27 °C 原理图仿真。抖动在无外部负载的谐振器差分端测量，积分范围为 10 kHz 至 100 MHz。可直接使用[复算脚本](./PLL13_R6/verify.py)核对两份网表和主要指标，无需 PDK。

### 数据转换器

| 项目 | 架构 | 分辨率 | 采样率 | 工艺 | 设计资料 |
| --- | --- | ---: | ---: | --- | --- |
| [PS28_R5X](./PS28_R5X/) | 双路交织 · 三级流水 SAR | 12 bit | 4 GS/s | TSMC 28 nm HPC+ | [报告](./PS28_R5X/PS28_R5X_Design_Report.pdf) · [下载 ZIP](./PS28_R5X/PS28_R5X_T28HPCplus.zip?raw=1) |
| [PL14_R7D](./PL14_R7D/) | 双路交织 · 四级 MDAC / Flash 流水线 | 14 bit | 2.5 GS/s | TSMC 28 nm HPC+ | [报告](./PL14_R7D/04_Report/PL14_R7D_Design_Report.pdf) · [下载 ZIP](./PL14_R7D/PL14_R7D_Design.zip?raw=1) |
| [SDM32_SP](./SDM32_SP/) | 三级开关电容 ΣΔ · 1 位反馈 | 32 bit | 10 kS/s | SMIC BC018 180 nm | [报告](./SDM32_SP/04_Report/SDM32_SP_Design_Report.pdf) · [下载 ZIP](./SDM32_SP/SDM32_SP_Design.zip?raw=1) |

## 源码导航

| 项目 | Spectre 顶层 | 电路与逻辑 | 测试入口 |
| --- | --- | --- | --- |
| PLL13_R6 | [PLL13_SR_TT_R6.scs](./PLL13_R6/01_Netlist/PLL13_SR_TT_R6.scs) | [晶体管级分频器](./PLL13_R6/02_Schematics/sheets/06_divider.svg) · [采样与复位](./PLL13_R6/02_Schematics/sheets/07_timing.svg) | [PSS、PNoise 与启动](./PLL13_R6/03_Testbenches/) · [数据](./PLL13_R6/05_Results/) |
| PS28_R5X | [adc4g_sync.scs](./PS28_R5X/circuit/adc4g_sync.scs) | [数字顶层](./PS28_R5X/rtl/adc_core.sv) · [交织校准](./PS28_R5X/rtl/ti_tracker.sv) · [冗余位 LMS](./PS28_R5X/rtl/overlap_lms.sv) | [整核与分级](./PS28_R5X/tests/spectre/) · [RTL 回放与自检](./PS28_R5X/tests/rtl/) |
| PL14_R7D | [pl14.scs](./PL14_R7D/01_Netlist/pl14.scs) | [Flash 编码](./PL14_R7D/02_RTL/pl14_r7d_encoder.v) · [对齐与合码](./PL14_R7D/02_RTL/pl14_r7d_merge.v) | [整机与缓冲器](./PL14_R7D/03_Testbenches/) |
| SDM32_SP | [sdm32.scs](./SDM32_SP/01_Netlist/sdm32.scs) | [固定系数抽取器](./SDM32_SP/02_RTL/sdm32_precise.v) · [可选零点与增益校正](./SDM32_SP/02_RTL/sdm32_trim.v) | [SFDR、直流、时序和功耗](./SDM32_SP/03_Testbenches/) |

## 如何阅读报告

- **PLL13_R6** 的第 1 页展示闭环架构、鉴相器和环路滤波器，第 2 页展示串联谐振振荡器与调谐网络，第 3 页给出噪声、杂散、捕获和正交特性。[项目说明](./PLL13_R6/)列出启动初相和仿真步长的影响。

- **PS28_R5X** 的第 3 页介绍数字校准，第 4–6 页给出 ViVA 频谱和第三级判决波形，第 7 页说明功耗与工艺角，第 8–9 页给出接口和复跑方法。
- **PL14_R7D** 的第 2–3 页介绍输入缓冲和数字合码，第 4–6 页给出频谱、回踢与缓冲器特性，第 7 页列出测试条件和命令。
- **SDM32_SP** 的第 1 至 3 页介绍分步关断开关和调制环路，第 4 至 6 页给出抽取器、频谱、静态残差与功耗，第 7 页列出测试条件。[项目说明](./SDM32_SP/)附有 64 个输出码，可在没有工艺模型的情况下复算 123.86 dBc 单音 SFDR。

各报告记录原理图级仿真与数字验证结果，没有硅片实测或版图后仿真数据。各项目的频谱点数、校准方式和功耗统计范围不同，比较指标时请核对各自的测试条件。

## 使用环境

电路采用 Cadence Spectre 网表。PLL13_R6 使用 TSMC 28 nm HPC+ 的 `top_tt` 模型。PS28_R5X 与 PL14_R7D 使用 TSMC CRN28HPC+ v1.0 2p2a 模型，SDM32_SP 使用 SMIC BC018 BCD Epi v1.13 模型。仓库不分发 PDK 模型、原始波形或仿真日志。运行晶体管级测试需要本地授权模型，路径设置见各项目说明。

仓库许可证见 [MIT License](./LICENSE)。工艺模型的使用遵循相应授权。
