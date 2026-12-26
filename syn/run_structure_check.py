#!/usr/bin/env python3
"""Trial synthesis, CDC/RDC structure and SDC object check with Yosys (OSS CAD Suite, variable OSSCAD).

    python run_structure_check.py --out DIR

For each configuration the files of rtl/filelist.f are flattened and mapped to generic gates. From the netlist:
  size  flip-flops by clock and generic gates;
  CDC   every flip-flop whose data cone starts at a flip-flop of another clock, or at an input of another domain;
  SCAN  clock and edge of every flip-flop with i_scan_mode = 1: the capture clock shall use one edge only;
  RDC   every flip-flop with an asynchronous reset, by reset source, and data crossing reset domains in one clock;
  SDC   the constraint file is executed by a Tcl interpreter in which get_ports and get_pins must find an object.
This is structure, not timing: no cell library is used, so there is no slack, area in um2 or power, and it does
not replace a sign-off CDC or STA tool.
"""
import argparse, collections, concurrent.futures, fnmatch, functools, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
RTL = os.path.join(HERE, "..", "rtl")
TOP = "m_vlsit_hyperram_controller"
CFG = {"x8": {}, "x16": {"PARA_MEM_DQ_W": 16}, "x8w64async": {"PARA_AXI_DATA_W": 64, "PARA_AXI_CLK_ASYNC": 1},
       "x16w64cs2": {"PARA_MEM_DQ_W": 16, "PARA_AXI_DATA_W": 64, "PARA_NUM_CS": 2}}


def synth(name, out, reuse=False):
    with open(os.path.join(RTL, "filelist.f"), encoding="utf-8") as fh:
        files = [x.strip() for x in fh if x.strip() and not x.startswith("#")]
    js = os.path.abspath(os.path.join(out, name + ".json")).replace("\\", "/")
    if reuse:
        with open(js, encoding="utf-8") as fh, open(os.path.join(out, name + ".yosys.log"), encoding="utf-8") as lg:
            return json.load(fh)["modules"][TOP], lg.read()
    par = " ".join("-G %s=%d" % kv for kv in CFG[name].items())
    ys = ("read_slang -DVLSIT_SYNTHESIS --top %s %s %s; hierarchy -check -top %s; synth -flatten -top %s; "
          "stat; check; write_json %s" % (TOP, par, " ".join(files), TOP, TOP, js))
    p = subprocess.run([os.path.join(os.environ.get("OSSCAD", ""), "bin", "yosys") if os.environ.get("OSSCAD") else "yosys",
                        "-m", "slang", "-l", os.path.abspath(os.path.join(out, name + ".yosys.log")), "-p", ys],
                       cwd=RTL, capture_output=True, text=True)
    if p.returncode:
        return None, p.stdout + p.stderr
    with open(js, encoding="utf-8") as fh:
        return json.load(fh)["modules"][TOP], p.stdout


def base(n):
    return n.split("[")[0]


def domain_of_port(p):
    if p.startswith(("i_apb", "o_apb")):
        return "i_clk_apb"
    if p.startswith("i_axi"):
        return "AXI"
    return None


