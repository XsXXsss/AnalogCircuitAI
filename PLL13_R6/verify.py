"""Reproduce PLL13 R6 steady-state metrics. Python 3.9+, standard library only."""
import argparse
import cmath
import csv
import json
import math
import re
from decimal import Decimal
from pathlib import Path

HERE = Path(__file__).resolve().parent
DATA = HERE / "05_Results"
ORDERS = (0, 51, 52, 53)
REF = 250e6


def require(ok, message):
    if not ok:
        raise ValueError(message)


def value(raw):
    m = re.fullmatch(r"([0-9.]+)([unpf]?)", raw)
    if not m:
        return raw  # Inductor instance reference
    return Decimal(m[1]).scaleb({"": 0, "u": -6, "n": -9, "p": -12, "f": -15}[m[2]])


def netlist(name):
    """Only the two R6 netlists are supported. Block ports retain their top net names."""
    entries, owners, ports, calls = {}, {}, {}, {}
    cell = None
    for line in (HERE / "01_Netlist" / name).read_text(encoding="ascii").splitlines():
        if not line or line.startswith(("//", "simulator ")):
            continue
        if line.startswith("ends "):
            require(cell == line.split()[1], "Mismatched ends")
            cell = None
            continue
        if line.startswith("subckt "):
            _, cell, args = line.split(maxsplit=2)
            ports[cell] = args.strip("()").split()
            continue
        m = re.fullmatch(r"(\w+) (?:\(([^)]+)\) )?(\w+)(?: (.*))?", line)
        require(m, "Unrecognized statement " + line)
        key, nodes, model, params = m.groups()
        nets = (nodes or "").split()
        if key.startswith("X"):
            require(cell == "PLL13_SR_TT_R6" and model not in calls, "Unexpected subcircuit")
            calls[model] = nets
            continue
        require(key not in entries, "Duplicate component " + key)
        args = dict(item.split("=") for item in params.split())
        entries[key] = (model, ["0" if n == "vss" else n for n in nets],
                        {k: value(v) for k, v in args.items()})
        for n in nets:
            owners.setdefault(n, set()).add(cell)
    if ports:
        top = ports.pop("PLL13_SR_TT_R6")
        require(top == "vdd vss ref ip in qp qn fb vt c0 c1 c2 c3 p0 p1 p2".split(), "DUT pin order")
        require(ports == calls and len(ports) == 7, "Top-level instance pin order")
        for n, cells in owners.items():
            require(cells <= set(ports), "Unknown subcircuit")
            if len(cells) > 1 or n in top:
                require(all(n in ports[c] for c in cells), "Nonlocal node " + n)
        require(all(owners.get(n) for n in top), "Unused DUT port")
    return entries


def check_circuit():
    hier = netlist("PLL13_SR_TT_R6.scs")
    flat = netlist("pll13_flat.scs")
    require(hier.keys() == flat.keys() and len(flat) == 470, "Check netlist instance set")
    for name in hier:
        require(hier[name] == flat[name], "Netlist mismatch at " + name)
    terms = sum(len(nodes) for _, nodes, _ in hier.values())
    params = sum(len(args) for _, _, args in hier.values())
    print(f"Hierarchy vs flat | {len(flat)} entries | {terms} terminals | {params} parameters")


def rows(name):
    with (DATA / name).open(encoding="utf-8-sig", newline="") as file:
        return list(csv.DictReader(file))


def saved(port):
    harmonics = {}
    for r in rows("harmonics.csv"):
        if r["analysis"] != port:
            continue
        k = int(r["order"])
        require(k not in harmonics, "Duplicate harmonic")
        iq = {p: complex(float(r[p + "_re_Vpk"]), float(r[p + "_im_Vpk"])) for p in "IQ"}
        harmonics[k] = (float(r["Hz"]), iq, float(r["VDD_re_A"]))
    noise = [(float(r["offset_Hz"]), float(r["SSB_V_sqrtHz"]), float(r["Lpm_dBc_Hz"]))
             for r in rows("pm_" + port.lower() + ".csv")]
    return harmonics, noise


