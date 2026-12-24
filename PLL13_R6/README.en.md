# PLL13 R6 · 13 GHz quadrature charge-pump PLL

**English** · [简体中文](./README.md)　|　[Schematics](./02_Schematics/) · [Hierarchical netlist](./01_Netlist/PLL13_SR_TT_R6.scs) · [Three-page report](./04_Report/PLL13-R6-TT.pdf) · [Download ZIP](https://github.com/XsXXsss/AnalogCircuitAI/blob/main/PLL13_R6/PLL13_R6_Design.zip?raw=1)

A 250 MHz reference drives a ×52 loop with a resistive-discharge time-amplifying PFD, a sampled dual-path filter and a four-phase series-resonant LC oscillator. The architecture follows [D. Sun et al., ISSCC 2025, paper 19.11](https://doi.org/10.1109/ISSCC49661.2025.10904662). Device sizing, bias and tuning networks were designed for TSMC 28 nm HPC+.

![Closed-loop signal flow from the reference through the detector and dual-path filter to the oscillator and the feedback divider](./04_Report/architecture.png)

## Operating point

| Metric | R6 · 28 nm schematic simulation | Paper · 65 nm measured silicon |
| --- | ---: | ---: |
| Carrier | 13.000 GHz | 13 GHz |
| RMS jitter, 10 kHz to 100 MHz | **13.85 fs** | 15.8 fs |
| Reference spur, ±250 MHz | **−110.17 dBc** | −98.5 dBc |
| PLL power | **58.49 mW** | 79.53 mW |
| FoM<sub>J</sub> | −259.50 dB | −257.0 dB |

The R6 column uses driven PSS and PM PNoise at TT, 0.90 V, 27 °C. The reference has 12 ps half-sine edges. No external supply or reference noise was injected. Differential I/Q measurements use unloaded high-impedance E nodes. Power includes the RF pickup, bias and divider, excluding the external reference and a loaded output driver. Process, loading and validation differ between columns.

- **Quadrature and noise.** Q leads I by 90.020° with a +0.020 dB amplitude difference. Free-running phase noise is −126.55 dBc/Hz at 1 MHz offset. See [closed-loop data](./05_Results/TT.json) and [VCO data](./05_Results/rf.json).
- **Spur sensitivity.** A second PSS solution with a 0.18 ps maximum step gave −109.52 dBc. The 0.25 ps transient with a 16–80 ns Hann window gave −98.475 dBc, slightly above the paper value. See [window-by-window data](./05_Results/transient_spurs.csv).
- **Acquisition.** With a fixed supply, preset counter and filter, and a 100 µV differential seed, a 1.042 ns reference delay met the ±10 ppm lock criteria from 224 ns through 780 ns. A 1.040 ns delay did not meet them by 1.05 µs. Arbitrary initial phase and power-ramp acquisition remain unverified.
- **Tuning.** At `vp = vt = 0.45 V`, the [16 coarse codes](./05_Results/tuning.csv) decrease monotonically from 13.437 to 12.591 GHz. Overlap of adjacent analog tuning bands has yet to be established.

This is a single-corner schematic design. There is no extracted layout, EMX result, voltage reliability signoff, mismatch study or silicon measurement for R6.

## Reading the circuit

![I+ branch with two NMOS devices and primary and secondary series-resonant windings](./04_Report/sr_vco.png)

Start at `oip` between `Muip` and `Mlip`. The path through `Rpip` and `Lip` ends at `dip`. The coupled secondary `Lsip` spans RF output `ip` and control node `fip`. The capacitive bank connects to both D and F. The integral control VI in the report is `vt` in the netlist.

| Function | Detailed sheets |
| --- | --- |
| Phase error to control voltage | [PFD](./02_Schematics/sheets/04_detector.svg) · [Charge pump, sampling and loop filter](./02_Schematics/sheets/05_loop_filter.svg) |
| Quadrature synthesis | [Four resonators](./02_Schematics/sheets/01_resonator.svg) · [D/F coarse bank](./02_Schematics/sheets/02_coarse.svg) · [Proportional varactors](./02_Schematics/sheets/03_proportional.svg) |
| Feedback | [RF tap and bias](./02_Schematics/sheets/08_buffer_bias.svg) · [÷4, ÷13 and retiming](./02_Schematics/sheets/06_divider.svg) · [Sampling and lock detection](./02_Schematics/sheets/07_timing.svg) |

The DUT uses 458 PDK devices, eight ideal inductors and four mutual couplings. The series loss uses PDK resistors. The divider, retimer and controller are transistor circuits. The design has no RTL or Verilog-A feedback block. The testbench drives `c3…c0 = 0110` and `p2…p0 = 010`.

## Reproduce the numbers

From this directory, run `python3 verify.py` with Python 3.9+ and its standard library. It compares the [hierarchy](./01_Netlist/PLL13_SR_TT_R6.scs) with the [flat DUT](./01_Netlist/pll13_flat.scs) and reads the [I](./05_Results/pm_i.csv), [Q](./05_Results/pm_q.csv) and [harmonic](./05_Results/harmonics.csv) data. Expected worst case is `13.8536 fs | -110.166 dBc | 58.494 mW | FoMj -259.498 dB`.

The script divides SSB PM voltage noise by the differential RMS carrier at harmonic 52, squares the result and integrates each log-log interval as a power law. It doubles the integrated power before taking the square root and dividing by 2π times the carrier frequency. The reported spur is the largest ratio of harmonic 51 or 53 to harmonic 52 on either differential output. FoM<sub>J</sub> uses 10 log₁₀[(σ<sub>t</sub> / 1 s)² × (P / 1 mW)].

### Run Spectre

Use licensed local models containing `toplevel.scs` with section `top_tt`. The following Linux commands start from `PLL13_R6` and use separate PSS solutions for [I](./03_Testbenches/tt_i.scs) and [Q](./03_Testbenches/tt_q.scs).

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

[Independent runs](./05_Results/independent_runs.csv) on Spectre 18.1.0.077 APS reproduced the reported metrics to the precision shown. Each run had zero errors, three duplicate `scalefactor` warnings and two swap-memory warnings. The original archived Q analysis reused a checked I periodic solution. These standalone decks each solve PSS from the supplied initial conditions.

Other benches cover [finer PSS steps](./03_Testbenches/tt_fine.scs), [startup](./03_Testbenches/startup.scs), [shifted startup](./03_Testbenches/startup_shifted.scs), [hierarchical startup](./03_Testbenches/hier_startup.scs) and [free-running operation](./03_Testbenches/vco_free.scs). The 76 ns hierarchical test checks signal propagation and division only.

Across the last two complete feedback periods in the [hierarchical replay](./05_Results/replay.json), the RF, ÷2, ÷4 and feedback signals had 104, 52, 26 and 2 rising edges respectively.

### Rebuild the Virtuoso hierarchy

Use an existing writable design library attached to `tsmcN28`, with `analogLib` and `basic` available. In CIW, substitute your local path and library name.

```lisp
load("/path/to/PLL13_R6/02_Schematics/wxBuildPll13R6.il")
wxBuildPll13R6("MY_PLL_LIB")
```

The [script](./02_Schematics/wxBuildPll13R6.il) checks for existing cell names before creating 17 views. It saves views individually, so a failed run may leave partial results. Use an optional prefix such as `"BOOK_"` as the second argument for an independent copy. Readback of this prefixed hierarchy matched the original connections and selected CDF parameters. Open `PLL13_SR_TT_R6` for the DUT and `PLL13_SR_TB_R6` for sources. The standalone decks define the analyses. No ADE state, PDK models, raw waveforms, logs or paper PDF are distributed.