def analyse(mod, cfg):
    name = {}
    for n, d in mod["netnames"].items():
        for i, b in enumerate(d["bits"]):
            if not isinstance(b, int):
                continue
            cand = n if len(d["bits"]) == 1 else "%s[%d]" % (n, i)
            old = name.get(b)
            key = (d.get("hide_name", 0), "reg_" not in cand, len(cand))
            if old is None or key < old[0]:
                name[b] = (key, cand)
    drv, port_in = {}, {}
    for n, d in mod["ports"].items():
        if d["direction"] == "input":
            for b in d["bits"]:
                port_in[b] = n
    cells = mod["cells"]
    for c, d in cells.items():
        for p, bits in d["connections"].items():
            if d["port_directions"].get(p) == "output":
                for b in bits:
                    drv[b] = c

    def root(b):
        """Follow buffers and inverters of a clock or reset net to its source."""
        inv = False
        while b in drv:
            c = cells[drv[b]]
            t = c["type"]
            if t in ("$_NOT_", "$_BUF_"):
                inv ^= t == "$_NOT_"
                b = c["connections"]["A"][0]
            else:
                return "logic", inv
        return port_in.get(b, "const"), inv

    def level(b, val):
        """Value of a clock net for given values of the input ports; None when it is not a function of them."""
        if not isinstance(b, int):
            return int(b) if b in ("0", "1") else None
        if b in port_in:
            return val.get(port_in[b])
        if b not in drv:
            return None
        c = cells[drv[b]]
        v = {p: level(x[0], val) for p, x in c["connections"].items() if c["port_directions"].get(p) == "input"}
        fn = {"$_NOT_": lambda: 1 - v["A"], "$_BUF_": lambda: v["A"], "$_XOR_": lambda: v["A"] ^ v["B"],
              "$_XNOR_": lambda: 1 - (v["A"] ^ v["B"]), "$_AND_": lambda: v["A"] & v["B"], "$_OR_": lambda: v["A"] | v["B"],
              "$_NAND_": lambda: 1 - (v["A"] & v["B"]), "$_NOR_": lambda: 1 - (v["A"] | v["B"]),
              "$_ANDNOT_": lambda: v["A"] & (1 - v["B"]), "$_ORNOT_": lambda: v["A"] | (1 - v["B"]),
              "$_MUX_": lambda: v["B"] if v["S"] else v["A"]}.get(c["type"])
        return None if fn is None or None in v.values() else fn()

    clk_ports = [n for n in mod["ports"] if n.startswith("i_clk")]
    seen = {}

    def clock_of(b, scan):
        """Clock port and inversion of a clock net with i_scan_mode = scan."""
        if (b, scan) not in seen:
            r = ("logic", False)
            for n in clk_ports:
                lo, hi = (level(b, {n: x, "i_scan_mode": scan}) for x in (0, 1))
                if None not in (lo, hi) and lo != hi:
                    r = (n, lo == 1)
            seen[(b, scan)] = r
        return seen[(b, scan)]

    ffs = {}
    for c, d in cells.items():
        t = d["type"]
        if not ("DFF" in t or "DLATCH" in t):
            continue
        con = d["connections"]
        rst = root(con["R"][0])[0] if "R" in con and t.startswith(("$_DFF_", "$_DFFE_")) and len(t.split("_")[2]) >= 3 else None
        neg = t.split("_")[2][0] == "N"
        fun, scn = (clock_of(con["C"][0], m) if "C" in con else ("LATCH", False) for m in (0, 1))
        ffs[c] = dict(clk=fun[0], edge="fall" if fun[1] ^ neg else "rise", sclk=scn[0], sedge="fall" if scn[1] ^ neg else "rise", q=con["Q"][0], rst=rst,
                      dins=[x for p in ("D", "E") if p in con for x in con[p]], type=t)
    qff = {v["q"]: k for k, v in ffs.items()}
    # Sources of a net (flip-flops and input ports) as a bit set, computed once per net, inputs first.
    srcs, idx, memo = [], {}, {}

    def leaf(x):
        key = ("ff", qff[x]) if x in qff else ("port", port_in[x])
        if key not in idx:
            idx[key] = len(srcs)
            srcs.append(key)
        return 1 << idx[key]

    def fanin(x):
        c = cells[drv[x]]
        return [y for p, bits in c["connections"].items() if c["port_directions"].get(p) == "input"
                for y in bits if isinstance(y, int)]

    def cone(b):
        todo = [b] if isinstance(b, int) else []
        while todo:
            x = todo[-1]
            if x in memo:
                todo.pop()
            elif x in qff or x in port_in:
                memo[x] = leaf(x)
            elif x not in drv:
                memo[x] = 0
            else:
                ins = fanin(x)
                need = [y for y in ins if y not in memo]
                if need:
                    todo.extend(need)
                else:
                    memo[x] = functools.reduce(lambda p, y: p | memo[y], ins, 0)
        v, out = memo.get(b, 0), []
        while v:
            low = v & -v
            out.append(srcs[low.bit_length() - 1])
            v ^= low
        return out

    axi_clk = "i_clk_axi" if cfg.get("PARA_AXI_CLK_ASYNC") else "i_clk_core"
    cdc, rdc = collections.defaultdict(set), collections.defaultdict(set)
    for c, f in ffs.items():
        for b in f["dins"]:
            for kind, s in cone(b):
                if kind == "ff":
                    sc = ffs[s]["clk"]
                    if sc != f["clk"]:
                        cdc[(sc, f["clk"], base(name[ffs[s]["q"]][1]), base(name[f["q"]][1]))].add(c)
                    elif ffs[s]["rst"] and f["rst"] and ffs[s]["rst"] != f["rst"]:
                        rdc[(ffs[s]["rst"], f["rst"], base(name[ffs[s]["q"]][1]), base(name[f["q"]][1]))].add(c)
                else:
                    sc = domain_of_port(s)
                    sc = axi_clk if sc == "AXI" else sc
                    if s in ("i_mem_pwr_good", "i_hb_rwds") or (sc and sc != f["clk"]) or \
                       (s == "i_hb_dq" and f["clk"] != "i_clk_cap"):
                        cdc[("port", f["clk"], s, base(name[f["q"]][1]))].add(c)
    return ffs, cdc, rdc


