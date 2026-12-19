[← 电路索引](../README.md)　·　[设计报告 PDF](./PS28_R5X_Design_Report.pdf)　·　[完整设计包 ZIP](./PS28_R5X_T28HPCplus.zip?raw=1)

# PS28_R5X · 4 GS/s 12 位流水 SAR ADC

TSMC 28 nm HPC+。A、B 两路各以 2 GS/s 工作，采样相隔 250 ps。每路按 4 + 4 + 6 位分级量化。数字核在每个 CK 周期输出一对 12 位码，有效时按 `even`、`odd` 的顺序读取。

## 设计入口

| 模块 | 文件 | 用途 |
| --- | --- | --- |
| 模拟顶层 | [adc4g_sync.scs](./circuit/adc4g_sync.scs) · [adc4g_ip.scs](./circuit/adc4g_ip.scs) | 两路共用差分输入，B 路二、三级输出经 `align12` 重定时 |
| 采样与时序 | [开关](./circuit/switch.scs) · [放大器](./circuit/amp.scs) · [锁存器](./circuit/latch.scs) · [时序](./circuit/timing.scs) | 晶体管级采样、余量放大、比较与控制 |
| 数字顶层 | [adc_core.sv](./rtl/adc_core.sv) · [编译清单](./rtl/files.f) | 28 位原码、6 位状态输入，完成对齐、校准及自检 |
| 码字重建 | [rebuild.sv](./rtl/rebuild.sv) · [nominal.vh](./rtl/nominal.vh) | 三级码字重建和级间误差修正 |
| 交织与均衡 | [ti_tracker.sv](./rtl/ti_tracker.sv) · [slope_bank.sv](./rtl/slope_bank.sv) · [sampler_eq.sv](./rtl/sampler_eq.sv) | 以 A 路为基准，估计并补偿 B 路增益、偏置和时偏 |
| 冗余位校准 | [overlap_lms.sv](./rtl/overlap_lms.sv) | 复用相关累加器，按块更新级间权重 |

## 选择测试台

| 验证内容 | 入口 |
| --- | --- |
| 整核时序与接口 | [TT](./tests/spectre/syncxtt.scs) · [SS](./tests/spectre/syncxss.scs) · [FF](./tests/spectre/syncxff.scs) |
| 各级开关与判决 | [TT](./tests/spectre/x_tt.scs) · [SS](./tests/spectre/x_ss.scs) · [FF](./tests/spectre/x_ff.scs) |
| 表征与训练 | [1593.75 MHz](./tests/spectre/x_pre.scs) · [1718.75 MHz](./tests/spectre/x_check.scs) |
| 动态性能 | [低频](./tests/spectre/x_low.scs) · [高频 23°](./tests/spectre/x_high.scs) · [高频 54°](./tests/spectre/x_shift.scs) |
| 噪声、抖动与功耗 | [噪声组 1](./tests/spectre/x_noise.scs) · [噪声组 2](./tests/spectre/x_noise2.scs) · [分项功耗](./tests/spectre/rails5_x.scs) |
| 数字验证 | [码流回放](./tests/rtl/replay.sv) · [保护逻辑](./tests/rtl/guard.sv) · [故障注入](./tests/rtl/fault_screen.sv) |

## 从网表到频谱

在本目录下执行。将 `T28_MODELS` 设为本地授权的 Spectre 模型目录。以下示例先生成训练和高频输入的波形，再用 Icarus Verilog 回放。

```bash
export T28_MODELS=/path/to/CRN28HPCp/models/spectre
s=tests/spectre
for t in x_check x_high; do
  spectre ++aps +mt=1 "$s/$t.scs" -format psfascii +log "$t.log" || exit 1
done

iverilog -g2012 -s replay -o replay -f rtl/files.f tests/rtl/replay.sv
vvp replay +train="$s/x_check.raw/tr.tran.tran" \
  +test="$s/x_high.raw/tr.tran.tran" +bin=59 +out=high.dat
```

测试台输出 SNDR、SFDR、ENOB 和最大杂散频率。用 ViVA 打开 `high.dat` 的步骤见报告第 9 页。低频复测改用 `x_low` 和 `+bin=7`。

**校准条件**　主频谱测试采用 1718.75 MHz 训练并冻结交织系数。仅在每路折叠后的有效带宽不超过 400 MHz 且高频带留空时启用冗余位 LMS。报告中的宽带测试关闭该环路。

**验证范围**　两组 1843.75 MHz 含噪记录中，较低的 SNDR 为 62.035 dB。高频无噪主测试的 DD 与 VD 合计为 110.984 mW，超过 40 mW 预算，尚未计入数字核及外部驱动功耗。以上结果来自前仿真与 RTL 回放。
