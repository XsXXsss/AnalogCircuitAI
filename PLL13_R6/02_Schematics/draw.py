"""Generate the eight annotated SVG sheets from PLL13_SR_TT_R6.scs.

Drawing coordinates are in pixels. Blue labels on a sheet with identical names
refer to one net. The checked pin order is D G S B for MOS and + - for passives.
Run with Python 3.9+ from any directory. Only the files in sheets/ are written.
"""
from html import escape
from pathlib import Path
import re

BASE = Path(__file__).resolve().parent
OUT = BASE / "sheets"
OUT.mkdir(exist_ok=True)
INK, BLUE, TEAL, MUTED = "#122334", "#005f9e", "#006e62", "#475f72"
VDD, VSS = "vdd", "vss"
devices, used = {}, set()
for line in (BASE.parent / "01_Netlist/PLL13_SR_TT_R6.scs").read_text().splitlines():
    if line.startswith("subckt "):
        cell = line.split()[1]
    m = re.fullmatch(r"(\w+) (?:\(([^)]+)\) )?(\w+) (.+)", line)
    if m and not line.startswith(("subckt ", "X")):
        name, pins, model, params = m.groups()
        if name in devices:
            raise ValueError(name)
        devices[name] = (cell, (pins or "").split(), model, dict(p.split("=") for p in params.split()), line)


def take(name, *pins):
    cell, actual, kind, props, line = devices[name]
    if name in used or cell not in active or list(pins) != actual:
        raise ValueError((name, pins, line))
    used.add(name)
    emit(f'<g id="{name}"><title>{escape(line)}</title>')
    return kind, props


def close():
    emit("</g>")


def wire(*pts, color=INK, width=2.2):
    d = " ".join(f"{x},{y}" for x, y in pts)
    emit(f'<polyline points="{d}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linejoin="round"/>')


def h(x, X, y, c=INK, w=2.2):
    wire((x, y), (X, y), color=c, width=w)


def v(x, y, Y, c=INK, w=2.2):
    wire((x, y), (x, Y), color=c, width=w)