def sdc_check(mod, async_axi):
    """Execute the SDC; every get_ports or get_pins pattern must match the elaborated design."""
    import tkinter
    tcl = tkinter.Tcl()
    ports = []
    for n, d in mod["ports"].items():
        ports.append(n)
        ports += ["%s[%d]" % (n, i) for i in range(len(d["bits"]))]
    nets = set(mod["netnames"])
    bad, clocks, cmds = [], [], [0]

    def match(pat, pool):
        return [x for x in pool if fnmatch.fnmatchcase(x, pat.replace("[", "[[]") if "[" in pat else pat)]

    def get_ports(lst):
        r = []
        for pat in tcl.splitlist(lst):
            m = match(pat, ports)
            if not m:
                bad.append("get_ports " + pat)
            r += m
        return tuple(r)

    def get_pins(pat):
        n = pat.replace("/", ".").split("[")[0]
        if n not in nets:
            bad.append("get_pins " + pat)
        return pat

    def get_clocks(lst):
        for c in tcl.splitlist(lst):
            if c not in clocks:
                bad.append("get_clocks " + c)
        return lst

    def clock(*a):
        clocks.append(a[a.index("-name") + 1])
        cmds[0] += 1

    def other(*a):
        if "-clock" in a and a[a.index("-clock") + 1] not in clocks:
            bad.append("clock " + a[a.index("-clock") + 1])
        cmds[0] += 1

    for n, f in (("get_ports", get_ports), ("get_pins", get_pins), ("get_clocks", get_clocks),
                 ("create_clock", clock), ("create_generated_clock", clock)):
        tcl.createcommand(n, f)
    for n in ("set_clock_uncertainty", "set_case_analysis", "set_max_delay", "set_false_path", "set_input_delay",
              "set_output_delay"):
        tcl.createcommand(n, other)
    tcl.eval("proc unknown_cmd args {}")
    tcl.setvar("HR_AXI_ASYNC", str(async_axi))
    # A bus bit in a pin name such as i_ck_div[1] is a name in SDC, not a Tcl command.
    tcl.createcommand("1", lambda: "[1]")
    tcl.createcommand("*", lambda: "[*]")
    with open(os.path.join(HERE, "..", "sdc", TOP + ".sdc"), encoding="utf-8") as fh:
        tcl.eval(fh.read())
    return cmds[0], clocks, bad


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--reuse", action="store_true", help="analyse the netlists of an earlier run in --out")
    ap.add_argument("--config", nargs="*", default=list(CFG))
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    if os.environ.get("OSSCAD"):
        r = os.environ["OSSCAD"]
        os.environ["PATH"] = os.pathsep.join([os.path.join(r, "bin"), os.path.join(r, "lib"), os.environ["PATH"]])
    rc = 0
    with concurrent.futures.ThreadPoolExecutor(4) as ex:
        res = list(ex.map(lambda c: synth(c, a.out, a.reuse), a.config))
    for cfg, (mod, log) in zip(a.config, res):
        print("== %s %s" % (cfg, CFG[cfg] or "defaults"))
        if mod is None:
            print("\n".join(log.splitlines()[-8:]))
            rc = 1
            continue
        ffs, cdc, rdc = analyse(mod, CFG[cfg])
        latch = [c for c, f in ffs.items() if "DLATCH" in f["type"]]
        by = collections.Counter(f["clk"] for f in ffs.values())
        print("size: flip-flops %d %s, gates %d, latches %d" % (len(ffs), dict(by), len(mod["cells"]) - len(ffs), len(latch)))
        prob = [x for x in log.splitlines() if "found and reported" in x.lower()]
        for tag, ck, ed in (("function", "clk", "edge"), ("scan", "sclk", "sedge")):
            print("%s mode clocks: %s" % (tag, dict(sorted(collections.Counter(f[ck] + " " + f[ed] for f in ffs.values()).items()))))
        cap = {(f["sclk"], f["sedge"]) for f in ffs.values() if f["clk"] == "i_clk_cap"}
        print("scan bypass of the capture clock: %s" % ("one clock, one edge" if len(cap) == 1 else "MIXED %s" % sorted(cap)))
        rc |= len(cap) != 1
        print("yosys check: " + (prob[-1].strip() if prob else "no line"))
        print("resets: %s" % dict(collections.Counter(str(f["rst"]) for f in ffs.values())))
        for tag, lst in (("CDC", cdc), ("RDC", rdc)):
            grp = collections.defaultdict(list)
            for k in lst:
                grp[k[:3]].append(k[3])
            print("%s: %d source registers or ports" % (tag, len(grp)))
            for k, v in sorted(grp.items()):
                print("  %s %s -> %s: %s -> %s%s" % (tag, k[0], k[1], k[2], ", ".join(sorted(v)[:2]),
                                                   " and %d more" % (len(v) - 2) if len(v) > 2 else ""))
        n, clocks, bad = sdc_check(mod, CFG[cfg].get("PARA_AXI_CLK_ASYNC", 0))
        print("SDC: %d commands, clocks %s, unmatched objects: %s" % (n, " ".join(clocks), bad or "none"))
        rc |= bool(bad) or bool(latch)
    print("RESULT: %s" % ("FAIL" if rc else "PASS"))
    return rc


if __name__ == "__main__":
    sys.exit(main())
