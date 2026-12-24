# PLL13 R6 · 原理图索引

[项目说明](../README.md) · [English](../README.en.md) · [分层网表](../01_Netlist/PLL13_SR_TT_R6.scs) · [Virtuoso 重建脚本](./wxBuildPll13R6.il)

[![从 250 MHz 参考时钟经双路径控制、四相振荡和反馈分频回到鉴相器](../04_Report/architecture.png)](./top_r6.png)

单击上图查看 Virtuoso 顶层。下表链接到可独立放大的 SVG。蓝色文字是网名，黑点表示结点。同一子图内的同名网络相连。带 `*` 的逻辑门表示一组 CMOS 管，例如 `Msel0*` 对应 `Msel0p` 和 `Msel0n`。原生原理图与网表保留每一只管子。

| 图纸 | Virtuoso 子图 | 读图要点 |
| --- | --- | --- |
| [01 · 四相串联谐振核心](./sheets/01_resonator.svg) | `P13R6_SR` | 每个支路的 M1、M2 体端各接本管源极。线圈同名端由圆点标出 |
| [02 · 差分粗调桥](./sheets/02_coarse.svg) | `P13R6_SR` | 左侧为 I，右侧为 Q。每位粗调码同时控制两个接地开关和一个跨接管 |
| [03 · 比例变容阵列](./sheets/03_proportional.svg) | `P13R6_SR` | 位值为 1 时相应变容单元接 `vp`，为 0 时接 `vc` |
| [04 · 时间放大鉴相器](./sheets/04_detector.svg) | `P13R6_PD` | 先看上半页 `ref → uout`，再对照下半页 `fb → dout`。两路共用应答与复位 |
| [05 · 电荷泵与双路径滤波器](./sheets/05_loop_filter.svg) | `P13R6_LF` | 上半页展示充放电与三个传输门。下半页展示 `vp` 和 `vt` 的产生 |
| [06 · 反馈分频](./sheets/06_divider.svg) | `P13R6_DIV` | 两级 TSPC 二分频、七级状态寄存器、模 13 译码与输出重定时 |
| [07 · 采样、复位与捕获](./sheets/07_timing.svg) | `P13R6_DET` | `z3/z5` 产生采样和复位信号，`ld` 控制捕获支路 |
| [08 · 取样缓冲与偏置](./sheets/08_buffer_bias.svg) | `P13R6_BUF`、`P13R6_BIAS` | 从 `ip` 取样，其余三相接平衡电容。下半页为三路偏置网络 |

[![双路径滤波器，包含镜像负载、差分输入对、积分电容和输出 RC](./sheets/05_loop_filter.svg)](./sheets/05_loop_filter.svg)

## 顶层端口

```text
PLL13_SR_TT_R6 (vdd vss ref ip in qp qn fb vt c0 c1 c2 c3 p0 p1 p2)
```

| 方向 | 端口 | TT 用法 |
| --- | --- | --- |
| 电源 | `vdd vss` | 0.90 V 和地 |
| 输入 | `ref` | 250 MHz，周期 4 ns |
| 输入 | `c0 c1 c2 c3` | 从低位到高位，`c3…c0 = 0110` |
| 输入 | `p0 p1 p2` | 从低位到高位，`p2…p0 = 010` |
| 输出 | `ip in qp qn` | 高阻差分测量 `ip − in` 和 `qp − qn` |
| 输出 | `fb vt` | 反馈时钟与积分控制电压。比例控制 `vp` 是内部节点 |

## Virtuoso / CIW

在已挂接 `tsmcN28` 工艺的可写用户设计库中执行。将示例中的路径和 `MY_PLL_LIB` 换成实际值。脚本还会检查 `analogLib`、`basic` 和目标 PDK 的符号是否可用。

```lisp
load("/path/to/PLL13_R6/02_Schematics/wxBuildPll13R6.il")
wxBuildPll13R6("MY_PLL_LIB")
```

- `load` 只定义函数。第二行按顺序创建 7 个子模块的 schematic 和 symbol、顶层 schematic 和 symbol，以及 `PLL13_SR_TB_R6` 测试台，共 17 个视图。已有同名 cell 时，入口会在创建前退出。
- 需要独立副本时，第二行可改用 `wxBuildPll13R6("MY_PLL_LIB" "BOOK_")`。这会给所有 9 个 cell 加前缀。每个视图单独保存，若中途失败，请检查已创建的视图。
- 在 `PLL13_SR_TT_R6` 下钻查看器件，在 `PLL13_SR_TB_R6` 查看参考、电源和控制码。测试台不包含 ADE 状态。正式分析使用[独立 Spectre 测试台](../03_Testbenches/)。

**Virtuoso 回读**　使用带 `BOOK_` 前缀的独立副本核对了 17 个视图。七个子图和顶层的网络名、端口方向、器件端子和选取的 CDF 参数与原版一致。保存后未发现检查标记。可查看[顶层](./top_r6.png)、[I+ 谐振支路](./sr_r6.png)和[跨导积分器](./gm_r6.png)的原生导出图。

## 重新生成 SVG

从本目录运行 `python3 draw.py`。脚本只用 Python 标准库，按分层网表核对器件名、端子顺序和互感引用，再写入 `sheets/`。八张图合计检查 470 条记录。图纸用于阅读，精确尺寸、并联数和连接关系请查看网表。