def dot(x, y, r=4.2, c=INK, fill=INK):
    emit(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" stroke="{c}" stroke-width="1"/>')


def txt(x, y, label, size=17, c=INK, align="start", weight=400):
    emit(f'<text x="{x}" y="{y}" fill="{c}" font-size="{size}" font-weight="{weight}" '
         f'text-anchor="{align}">{escape(str(label))}</text>')


def net(x, y, label, align="middle"):
    txt(x, y, label, 18, BLUE, align, 700)


def sheet(tag, name, cells, w, height, note):
    global emit, svg, active, path, W, H
    W, H, path = w, height, OUT / (tag + ".svg")
    active = ["P13R6_" + c for c in cells.split()]
    svg = []
    emit = svg.append
    emit(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" '
         f'viewBox="0 0 {W} {H}" font-family="Arial, Helvetica, sans-serif" role="img">')
    emit(f'<title>{escape(name)}</title><rect width="100%" height="100%" fill="white"/>')
    txt(32, 46, tag[:2], 28, BLUE, weight=700)
    txt(93, 46, name, 29, weight=700)
    txt(W-32, 45, "   /   ".join(active), 18, MUTED, "end", 700)
    h(32, W-32, 67, INK, 2)
    txt(32, H-23, note, 17, MUTED)
    txt(W-32, H-23, "PLL13   /   R6", 17, BLUE, "end", 700)
    h(32, W-32, H-48, "#c5d2da", 1.5)


def section(y, left, right=""):
    if y > 110:
        h(32, W-32, y-24, "#c5d2da", 1.5)
    txt(32, y, left, 20, TEAL, weight=700)
    txt(W-32, y, right, 17, MUTED, "end")


def save():
    emit("</svg>")
    path.write_bytes(("\n".join(svg) + "\n").encode("utf-8"))


def rail(x, y, n, above=True):
    if n == VSS:
        for j in range(3):
            h(x-13+4*j, x+13-4*j, y+5*j, INK, 2)
    elif n == VDD:
        h(x-17, x+17, y, INK, 3)
        net(x, y-9, "vdd")
    else:
        net(x, y-9 if above else y+22, n)


def fet(key, x, y, d, g, s, body, flip=False, stub=True, title=None):
    """Source and drain extend to y +/- 26. Gate terminal is 46 px from x."""
    kind, _ = take(key, d, g, s, body)
    p = kind == "pch_mac"
    if not p and kind != "nch_mac":
        raise ValueError(key)
    side = -1 if flip else 1
    a, b, gate = x-20*side, x-28*side, x-46*side
    wire((x, y-26), (x, y-17), (a, y-17), (a, y+17), (x, y+17), (x, y+26))
    v(a, y-19, y+19, INK, 3.2)
    v(b, y-22, y+22, INK, 3.2)
    h(gate, b, y)
    if p:
        dot(x-34*side, y, 5.2, INK, "white")
    if stub:
        h(gate, x-61*side, y)
        net(x-68*side, y+6, g, "start" if flip else "end")
    txt(x+11*side, y+6, title or key, 16, INK, "end" if flip else "start", 500)
    close()


def passive(name, x, y, a, b, top, bottom, hor=False, label=None, side=1, rev=False):
    """Straight branch between two anchors. rev swaps the model terminals."""
    kind, _ = take(name, *((bottom, top) if rev else (top, bottom)))
    def xy(delta, cross=0):
        return (x+delta, y+cross) if hor else (x+cross, y+delta)
    p = x if hor else y
    if not a <= p-20 < p+20 <= b:
        raise ValueError(name)
    if kind in ("rupolym", "rnodl"):
        wire(xy(a-p), xy(-23), *(xy(i*6, 8 if i%2 else -8) for i in range(-3, 4)), xy(23), xy(b-p))
    elif kind in ("cfmom_2t", "nmoscap"):
        wire(xy(a-p), xy(-5))
        wire(xy(5), xy(b-p))
        for z in [-5, 5]:
            wire(xy(z, -15), xy(z, 15), width=3.8)
        if kind == "nmoscap":
            wire((x-19, y+22), (x+19, y-22), (x+16, y-10))
            wire((x+19, y-22), (x+8, y-17))
    else:
        raise ValueError(name)
    if hor:
        txt(x, y-23 if side == 1 else y+34, label or name, 16, INK, "middle")
    else:
        txt(x+side*25, y+6, label or name, 16, INK, "start" if side == 1 else "end")
    close()


def shunt(name, x, y, hi, lo=VSS, dy=107, side=1):
    passive(name, x, y+dy//2, y, y+dy, hi, lo, side=side)
    rail(x, y+dy, lo, False)


def coil(name, y, left, right, n1, n2, sign):
    _, params = take(name, n1, n2)
    x = 731
    h(left, x, y)
    for k in range(4):
        a = x+40*k
        emit(f'<path d="M {a} {y} a 20 20 0 0 {sign} 40 0" stroke="{INK}" stroke-width="3" fill="none"/>')
    h(x+160, right, y)
    dot(x-10, y+(-15 if sign else 15), 4)
    txt(x+80, y+(-39 if not sign else 48), f"{name}   {float(params['l'][:-1]):g} pH", 18, INK, "middle", 700)
    close()


def oscillator():
    sheet("01_resonator", "Quadrature series-resonant oscillator", "SR", 1450, 1655,
          "Both NMOS bodies follow their sources.  D and F connect to sheet 02.  The three proportional varactors are on sheet 03.")
    for j, (leg, a, b, phase) in enumerate([("ip","qn","qp","I+"), ("qp","ip","in","Q+"),
                                             ("in","qp","qn","I−"), ("qn","in","ip","Q−")]):
        y = 276 + j*376
        section(y-171, phase+"     /     "+leg, "A  ·  common drain                         B  ·  common source                         E  ·  RF output")
        A, B, O, J, D, F = [c+leg for c in "abojdf"]
        for i, (node, src, suffix) in enumerate([(A,a,"a"),(B,b,"b")]):
            Y = y-56+140*i
            net(38, Y+6, src, "start")
            passive("C"+suffix+leg, 142, Y, 76, 416, src, node, True)
            net(308, Y-11, node)
            dot(223, Y)
            if i:
                passive("Rb"+leg, 223, Y+36, Y, Y+70, B, "vb")
                rail(223, Y+70, "vb", False)
            else:
                passive("Ra"+leg, 223, Y-39, Y-79, Y, VDD, A, rev=True)
                rail(223, Y-79, VDD)
                shunt("Cg"+leg, 290, Y, A, dy=84)
                dot(290,Y)
        fet("Mu"+leg,462,y-56,VDD,A,O,O,stub=False)
        fet("Ml"+leg,462,y+84,O,B,VSS,VSS,stub=False)
        v(462,y-130,y-82)
        rail(462,y-130,VDD)
        v(462,y-30,y+58)
        v(462,y+110,y+144)
        rail(462,y+144,VSS)
        r = y+23
        dot(462,r)
        net(503,r-11,O)
        passive("Rp"+leg, 583, r, 462, 659, O, J, True, rev=True)
        net(669,r-11,J)
        coil("L"+leg,r,659,989,J,D,1)
        coil("Ls"+leg,y-94,645,1341,leg,F,0)
        net(632,y-88,leg,"end")
        _, k = take("K"+leg)
        if (k["ind1"],k["ind2"]) != ("L"+leg,"Ls"+leg):
            raise ValueError(leg)
        for t in (-39,-33):
            h(732,890,y+t,INK,1.6)
        txt(910,y-30,"k = "+str(float(k["coupling"])),17,INK)
        close()
        net(963,r-11,D)
        shunt("Cd"+leg,989,r,D)
        net(992,y-106,F)
        for i,(n,t) in enumerate([("Rf","vc"), ("Cf",VSS), ("VAri","vt")]):
            x = 1077+132*i
            if i!=2:
                dot(x,y-94)
            shunt(n+leg,x,y-94,F,t,dy=140)
        txt(1077,y+120, "Bias", 16, MUTED, "middle")
        txt(1209,y+120, "Fixed C", 16, MUTED, "middle")
        txt(1341,y+120, "Integral CV", 16, MUTED, "middle")
    save()


def banks():
    sheet("02_coarse", "Differential coarse-tuning banks", "SR", 2010, 1550,
          "Each bit shares its bottom plate across D and F on one side. The center NMOS bridges the two sides. All NMOS bodies connect to vss.")
    for j in range(4):
        y = 249+353*j
        section(y-147, f"c{j}     /     weight {1<<j}", "I axis on the left       ·       Q axis on the right")
        for q, base in [("i", 36), ("q", 1044)]:
            k, control = q+str(j), "c"+str(j)
            for ix, side in [(1,"p"), (-1,"n")]:
                leg = q+side
                code = k+side
                m = "m"+code
                A, B, C = [base+465-ix*delta for delta in (389,235,110)]
                for x, label, branch in [(A, "f"+leg, "Cs"), (B, "d"+leg, "Ctd")]:
                    rail(x,y-92,label)
                    passive(branch+code,x,y-46,y-92,y,label,m,side=ix)
                    dot(x,y)
                h(A,C,y)
                net(C-ix*25,y-11,m)
                shunt("Ctm"+code,B,y,m,dy=115,side=-ix)
                shunt("Rbleed"+code,C,y,m,"vc",dy=115,side=-ix)
                dot(C,y)
                v(A,y,y+32)
                fet("Ms"+code,A,y+58,m,control,VSS,VSS,flip=ix<0)
                v(A,y+84,y+115)
                rail(A,y+115,VSS)
            X=base+465
            wire((X-110,y),(X-97,y),(X-97,y-74),(X,y-74),(X,y-26))
            wire((X+110,y),(X+97,y),(X+97,y+74),(X,y+74),(X,y+26))
            fet("Mbr"+k,X,y,"m"+k+"p",control,"m"+k+"n",VSS)
        v(1005,y-115,y+136,"#c5d2da",1.5)
    save()


def tg(a, b, x, y, n1, n2, ena, enb):
    # Source/drain orientation follows the extracted model rows for both devices.
    gap = 86 if a == "smalln" else 71
    fet("M"+a, x-gap, y, n1, ena, n2, VSS)
    fet("M"+b, x+gap, y, n1, enb, n2, VDD, flip=True)
    for t in [-1,1]:
        Y = y+58*t
        wire((x-gap,y+26*t),(x-gap,Y),(x+gap,Y),(x+gap,y+26*t))
        v(x,Y,y+81*t)
        dot(x,Y)
    rail(x,y-81,n1)
    rail(x,y+81,n2,False)


def inverter(k,x,y,i,o,start=True,end=True):
    for s,rail_name in [("p",VDD),("n",VSS)]:
        take("M"+k+s,o,i,rail_name,rail_name)
        close()
    wire((x-24,y-23),(x+18,y),(x-24,y+23),(x-24,y-23))
    dot(x+24,y,5.8,INK,"white")
    h(x-53,x-24,y)
    h(x+30,x+53,y)
    txt(x,y-35,"M"+k+"*",15,MUTED,"middle")
    if start:
        net(x-61,y+6,i,"end")
    if end:
        net(x+61,y+6,o,"start")


def chain(keys,x,y,pitch=136,start=True,end=True):
    prev = None
    for j, k in enumerate(keys.split()):
        out, inp, _, _ = devices["M"+k+"n"][1]
        X = x+j*pitch
        if j:
            if prev != inp:
                raise ValueError(k)
            h(X-pitch+53,X-53,y)
            net(X-pitch/2,y+23,inp)
        inverter(k,X,y,inp,out,j==0 and start,j==len(keys.split())-1 and end)
        prev = out


def proportional():
    sheet("03_proportional", "Proportional varactor selection", "SR", 1740, 1140,
          "Each transmission gate uses one NMOS and one PMOS. Msel* denotes a CMOS inverter. NMOS bodies use vss and PMOS bodies use vdd.")
    for j in range(3):
        y = 244+j*329
        k = str(j)
        en, bar, port = "p"+k, "pe"+k, "vp"+k
        section(y-141, f"{en}     /     {1<<j}×  MOS capacitance", f"{port} = vp when {en} = 1       ·       {port} = vc when {en} = 0")
        inverter("sel"+k,150,y,en,bar)
        tg("vpa"+k,"vpb"+k,501,y,port,"vp",en,bar)
        tg("vca"+k,"vcb"+k,878,y,port,"vc",bar,en)
        v(1077,y-100,y+118,"#c5d2da",1.5)
        for idx, leg in enumerate(("ip","qp","in","qn")):
            X = 1140+150*idx
            rail(X,y-81,"f"+leg)
            passive("VArv"+k+leg,X,y,y-81,y+67,"f"+leg,port)
            if idx in (1,2):
                dot(X,y+67)
        h(1140,1590,y+67)
        net(1365,y+95,port)
    save()


def logic(k,x,y):
    # A NAND has an NMOS stack. A NOR has a PMOS stack.
    rows = [devices["M"+k+s][1] for s in ("00","01","10","11")]
    out, a, ns, _ = rows[0]
    b = rows[1][1]
    nor = ns == VSS
    m = "stack_"+k
    topo = [(out,a,VSS,VSS),(out,b,VSS,VSS),(out,a,m,VDD),(m,b,VDD,VDD)] if nor else [
        (out,a,m,VSS),(m,b,VSS,VSS),(out,a,VDD,VDD),(out,b,VDD,VDD)]
    for suffix, pins in zip(("00","01","10","11"),topo):
        take("M"+k+suffix,*pins)
        close()
    for i,n in enumerate((a,b)):
        Y = y+14*(2*i-1)
        net(x-71,Y+6,n,"end")
        h(x-63,x-21 if nor else x-29,Y)
    if nor:
        d = f"M{x-28},{y-27} Q{x+13},{y-28} {x+34},{y} Q{x+13},{y+28} {x-28},{y+27} Q{x-10},{y} {x-28},{y-27}"
    else:
        d = f"M{x-29},{y-26} H{x+5} a26 26 0 0 1 0 52 H{x-29}Z"
    emit(f'<path d="{d}" fill="white" stroke="{INK}" stroke-width="2.2"/>')
    t = x+40 if nor else x+37
    dot(t,y,5.8,INK,"white")
    h(t+6,x+64,y)
    net(x+72,y+6,out,"start")
    txt(x,y-40,"M"+k+"*",15,MUTED,"middle")


def detector():
    sheet("04_detector", "Resistive-discharge time-amplifying PFD", "PD", 1580, 1355,
          "Asterisks group the transistors of one CMOS logic gate. PMOS bodies connect to vdd and NMOS bodies to vss.")
    for j,k in enumerate(("u","d")):
        src = ("ref","fb")[j]
        A, B, Z, Q, G, F, X = [k+s for s in ("arm","b","z","q","g","fast","x")]
        y = 287+466*j
        section(y-181, ("Reference    /    UP", "Feedback    /    DOWN")[j], "Edge storage       ·       conditional discharge       ·       output limiting")
        # Input arm and dynamic storage.
        fet("M"+k+"a",141,y-74,A,src,VDD,VDD)
        fet("M"+k+"b",141,y+56,A,"rst",VSS,VSS)
        rail(141,y-121,VDD)
        v(141,y-121,y-100)
        v(141,y-48,y+30)
        v(141,y+82,y+107)
        rail(141,y+107,VSS)
        dot(141,y-12)
        wire((141,y-12),(223,y-12),(223,y+89),(288,y+89))
        net(196,y-22,A)
        for idx,(suf,gate,d,s,body) in enumerate([("c","rstb",B,VDD,VDD),("d",src,B,Z,VSS),("e",A,Z,VSS,VSS)]):
            Y = y-77+83*idx
            fet("M"+k+suf,334,Y,d,gate,s,body,stub=idx!=2)
            if idx:
                v(334,Y-57,Y-26)
        v(334,y-121,y-103)
        rail(334,y-121,VDD)
        v(334,y+115,y+140)
        rail(334,y+140,VSS)
        net(352,y+51,Z,"start")
        dot(334,y-36)
        h(334,424,y-36)
        net(381,y-46,B)
        inverter(k+"edge",477,y-36,B,Q,False,False)
        h(530,573,y-36)
        net(551,y-46,Q)
        inverter(k+"hold",626,y-36,Q,B,False,False)
        wire((679,y-36),(706,y-36),(706,y+44),(399,y+44),(399,y-36))
        dot(399,y-36)
        net(551,y+68,B)
        v(746,y-138,y+152,"#c5d2da",1.5)
        # Both discharge resistors share the sensed node.
        fet("M"+k+"set",896,y-67,X,"rstb",VDD,VDD)
        v(896,y-121,y-93)
        rail(896,y-121,VDD)
        v(896,y-41,y)
        h(896,1410,y)
        net(1097,y-11,X)
        shunt("C"+X,972,y,X,dy=136)
        dot(972,y)
        for t,(x,gate) in enumerate([(1157,Q),(1339,F)]):
            n = k+str(t+1)
            inter = k+"r"+str(t+1)
            passive("R"+n,x,y+32,y,y+66,X,inter)
            net(x+11,y+75,inter,"start")
            fet("M"+n,x,y+108,inter,gate,VSS,VSS)
            v(x,y+66,y+82)
            v(x,y+134,y+152)
            rail(x,y+152,VSS)
            dot(x,y)
        inverter(k+"sense",1463,y,X,k+"i",False,False)
        net(1514,y+31,k+"i")
        logic(k+"en",167,y+214)
        inverter(k+"sw",490,y+214,G,F)
        chain(k+"j "+k+"o",1148,y+214,166)
    section(1036, "Common acknowledge and reset", "uq, dq   →   sw1                         uout, dout   →   rst, rstb")
    logic("ack",169,1134)
    chain("sw0 sw1",451,1134,150)
    logic("clear",863,1134)
    chain("ra0 ra1 rst rstb",1100,1134,122)
    txt(32,1250,"ux, dx     /     precharged sense nodes",18,MUTED)
    txt(774,1250,"sw1     /     selects the second discharge path after both input edges",18,MUTED)
    save()


def filter_sheet():
    sheet("05_loop_filter", "Charge pump and dual-path loop filter", "LF", 1590, 1130,
          "Blue vt is the integral control VI in the report. PMOS bodies connect to vdd and NMOS bodies to vss. Asterisks denote CMOS gates.")
    section(104, "Charge steering and sampling", "S1    /    tracking and acquisition                           S2    /    common-mode reset")
    chain("ubo ubd",141,225,176)
    chain("dbo dbd",141,390,176)
    # The PMOS is driven from uob, before the second UP inverter.
    fet("Mpump",570,225,"v1","uob",VDD,VDD)
    fet("Mdrain",570,390,"v1","dop",VSS,VSS)
    v(570,162,199)
    rail(570,162,VDD)
    v(570,251,364)
    v(570,416,457)
    rail(570,457,VSS)
    h(570,700,303)
    dot(570,303)
    net(641,291,"v1")
    shunt("Cone",700,303,"v1",dy=154)
    for x, k, n2, en, inv, mode in [(925,"small","v2","sample","sampleb","S1   /   Track"),
                                    (1374,"wide","v2","wide","wideb","S1   /   Acquire"),
                                    (1159,"set","cm","res","ressb","S2   /   Reset")]:
        Y = 226 if k!="set" else 466
        tg(k+"n",k+"p",x,Y,"v1",n2,en,inv)
        txt(x+134,Y+78,mode,16,TEAL,"middle",700)
    section(642, "Proportional RC and transconductance integrator", "vp     /     proportional output                                      vt     /     integral output")
    # Shared VP node, source-coupled pair and mirror load.
    passive("Rpole",257,849,110,562,"v2","vp",True)
    net(110,837,"v2")
    shunt("Ctwo",110,849,"v2",dy=125)
    dot(406,849)
    shunt("Cpole",406,849,"vp",dy=125)
    net(485,837,"vp")
    fet("Mlds",608,740,"gd","gd",VDD,VDD,flip=True,stub=False)
    fet("Mldr",944,740,"ci","gd",VDD,VDD,stub=False)
    wire((608,714),(608,699),(944,699),(944,714))
    rail(776,699,VDD)
    h(654,898,740)
    wire((608,791),(699,791),(699,740))
    dot(699,740)
    net(765,728,"gd")
    fet("Mins",608,849,"gd","vp","gs",VSS,stub=False)
    fet("Minr",944,849,"ci","cm","gs",VSS,flip=True)
    for x in [608,944]:
        v(x,766,823)
        v(x,875,922)
        dot(x,791)
    h(608,944,922)
    net(736,910,"gs")
    dot(776,922)
    v(776,922,957)
    fet("Mtail",776,983,"gs","cm",VSS,VSS)
    v(776,1009,1041)
    rail(776,1041,VSS)
    passive("Rfour",1282,791,944,1461,"ci","vt",True)
    dot(1128,791)
    net(1084,778,"ci")
    net(1461,778,"vt")
    shunt("Cint",1128,791,"ci",dy=183)
    shunt("Cfour",1461,791,"vt",dy=183)
    save()


def tspc(k,base,y):
    # Dynamic register. Fold the X and Y intermediate nodes to their gate fanouts.
    t = ["M"+k+str(j) for j in range(1,10)]
    data = devices[t[0]][1][1]
    ck = devices[t[1]][1][1]
    q = devices[t[6]][1][0]
    a,b,c,x,u = [k+s for s in ("a","b","c","x","y")]
    rows = [(a,data,VDD,VDD),(x,ck,a,VDD),(x,data,VSS,VSS),
            (u,ck,VDD,VDD),(u,x,b,VSS),(b,ck,VSS,VSS),
            (q,u,VDD,VDD),(q,ck,c,VSS),(c,u,VSS,VSS)]
    for col in range(3):
        X = base+col*224
        rail(X,y-136,VDD)
        rail(X,y+136,VSS)
        for row, dy in enumerate([-90,0,90]):
            j = col*3+row
            fet(t[j],X,y+dy,*rows[j],stub=j not in (4,6,8))
        for lo,hi in [(-136,-116),(-64,-26),(26,64),(116,136)]:
            v(X,y+lo,y+hi)
    wire((base,y+45),(base+108,y+45),(base+108,y),(base+178,y))
    dot(base,y+45)
    net(base+59,y+35,x)
    wire((base+224,y-45),(base+342,y-45),(base+342,y-90),(base+402,y-90))
    dot(base+224,y-45)
    wire((base+342,y-45),(base+342,y+90),(base+402,y+90))
    dot(base+342,y-45)
    net(base+285,y-55,u)
    h(base+448,base+539,y-45)
    dot(base+448,y-45)
    net(base+510,y-55,q)
    txt(base-98,y+168,f"{k}     /     {data}    →    {q}",17,TEAL,weight=700)


def division():
    sheet("06_divider", "Divide-by-52 feedback and retiming", "DIV", 1560, 2510,
          "TSPC clocking and register names follow the extracted netlist. Asterisks group CMOS gates. The /13 register taps z3 and z5 feed timing.")
    section(103,"Two divide-by-two prescalers", "ck   →   dv2   →   ck2   →   dv4   →   ck4")
    for i in (0,1):
        tspc("pre"+str(i),164+765*i,292)
        k = str(2<<i)
        chain("b"+k+" c"+k,320+i*765,537,194)
    section(642,"Modulo-13 counter and retimer", "The seven register outputs are z0 through z6. The retimer produces fbb.")
    for j in range(8):
        tspc("j"+str(j) if j < 7 else "ret",164+765*(j%2),840+365*(j//2))
    section(2174,"Terminal count and recovery", "z6b is shared by the retimer input and the counter logic")
    inverter("j6b",196,2277,"z6","z6b")
    logic("or56",483,2277)
    logic("bad30",786,2277)
    logic("new",1089,2277)
    inverter("fd",1391,2277,"next0","fd")
    inverter("ret0",484,2393,"z6b","div13")
    inverter("fb",1090,2393,"fbb","fb")
    for y0,y1 in [(142,571),(686,2111)]:
        v(779,y0,y1,"#c5d2da",1.5)
    save()


def timing():
    sheet("07_timing", "Sampling, reset and acquisition control", "DET", 1570, 950,
          "M* groups one CMOS gate. The LD node discharges through Mkill during large phase errors. NMOS bodies use vss and PMOS bodies use vdd.")
    section(105,"Decoder and delayed reset", "z3, z5   /   divider state")
    inverter("pt3",192,197,"z3","b3")
    inverter("pt5",192,302,"z5","b5")
    logic("sample",545,197)
    inverter("samplebar",942,197,"sample","sampleb")
    logic("sett",1329,197)
    chain("sd0 sd1 sd2 sd3 sd4 sd5 res ress",205,413,162)
    section(540,"Pulse-width detection and acquisition switch", "wide enables the second S1 branch on sheet 05")
    logic("active",186,696)
    passive("Rwindow",399,696,324,535,"idle","short",True)
    net(339,721,"idle")
    net(504,683,"short")
    dot(493,696)
    shunt("Cwindow",493,696,"short",dy=135,side=-1)
    inverter("loss",588,696,"short","large",False,True)
    passive("Rkeep",852,643,591,696,VDD,"ld")
    rail(852,591,VDD)
    v(852,696,750)
    dot(852,696)
    fet("Mkill",852,776,"ld","large",VSS,VSS)
    v(852,802,831)
    rail(852,831,VSS)
    h(852,1018,696)
    dot(947,696)
    net(908,684,"ld")
    shunt("Ckeep",947,696,"ld",dy=135)
    inverter("flag",1071,696,"ld","acq",False,True)
    logic("wide",1359,648)
    inverter("widebuf",1359,807,"wideb","wide")
    save()


def tap_bias():
    sheet("08_buffer_bias", "RF tap, limiter and bias generators", "BUF BIAS", 1430, 960,
          "The three balancing capacitors terminate the other phases. Inverter pairs use complementary NMOS and PMOS devices with rail-tied bodies.")
    section(106,"Capacitive pickup and four-stage limiter", "ip    /    high-impedance observation                         ck    /    divider input")
    net(58,280,"ip")
    passive("Csn",176,292,58,509,"ip","sn",True)
    dot(303,292)
    passive("Rsn",303,229,167,292,"vc","sn",rev=True)
    rail(303,167,"vc")
    dot(414,292)
    shunt("Csh",414,292,"sn",dy=114)
    net(357,280,"sn")
    chain("sn sn1 sn2 sn3",562,292,227,False)
    for j,leg in enumerate(["in","qp","qn"]):
        X=677+227*j
        rail(X,368,leg)
        shunt("Csn"+leg,X,368,leg,dy=96)
    section(565,"Supply-derived bias references", "vc    /    RF return                          vb    /    gate bias                          cm    /    sampler and integrator")
    for j,b in enumerate(["vc","vb","cm"]):
        x=158+459*j
        rail(x,650,VDD)
        passive("R"+b+"v",x,706,650,759,VDD,b)
        h(x,x+164,759)
        dot(x,759)
        net(x+81,747,b)
        shunt("R"+b+"g",x,759,b,dy=110)
        shunt("C"+b,x+164,759,b,dy=110)
    save()


if __name__ == "__main__":
    oscillator()
    banks()
    proportional()
    detector()
    filter_sheet()
    division()
    timing()
    tap_bias()
    if used != set(devices) or len(used) != 470:
        raise ValueError("Check coverage: " + str(sorted(set(devices) - used)))
    print("8 sheets. 470 netlist entries checked, including four mutual couplings.")
