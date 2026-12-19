[电路索引](../README.zh-CN.md) · [7 页设计报告](./04_Report/SDM32_SP_Design_Report.pdf) · [下载完整设计包](./SDM32_SP_Design.zip?raw=1)

# SDM32 SP · 32 位精密 ΣΔ ADC

SMIC BC018 BCD Epi 180 nm，单路全差分，输入共模 2.5 V，差分量程 10 Vpp。三级离散时间 CIFF 调制器以 8 MHz 输出 1 位码流。SP 采用分步关断顶板开关，M8 固定系数抽取器以 10 kS/s 输出 32 位二补码。

**满幅单音 SFDR 为 123.86 dBc。** 测试条件为 TT、27 °C、1,093.75 Hz、10 Vpp，采用实际晶体管前仿真码流及未校准的 RTL 输出。频谱覆盖 0 至 5 kHz，取 64 点进行相干 FFT。32 位表示输出字长。尚未验证动态范围、ENOB 或全工艺角性能。

## 设计入口

| 内容 | 入口与说明 |
| --- | --- |
| 模拟电路 | [顶层](./01_Netlist/sdm32.scs) · [采样与电平转换](./01_Netlist/frontend.scs) · [开关](./01_Netlist/switch.scs) · [时钟](./01_Netlist/clock.scs) |
| 放大和判决 | [全差分 OTA](./01_Netlist/ota.scs) · [量化器](./01_Netlist/quantizer.scs) · [偏置](./01_Netlist/bias.scs) · [共模基准](./01_Netlist/reference.scs) |
| 抽取器 | [sdm32_precise.v](./02_RTL/sdm32_precise.v) 包含 CIC5、27 抽头 FIR 和定点系数，无外部头文件依赖 |
| 可选校正 | [sdm32_trim.v](./02_RTL/sdm32_trim.v) 接收外部零点和增益系数，输出延迟一拍。未用于报告中的性能计算 |
| 设计报告 | [第 1 至 3 页](./04_Report/SDM32_SP_Design_Report.pdf#page=1)为结构与 ViVA 瞬态波形，第 4 至 6 页为数字响应、频谱、静态误差与功耗，第 7 页为测试说明 |

5 V 供电轨兼作反馈基准。1.8 V 核心使用全差分套筒式共源共栅运放和连续时间共模反馈。展开后的 DUT 包含 400 个 MOS、64 个 MIM 电容和 44 个电阻实例，按网表实例计数。电源、输入、复位和主时钟激励均位于测试台。

## 测试台

[03_Testbenches](./03_Testbenches/) 中有 17 个独立 Spectre 测试台和 3 份模型选择配置。下表中的“有记录”表示相同的电路、参数和激励已有完整前仿真记录。发布时将模型、顶层及检查点路径改为可移植写法。

| 测试 | 已有 TT 记录（11 个） | 补充用例，未运行（6 个） |
| --- | --- | --- |
| 正弦 SFDR | [1,093.75 Hz 满幅](./03_Testbenches/sp_sfdr_tt.scs) | [468.75 Hz](./03_Testbenches/sp_sfdr_low_tt.scs)、[4,218.75 Hz](./03_Testbenches/sp_sfdr_high_tt.scs)、[半幅](./03_Testbenches/sp_sfdr_half_tt.scs)、[FF](./03_Testbenches/sp_sfdr_ff.scs)、[SS](./03_Testbenches/sp_sfdr_ss.scs) |
| 直流差分电平 | [-5 V](./03_Testbenches/sp_dc_n5000_tt.scs)、[-3.75 V](./03_Testbenches/sp_dc_n3750_tt.scs)、[-2.5 V](./03_Testbenches/sp_dc_n2500_tt.scs)、[0 V](./03_Testbenches/sp_dc_zero_tt.scs)、[+2.5 V](./03_Testbenches/sp_dc_p2500_tt.scs)、[+5 V](./03_Testbenches/sp_dc_p5000_tt.scs) | [+3.75 V](./03_Testbenches/sp_dc_p3750_tt.scs) |
| 开关时序与阶梯输入 | [峰值](./03_Testbenches/sp_clock_peak_tt.scs)、[中间电平](./03_Testbenches/sp_clock_mid_tt.scs)、[阶梯](./03_Testbenches/sp_staircase_tt.scs) | 无 |
| 功耗 | [62.5 kHz 满幅](./03_Testbenches/sp_power_tt.scs) | 无 |

工艺角配置为 [TT](./03_Testbenches/tech_tt.scs)、[FF](./03_Testbenches/tech_ff.scs)、[SS](./03_Testbenches/tech_ss.scs)。仅切换 MOS 工艺角，MIM 和电阻均用 TT。三组使用相同的标称供电和温度。

## 复算报告中的 SFDR

无需工艺模型。以下为该次仿真最后 64 个有效输出码，按时间顺序排列，基波位于第 7 个频点。使用 Python 3 和 NumPy 可得到最大杂散 156.25 Hz、SFDR 123.86 dBc。单边谱中，奈奎斯特频点只贡献一次功率。

```python
import numpy as np

def sfdr(pcm, carrier=7):
    assert len(pcm) == 64
    p = np.abs(np.fft.rfft(pcm)) ** 2
    p[1:-1] *= 2
    ref = p[carrier]
    p[[0, carrier]] = 0
    spur = np.argmax(p)
    return spur * 10000 / 64, 10 * np.log10(ref / p[spur])

pcm = [
    -1881931385, -1855251756, -986331142, 330364378, 1497081888, 1984157162, 1570466493, 443817461,
    -884315577, -1810988555, -1915503405, -1150425339, 136926640, 1362117048, 1968931047, 1681897388,
    631316146, -705869619, -1722603938, -1957311017, -1303441491, -57832696, 1214028880, 1934748456,
    1777131353, 812738065, -520628330, -1617636148, -1980270536, -1443906566, -252036760, 1054249439,
    1881933612, 1855250852, 986329307, -330365919, -1497085628, -1984158092, -1570462670, -443813706,
    884319728, 1810986339, 1915506041, 1150424542, -136925164, -1362118848, -1968936567, -1681895112,
    -631315842, 705872214, 1722608218, 1957314424, 1303440337, 57835114, -1214030703, -1934749826,
    -1777130131, -812738281, 520622356, 1617634224, 1980269448, 1443904598, 252037686, -1054251800,
]
freq, db = sfdr(pcm)
print(f"{freq:.2f} Hz, {db:.2f} dBc")
```

## 用本地模型复现

在本项目目录运行下面的 Bash 命令。将 `PDK_MODELS` 设为本地已获授权的 SMIC BC018 BCD Epi v1.13 模型目录。设计包不含工艺模型。原始仿真采用 Cadence Spectre 18.1.0.077、APS 单线程和固定种子 55301。版本、求解器和种子均可能影响最高杂散所在的频点。

```bash
cd 03_Testbenches
export PDK_MODELS=/path/to/models/spectre
test -r "$PDK_MODELS/bc018_v1p13_spe.lib" || exit 1
spectre -64 ++aps +mt=1 -I"$PDK_MODELS" -I../01_Netlist \
  sp_sfdr_tt.scs -format psfascii +log sp_sfdr_tt.log
```

<details>
<summary>将 PSF ASCII 波形送入 Verilog 抽取器</summary>

在同一个测试台目录中执行。默认结果文件名为 `sp_sfdr_tt.raw/tr.tran.tran`。若指定了其他输出目录，请修改输入路径。读取基准正弦测试的 `dout`，去掉两个求解端点和前三个复位周期，得到 56,003 位。

```bash
python3 - <<'PY'
from pathlib import Path
psf = Path('sp_sfdr_tt.raw/tr.tran.tran').read_text()
data = psf.split('\nVALUE\n', 1)[1]
assert data.rstrip().endswith('END')
v = [float(s.split()[1]) for s in data.splitlines() if s.startswith('"dout" ')][4:-1]
assert len(v) == 56003 and all(a < 0.18 or a > 1.62 for a in v)
Path('sp_pdm.mem').write_text(''.join('1\n' if a > 0.9 else '0\n' for a in v))
PY
cat > replay.v <<'VERILOG'
`timescale 1ns/1ps
module replay;
    reg clk = 0, reset = 1, pdm = 0;
    reg bits [0:56002];
    wire signed [31:0] pcm;
    wire valid;
    integer k, fd;
    sdm32_precise dut(.clk(clk), .reset(reset), .pdm(pdm), .pcm(pcm), .valid(valid));
    always #62.5 clk = ~clk;
    initial begin
        $readmemb("sp_pdm.mem", bits);
        fd = $fopen("sp_pcm.txt", "w");
        repeat (3) @(negedge clk);
        reset = 0;
        for (k=0; k<56003; k=k+1) begin
            pdm = bits[k];
            @(negedge clk);
            if (valid) $fdisplay(fd, "%0d", pcm);
        end
        $fclose(fd);
        $finish;
    end
endmodule
VERILOG
iverilog -g2005 -s replay -o replay ../02_RTL/sdm32_precise.v replay.v
vvp replay
wc -l sp_pcm.txt
```

预期输出 69 个有效码。取 `np.loadtxt("sp_pcm.txt")[-64:]` 代入上面的 `sfdr` 函数。低频和高频测试应分别选择 `carrier=3` 与 `carrier=27`。两份 Verilog 均通过 Icarus 12.0 编译和 Yosys 0.33 综合检查。满幅正弦及六个直流测试的 147 个有效码与原验证记录逐码一致。可选校正模块另以 10,708 个向量验证。

</details>

## 静态与功耗数据

静态测试逐个电平取末 8 码均值。按标称比例换算为电压后，以 ±5 V 两端拟合直线，残差折算到输入端。端点增益误差为 -45.59 ppm。六个电平只覆盖四个内部观测点，无法据此认定全量程 INL。

| 差分输入 (V) | -5 | -3.75 | -2.5 | 0 | +2.5 | +5 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 残差 (µV) | 0 | +10.111 | +0.501 | +0.153 | -2.171 | 0 |

功耗来自独立的 62.5 kHz 测试。对 128 个调制周期积分，5 V 和 1.8 V 电源分别为 8.786 mW 和 51.818 mW，合计 60.604 mW，不含 RTL 抽取器及外部驱动。正弦测试包含器件端电压和电阻截断告警。原理图前仿真尚未覆盖可靠性、版图寄生或硅片测量。
