#!/usr/bin/env python3
"""Load or run the formal configurations of hyperram_formal_test_plan.md with the OSS CAD Suite.

  load  build every configuration and list its properties; no solver is started
  run   start SBY for the named configurations (needs the second approval of the plan, Section 9)

The tool folder comes from --suite or the variable OSS_CAD_SUITE. --work is outside the repository.
"""
import argparse, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
RTL = HERE.parents[1] / "rtl"

# name: (wrapper, top of the RTL for the mixed reader or None, wrapper parameters, commands, clocks)
CUT_RING = ["cutpoint w:u_phy.u_vlsit_cap_ring.o_rd_data w:u_phy.u_vlsit_cap_ring.o_empty "
            "w:u_phy.u_vlsit_cap_ring.o_overrun",
            # The single-clock model has no falling edge: this flop moves half a core clock later.
            "select -assert-count 1 c:*reg_ck_f* t:$dff t:$aldff t:$adff %u %i",
            "setparam -set CLK_POLARITY 1'1 c:*reg_ck_f*"]
CUT_BRIDGE = ["cutpoint w:*u_vlsit_async_axi4_bridge.o_axi_*"]
CONFIGS = {
    "CTRL-X8":       ("hyperram_ctrl_formal", None, {}, CUT_RING, False),
    "CTRL-X8-DIV4":  ("hyperram_ctrl_formal", None, {"P_CK_DIV": 4}, CUT_RING, False),
    "CTRL-X8-PWR":   ("hyperram_ctrl_formal", None, {"P_PWR_ON": 0}, CUT_RING, False),
    "CTRL-X8-CFG":   ("hyperram_ctrl_formal", None, {"P_CFG_CHG": 1}, CUT_RING, False),
    "CTRL-X8-S":     ("hyperram_ctrl_formal", None, {"P_SMALL": 1}, CUT_RING, False),
    "CTRL-X8-S-CFG": ("hyperram_ctrl_formal", None, {"P_SMALL": 1, "P_CFG_CHG": 1}, CUT_RING, False),
    "CTRL-X8-S-PWR": ("hyperram_ctrl_formal", None, {"P_SMALL": 1, "P_PWR_ON": 0}, CUT_RING, False),
    "CTRL-X16":      ("hyperram_ctrl_formal", None, {"P_DQ": 16}, CUT_RING, False),
    "CTRL-X16-S":    ("hyperram_ctrl_formal", None, {"P_DQ": 16, "P_SMALL": 1}, CUT_RING, False),
    "FE-32":         ("hyperram_axi_formal", None, {}, [], False),
    "FE-64":         ("hyperram_axi_formal", None, {"P_AXI": 64, "P_DQ": 16}, [], False),
    "RING":          ("hyperram_ring_formal", "m_vlsit_cap_ring", {},
                      ["connect -set f_wgray \\u_ring.reg_wgray", "connect -set f_rbin \\u_ring.reg_rbin",
                       "connect -set f_wbin_s \\u_ring.w_wbin_s"], True),
    "BUSY":          ("hyperram_busy_formal", None, {}, CUT_BRIDGE, False),
    "TOP-SYNC":      ("hyperram_top_formal", "m_vlsit_hyperram_controller", {},
                      ["connect -set f_init_done \\u_top.w_init_done"], True),
}


def rtl_files():
    lines = (RTL / "filelist.f").read_text(encoding="utf-8").splitlines()
    return [(RTL / l.strip()).resolve().as_posix() for l in lines if l.strip().endswith(".sv")]


def script(name):
    """Yosys commands that build one configuration."""
    top, dut, params, extra, multi = CONFIGS[name]
    prop = (HERE / "props" / (top + ".sv")).as_posix()
    files = " ".join(rtl_files())
    if any(" " in f for f in rtl_files() + [prop]):  # the slang plugin takes quotation marks as part of the name
        raise SystemExit("the repository path must not contain a space")
    pars = " ".join("-G %s=%d" % kv for kv in params.items())
    out = ["plugin -i slang"]
    if dut:  # two clocks: the wrapper needs the Yosys reader because of its global clock
        out += ["read_verilog -formal -sv %s" % prop,
                "read_slang -D VLSIT_SYNTHESIS --top %s %s" % (dut, files)]
    else:
        out += ["read_slang -D VLSIT_SYNTHESIS --top %s %s %s %s" % (top, pars, files, prop)]
    out += ["hierarchy -check -top %s" % top, "proc", "flatten"] + extra + ["prep -top %s" % top]
    return out


