# PLL13 R6 · 13 GHz 串联谐振正交锁相环

**简体中文** · [English](./README.en.md)　|　[八张电路图](./02_Schematics/) · [分层网表](./01_Netlist/PLL13_SR_TT_R6.scs) · [三页图版 PDF](./04_Report/PLL13-R6-TT.pdf) · [下载设计包](https://github.com/XsXXsss/AnalogCircuitAI/blob/main/PLL13_R6/PLL13_R6_Design.zip?raw=1)

250 MHz 参考经 52 倍频产生 13 GHz 差分 I/Q 输出。R6 采用电阻放电式时间放大鉴相器（RD-TAPFD）、采样双路径环路滤波器和四相串联谐振 LC 振荡器。电路参考 [D. Sun 等，ISSCC 2025，论文 19.11](https://doi.org/10.1109/ISSCC49661.2025.10904662)，按 TSMC 28 nm HPC+ 重新设计了器件尺寸、偏置和调谐网络。

![闭环信号路径、采样时序控制、比例和积分两条调谐路径，以及 4 × 13 反馈分频](./04_Report/architecture.png)

## TT 结果与论文对照

| 指标 | R6 · 28 nm 原理图仿真 | 论文 · 65 nm 芯片实测 |
| --- | ---: | ---: |
| 输出频率 | 13.000 GHz | 13 GHz |
| RMS 抖动，10 kHz 至 100 MHz | **13.85 fs** | 15.8 fs |
| 参考杂散，载波两侧 ±250 MHz | **−110.17 dBc** | −98.5 dBc |
| PLL 功耗 | **58.49 mW** | 79.53 mW |
| FoM<sub>J</sub> | −259.50 dB | −257.0 dB |

R6 的稳态数据取自 TT、0.90 V、27 °C 的 Spectre PSS 和 PM PNoise。参考源采用 12 ps 半正弦边沿，未叠加外部时钟或电源噪声。I/Q 在高阻谐振节点 E 读取。功耗包括偏置、取样缓冲和分频器，外部参考源与带负载的输出驱动器除外。工艺、负载和验证方式不同，表中数据只能在各自条件下解读。

- **相位噪声与正交性**　I、Q 两路抖动分别为 13.8530 和 13.8536 fs。Q 超前 I 90.020°，幅度差 +0.020 dB。独立振荡器在 1 MHz 频偏处为 −126.55 dBc/Hz。[闭环数据](./05_Results/TT.json) · [振荡器数据](./05_Results/rf.json)
- **步长敏感性**　PSS 最大步长从 0.20 ps 改为 0.18 ps 时，最差参考边带为 −109.52 dBc。瞬态的结果随窗口变化，0.25 ps 步长、16–80 ns Hann 窗下为 −98.475 dBc，略高于论文值。[各窗口和边带](./05_Results/transient_spurs.csv)
- **捕获与调谐**　固定电源、预置滤波器和计数器、100 µV 差分扰动下，参考延迟为 1.042 ns 时从 224 ns 起满足 ±10 ppm 等锁定条件，保持至 780 ns。延迟改为 1.040 ns 后，到 1.05 µs 仍未满足。固定 `vp = vt = 0.45 V` 扫描 [16 个粗调码](./05_Results/tuning.csv)，频率从 13.437 单调降至 12.591 GHz。任意初相捕获和相邻码连续覆盖仍待验证。

本项目仅验证了原理图 TT 工作点。未进行版图寄生提取、EMX、电压可靠性、失配或其他工艺角签核。

## 从哪里看电路

![I+ 支路的双 NMOS 驱动、串联谐振线圈、调谐节点和四相反馈关系](./04_Report/sr_vco.png)

从 `Muip` 和 `Mlip` 的公共节点 `oip` 出发，经过 `Rpip` 和主线圈 `Lip` 到达 `dip`。副线圈 `Lsip` 的两端分别是 RF 输出 `ip` 和调谐节点 `fip`。四位粗调电容同时接入 D 和 F。三位比例码选择接到 `vp` 的变容单元，积分路径在网表中名为 `vt`，在图版中记为 VI。

| 读图顺序 | 原理图与关键网络 |
| --- | --- |
| 从相位误差到调谐电压 | [鉴相器](./02_Schematics/sheets/04_detector.svg) 的 `uout/dout` 驱动[电荷泵、S1/S2 与积分器](./02_Schematics/sheets/05_loop_filter.svg)，输出 `vp/vt` |
| 四相振荡与频率控制 | [四相谐振核心](./02_Schematics/sheets/01_resonator.svg) · [D/F 粗调桥](./02_Schematics/sheets/02_coarse.svg) · [比例变容阵列](./02_Schematics/sheets/03_proportional.svg) |
| 从 RF 输出回到鉴相器 | [取样缓冲与偏置](./02_Schematics/sheets/08_buffer_bias.svg) 产生 `ck`，[÷4、÷13 与重定时](./02_Schematics/sheets/06_divider.svg) 产生 `fb`，`z3/z5` 送入[采样与锁定检测](./02_Schematics/sheets/07_timing.svg) |

DUT 包含 **458 个 PDK 器件、8 个理想电感和 4 条互感耦合声明**。主线圈的串联阻尼由 PDK 电阻实现。分频、重定时与检测逻辑均为晶体管电路，R6 没有可综合 RTL 或 Verilog-A 反馈模型。测试台设定 `c3…c0 = 0110`、`p2…p0 = 010`。

## 复算与复跑

### 只看已有数据

在本目录执行以下命令即可。使用 Python 3.9 或更新版本，只依赖标准库。

```bash
python3 verify.py
```

脚本比对[分层网表](./01_Netlist/PLL13_SR_TT_R6.scs)和[平铺网表](./01_Netlist/pll13_flat.scs)，再用 [I 路](./05_Results/pm_i.csv)、[Q 路](./05_Results/pm_q.csv)与[复数谐波](./05_Results/harmonics.csv)复算指标。预期最差结果为 `13.8536 fs | -110.166 dBc | 58.494 mW | FoMj -259.498 dB`。这个过程不启动 Spectre。

每路用第 52 次差分载波的 RMS 幅度归一化单边 PM 电压噪声，平方后在相邻频点间按幂律解析积分。双边功率开方后除以 2π 与载频之积，得到时间抖动。杂散取 I/Q 各自第 51、53 次谱线相对第 52 次载波的最大值。FoM<sub>J</sub> 采用 10 log₁₀[(σ<sub>t</sub> / 1 s)² × (P / 1 mW)]。

### 使用本地 PDK 复跑

原环境为 Spectre 18.1.0.077 APS。将 `PDK_MODELS` 指向含 `toplevel.scs` 和 `top_tt` 模型段的本地授权目录。以下命令在 Linux 的 `PLL13_R6` 目录下执行。两路各自求解 PSS，无需已有的周期解。

```bash
export PDK_MODELS=/path/to/28HPCplus/models/spectre
mkdir -p work
cd work
for i in tt_i tt_q
do
  spectre -64 +aps +mt=2 -I"$PDK_MODELS" -I../01_Netlist \
    "../03_Testbenches/$i.scs" -format psfascii -raw "$i.raw" +log "$i.log" || exit 1
done
python3 ../verify.py --i-raw tt_i.raw --q-raw tt_q.raw
```

[独立复跑记录](./05_Results/independent_runs.csv)与表中结果在显示精度内一致。原始 Q 路分析复用了经过检查的 I 路周期解，发布版两路均从给定初态独立求解。每路均为 0 错误、5 条警告，其中 3 条为模型重复设置 `scalefactor`，2 条为系统使用交换内存。

| 测试台 | 用途 |
| --- | --- |
| [tt_i](./03_Testbenches/tt_i.scs) · [tt_q](./03_Testbenches/tt_q.scs) | 全环 PSS 与 PM PNoise，4 ns 周期，160 次谐波，最多 104 个边带 |
| [tt_fine](./03_Testbenches/tt_fine.scs) | 0.18 ps 步长独立复核稳态边带 |
| [startup](./03_Testbenches/startup.scs) · [startup_shifted](./03_Testbenches/startup_shifted.scs) | 对照两种参考延迟下的启动过程 |
| [hier_startup](./03_Testbenches/hier_startup.scs) | 分层 DUT 的 76 ns 瞬态。末两个完整反馈周期内，RF、÷2、÷4、反馈时钟的上升沿数分别为 104、52、26、2。[回放数据](./05_Results/replay.json) |
| [vco_free](./03_Testbenches/vco_free.scs) | 自由振荡器 PSS 和相噪 |

### 在 Virtuoso 中打开原理图

[原理图目录](./02_Schematics/)提供 CIW 重建命令、引脚、原生截图和图纸生成方法。设计包包含电路源文件和精简结果。运行晶体管仿真需要自备授权 PDK 和 EDA 环境。仓库不分发工艺模型、原始波形、日志或论文全文。