def raw_data(directory, port):
    """Spectre PSF ASCII for the supplied tt_i.scs and tt_q.scs only."""
    fd = (directory / "pss.fd.pss").read_text(encoding="ascii")
    pn = (directory / "pn.pm.pnoise").read_text(encoding="ascii")
    prefix = port.lower()
    require(f'"positive output signal" "{prefix}p"' in pn and
            f'"negative output signal" "{prefix}n"' in pn, "Wrong PM port")
    harmonics = {}
    for block in fd.split("\nVALUE\n")[1].split('"freq" ')[1:]:
        hz = float(block.split()[0])
        k = round(hz / REF)
        if k not in ORDERS:
            continue
        v = {key: complex(float(a), float(b)) for key, a, b in
             re.findall(r'"([^"]+)" \((\S+) (\S+)\)', block)}
        iq = {"I": v["ip"] - v["in"], "Q": v["qp"] - v["qn"]}
        harmonics[k] = (hz, iq, v["VDD:p"].real)
    noise = [(float(b.split()[0]), float(b.split('"out" ')[1].split()[0]), None)
             for b in pn.split("\nVALUE\n")[1].split('"relative frequency" ')[1:]]
    return harmonics, noise


def segment(a, b, u, v):
    # Integrate the power law through (a,u) and (b,v) in log-log space.
    width = math.log(b / a)
    x = math.log(v / u) + width
    return a * u * width * (math.expm1(x) / x if abs(x) > 1e-12 else 1.0)


def measure(port, harmonics, noise):
    require(set(harmonics) == set(ORDERS), "Missing or unexpected harmonic")
    for k, (hz, _, _) in harmonics.items():
        require(abs(hz - k * REF) < 1, "Unexpected PSS frequency")
    carrier, iq, _ = harmonics[52]
    power = -900 * harmonics[0][2]
    require(power > 0, "Check VDD branch current sign")
    q_over_i = iq["Q"] / iq["I"]
    spur = max(20 * math.log10(abs(harmonics[k][1][p] / iq[p]))
               for p in "IQ" for k in (51, 53))
    rms = abs(iq[port]) / math.sqrt(2)
    require(len(noise) == 21 and math.isclose(noise[0][0], 1e4)
            and math.isclose(noise[-1][0], 1e8), "Expected 21 offsets, 10 kHz to 100 MHz")
    spectrum = []
    for f, value, db in noise:
        require(value > 0 and math.isfinite(value) and f > 0, "Invalid PM noise")
        density = (value / rms) ** 2
        if db is not None:
            require(abs(10 * math.log10(density) - db) < 1e-5, "SSB units or amplitude mismatch")
        spectrum.append((f, density))
    area = 0.0
    for (a, u), (b, v) in zip(spectrum, spectrum[1:]):
        require(b > a, "Offsets must increase")
        area += segment(a, b, u, v)
    fs = math.sqrt(2 * area) / (2 * math.pi * carrier) * 1e15
    print(f"{port} PM | {carrier/1e9:.3f} GHz | {fs:.6f} fs | worst I/Q spur {spur:.4f} dBc"
          f" | {power:.5f} mW | Q/I {math.degrees(cmath.phase(q_over_i)):.4f} deg")
    return fs, spur, power


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--i-raw", type=Path, help="I PSF ASCII directory")
    parser.add_argument("--q-raw", type=Path, help="Q PSF ASCII directory")
    args = parser.parse_args()
    if bool(args.i_raw) != bool(args.q_raw):
        parser.error("Supply both raw directories or neither")
    check_circuit()
    values = []
    for port, directory in (("I", args.i_raw), ("Q", args.q_raw)):
        data = raw_data(directory, port) if directory else saved(port)
        values.append(measure(port, *data))
    fs, spur, power = map(max, zip(*values))
    fom = 10 * math.log10((fs * 1e-15) ** 2 * power)
    print(f"Worst | {fs:.4f} fs | {spur:.3f} dBc | {power:.3f} mW | FoMj {fom:.3f} dB")
    if args.i_raw:
        print("Local PSF ASCII run. No comparison with archived data requested.")
        return
    archive = json.loads((DATA / "TT.json").read_text(encoding="utf-8"))
    for p, (j, s, w) in zip("iq", values):
        run = archive["results"]["tt6" + p]
        for key, value in (("closed_form_fs", j), ("worst_dBc", s), ("mW", w)):
            require(abs(run[key] - value) < 1e-5, f"Check {p} {key}")
    for name, result in (("fs", fs), ("dBc", spur), ("mW", power), ("FoMj", fom)):
        require(abs(archive[name] - result) < 0.001, "Check archived " + name)
    codes = rows("tuning.csv")
    require([int(r["code"]) for r in codes] == list(range(16)), "Check code order")
    f = [float(r["frequency_GHz"]) for r in codes]
    require(all(a > b > 0 for a, b in zip(f, f[1:])), "Non-monotonic coarse tuning")
    print(f"Codes 0 to 15 | {f[0]:.6f} to {f[-1]:.6f} GHz | monotone")
    print("OK. Netlist comparison and archived metrics agree. No simulation was run.")


if __name__ == "__main__":
    main()
