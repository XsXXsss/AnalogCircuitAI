[← 电路索引](../README.md)　·　[设计报告 PDF](./04_Report/PL14_R7D_Design_Report.pdf)　·　[完整设计包 ZIP](./PL14_R7D_Design.zip?raw=1)

# PL14_R7D · 2.5 GS/s 14 位流水线 ADC

TSMC 28 nm HPC+。两路各以 1.25 GS/s 工作，采样相隔 400 ps。每路采用 4 + 4 + 4 + 5 位四级结构，前三段各留 1 位冗余。主采样阵列与 Flash 比较器分别由独立的缓冲支路驱动。

## 设计入口

| 模块 | 文件 | 用途 |
| --- | --- | --- |
| 整机网表 | [pl14.scs](./01_Netlist/pl14.scs) · [adc.scs](./01_Netlist/adc.scs) · [merge.scs](./01_Netlist/merge.scs) | 顶层子电路 `pl14` 在 `merge.scs` 中定义，整机包含晶体管级合码电路 |
| 输入与采样 | [输入缓冲](./01_Netlist/front.scs) · [开关](./01_Netlist/switch.scs) · [比较器](./01_Netlist/latch.scs) | 差分输入、主采样和 Flash 支路 |
| 数字合码 | [pl14_r7d_merge.v](./02_RTL/pl14_r7d_merge.v) | `pl14_r7d_digital` 接收两路已经编码的四级码，完成对齐和饱和合码 |
| 比较器编码 | [pl14_r7d_encoder.v](./02_RTL/pl14_r7d_encoder.v) | `pl14_r7d_flash_lane` 从比较器双轨输出开始，每路实例化一次，依赖合码文件 |

整机 Spectre 测试直接使用晶体管网表。两个 Verilog 文件供独立数字验证。合码电路无复位端，上电后需丢弃流水线填充期的输出。按 A、B 顺序交织，`a0` 和 `b0` 为各自最低位。

## 选择测试台

| 验证内容 | 入口 |
| --- | --- |
| 512 点近奈奎斯特频谱 | [种子 15101](./03_Testbenches/r7d_512s1.scs) · [种子 15201](./03_Testbenches/r7d_512s2.scs) |
| 其他含噪记录 | [256 点](./03_Testbenches/r7d_wide.scs) · [32 点](./03_Testbenches/r7d_n1.scs) |
| 无噪频谱 | [标称](./03_Testbenches/r7d_nom.scs) · [高频](./03_Testbenches/r7d_hf.scs) · [低频](./03_Testbenches/r7d_low_gear.scs) |
| 输入回踢 | [恒定输入](./03_Testbenches/r7d_kick.scs) |
| 缓冲器交流响应 | [TT](./03_Testbenches/r7dbuf_ac_tt.scs) · [SS](./03_Testbenches/r7dbuf_ac_ss.scs) · [FF](./03_Testbenches/r7dbuf_ac_ff.scs) |
| 缓冲器 10 ns 上电 | [TT](./03_Testbenches/r7dbuf_ramp_tt.scs) · [SS](./03_Testbenches/r7dbuf_ramp_ss.scs) · [FF](./03_Testbenches/r7dbuf_ramp_ff.scs) |
| 缓冲器 10 µs 上电 | [TT](./03_Testbenches/r7dbuf_slow_tt.scs) · [SS](./03_Testbenches/r7dbuf_slow_ss.scs) · [FF](./03_Testbenches/r7dbuf_slow_ff.scs) |

## 复跑 512 点测试

从项目目录进入 `03_Testbenches`。将 `PDK_MODELS` 设为本地授权的 Spectre 模型目录。

```bash
cd 03_Testbenches
export PDK_MODELS=/path/to/CRN28HPCp/models/spectre
spectre ++aps +mt=1 -I"$PDK_MODELS" r7d_512s1.scs -format psfascii +log r7d_512s1.log
```

在 TT、0.9 V、27 °C 下，输入为 1206.0546875 MHz。按报告第 7 页的取码方法，从 6.304 ns 开始每隔 400 ps 交替读取 A、B 两路，判决阈值为 0.45 V。

**验证范围**　两组 512 点含噪记录的 SNDR 分别为 67.009 和 66.711 dB，SFDR 分别为 80.002 和 80.905 dBc。另一组 256 点测试未达目标，详见报告第 4 页。数据来自 Spectre 前仿真。