def env(suite):
    e = dict(os.environ)
    e["PATH"] = os.pathsep.join([str(Path(suite) / "bin"), str(Path(suite) / "lib"), e["PATH"]])
    return e


def load(name, a):
    d = Path(a.work) / "load"
    d.mkdir(parents=True, exist_ok=True)
    ys = d / (name + ".ys")
    # "check" finds undriven or multiply driven signals; the cell list gives the properties.
    ys.write_text("\n".join(script(name) + ["check", "tee -o %s.cells select -list t:$check t:$assert t:$assume t:$cover" % (d / name).as_posix(),
                  "tee -o %s.stat stat" % (d / name).as_posix()]) + "\n", encoding="utf-8")
    with open(d / (name + ".log"), "w", encoding="utf-8") as log:
        rc = subprocess.run(["yosys", "-q", "-s", str(ys)], env=env(a.suite), stdout=log,
                            stderr=subprocess.STDOUT, timeout=a.timeout, shell=os.name == "nt").returncode
    cells = (d / (name + ".cells"))
    ids = re.findall(r"\b(as_\w+|am_\w+|c_[a-d]\d\w+)", cells.read_text()) if cells.exists() else []
    n = {k: len({i for i in ids if i.startswith(k)}) for k in ("as_", "am_", "c_")}
    return name, rc, n, sorted(set(ids))


def run(name, a):
    d = Path(a.work) / "run"
    d.mkdir(parents=True, exist_ok=True)
    tag = "%s_%s%s" % (name, a.mode, "_" + a.tag if a.tag else "")
    lines = script(name)
    # A solver stops at the first failure, so known failures run apart from the other assertions.
    if a.only:
        lines.append("select -assert-count %d %s" % (len(a.only), " ".join(["c:" + a.only[0]] + ["c:%s %%u" % x for x in a.only[1:]]))
                     if len(a.only) > 1 else "select -assert-count 1 c:%s" % a.only[0])
        lines.append("chformal -assert -remove c:as_* " + " ".join("c:%s %%d" % x for x in a.only))
    if a.skip:
        lines.append("chformal -assert -remove " + " ".join("c:" + x for x in a.skip))
    sby = d / (tag + ".sby")
    sby.write_text("[options]\nmode %s\ndepth %d\ntimeout %d\n%s\n[engines]\n%s\n\n[script]\n%s\n" % (
        a.mode, a.depth, a.timeout, "multiclock on\n" if CONFIGS[name][4] else "", a.engine,
        "\n".join(lines)), encoding="utf-8")
    with open(d / (tag + ".log"), "w", encoding="utf-8") as log:
        rc = subprocess.run(["sby", "-f", str(sby)], cwd=str(d), env=env(a.suite), stdout=log,
                            stderr=subprocess.STDOUT, shell=os.name == "nt").returncode
    return tag, rc


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("action", choices=["load", "run"])
    p.add_argument("configs", nargs="*", help="default: all")
    p.add_argument("--suite", default=os.environ.get("OSS_CAD_SUITE", "C:/Tools/oss-cad-suite"))
    p.add_argument("--work", required=True)
    p.add_argument("--jobs", type=int, default=4)
    p.add_argument("--mode", default="prove", choices=["prove", "bmc", "cover"])
    p.add_argument("--engine", default="abc pdr")
    p.add_argument("--depth", type=int, default=40)
    p.add_argument("--timeout", type=int, default=1800)
    p.add_argument("--only", nargs="*", default=[], help="check only these assertions")
    p.add_argument("--skip", nargs="*", default=[], help="leave these assertions out")
    p.add_argument("--tag", default="", help="suffix of the result folder")
    a = p.parse_args()
    names = a.configs or list(CONFIGS)
    bad = 0
    with ThreadPoolExecutor(a.jobs) as pool:
        if a.action == "load":
            for name, rc, n, _ in pool.map(lambda c: load(c, a), names):
                print("%-14s exit %d  assert %d  assume %d  cover %d" % (name, rc, n["as_"], n["am_"], n["c_"]))
                bad += rc != 0
        else:
            for tag, rc in pool.map(lambda c: run(c, a), names):
                print("%-22s exit %d" % (tag, rc))
                bad += rc != 0
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
