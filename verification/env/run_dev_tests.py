#!/usr/bin/env python3
"""Run the device-model tests of the HyperRAM controller with Icarus Verilog.

    python run_dev_tests.py --out DIR [--rtl DIR] [--before] [--bug BUG-003 ...] [--jobs 4] [--list]

--out     folder for the compiled models, the logs and results.json (required, not in the repository)
--rtl     folder with changed copies of RTL files; a file found there replaces the one of rtl/
--before  the RTL is the one before the fixes: a test passes this script when it gives the result
          recorded in column "before" of CASES
Icarus Verilog is taken from PATH or from the folder in the variable OSSCAD.
Exit code 0: every run gave the expected result. 1: at least one did not.
"""
import argparse, concurrent.futures as cf, json, os, re, subprocess, sys

IP = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
RTL = os.path.join(IP, "rtl")
# name: (DQ width, AXI width, chip selects, asynchronous AXI clock, read buffer, write buffer)
CONFIGS = {
    "x8": (8, 32, 1, 0, 256, 256), "x8w64": (8, 64, 1, 0, 256, 256), "x8w64b64": (8, 64, 1, 0, 64, 64),
    "x8cs2": (8, 32, 2, 0, 256, 256), "x8async": (8, 32, 1, 1, 256, 256), "x16": (16, 32, 1, 0, 256, 256),
    "x16w64": (16, 64, 1, 0, 256, 256), "x16w64b64": (16, 64, 1, 0, 64, 64), "x16cs2": (16, 32, 2, 0, 256, 256),
}
# (bug, configuration, test and options, result on the RTL before the fixes)
CASES = [
    ("BUG-001", "x16", "basic +NODPD", "FAIL"), ("BUG-001", "x16", "rand", "FAIL"),
    ("BUG-001", "x16w64b64", "rand", "FAIL"), ("BUG-001", "x16cs2", "rand", "FAIL"),
    ("BUG-002", "x16", "basic", "FAIL"),
    ("BUG-020", "x16", "wrap +BLEN=3", "FAIL"), ("BUG-020", "x16", "wrap +BLEN=2", "FAIL"), ("BUG-020", "x16", "wrap +BLEN=2 +GRP=32", "FAIL"),
    ("BUG-006", "x8w64b64", "wrap +BLEN=0", "FAIL"), ("BUG-006", "x8w64b64", "wrwrap +BLEN=0", "FAIL"),
    ("BUG-014", "x8", "oddwr +BLEN=2 +HYB=0", "FAIL"),
    ("BUG-003", "x8", "wrap +BLEN=1 +CSM=50", "FAIL"), ("BUG-003", "x8", "wrap +BLEN=1 +CSM=50 +HYB=0", "FAIL"),
    ("BUG-003", "x8", "wrap +BLEN=1 +CSM=30", "FAIL"), ("BUG-003", "x8w64", "wrap +BLEN=0 +CSM=60", "FAIL"),
    ("BUG-003", "x16", "wrap +BLEN=3 +GRP=64 +CSM=30", "FAIL"), ("BUG-003", "x8", "wrap +BLEN=1", "PASS"),
    ("BUG-007", "x8", "latersv +FIX=0 +COL=1 +DSV10=120 +CSS=1", "FAIL"),
    ("BUG-007", "x8", "latersv +FIX=0 +COL=1 +DSV10=170 +CSS=2", "FAIL"),
    ("BUG-007", "x8", "latersv +FIX=0 +COL=2 +DSV10=50 +CSS=1", "PASS"),
    ("BUG-007", "x8", "rand +LAT=3 +FIX=0 +COL=2", "PASS"),
    ("BUG-004", "x8", "stop +MERGE=0", "FAIL"), ("BUG-004", "x8", "stop", "PASS"),
    ("BUG-004", "x8", "stop +MERGE=0 +NOCMD", "PASS"),
    ("BUG-005", "x8", "abort +TMO=32 +FROM=18 +TO=22", "FAIL"), ("BUG-005", "x8", "abort +TMO=32 +FROM=22 +TO=27", "PASS"),
    ("BUG-017", "x8", "arb +ARB=0", "FAIL"), ("BUG-017", "x8", "arb +ARB=1", "FAIL"), ("BUG-017", "x8", "arb +ARB=2", "FAIL"),
    ("BUG-017", "x8", "arbw +ARB=0 +NR=300", "PASS"), ("BUG-017", "x8", "cmdmrg +NR=300", "PASS"),
    ("BUG-008", "x8", "ftmo", "FAIL"),
    ("BUG-009", "x8", "refen", "FAIL"), ("BUG-009", "x8", "stopen", "FAIL"),
    ("BUG-010", "x8cs2", "resume", "FAIL"),
    ("BUG-011", "x8async", "idasync", "FAIL"), ("BUG-011", "x8", "idapb", "FAIL"),
    ("BUG-012", "x8", "idle", "FAIL"), ("BUG-012", "x8", "idle +DIV=8", "FAIL"),
    ("BUG-013", "x8", "csbad +CSM=19", "FAIL"), ("BUG-013", "x8", "csbad +CSM=17 +LAT=5 +CSS=3", "FAIL"),
    ("BUG-013", "x8", "csmin +CSM=20", "PASS"), ("BUG-013", "x16", "csmin +CSM=20", "PASS"),
    ("BUG-015", "x8", "perf +BYTES=32 +FIX=0 +MIN=50", "PASS"), ("BUG-015", "x8", "perf +BYTES=64 +FIX=0 +MIN=65", "PASS"),
    ("BUG-015", "x8", "perf +BYTES=256 +FIX=0 +MIN=90", "FAIL"), ("BUG-015", "x8", "perf +BYTES=1024 +NQ=40 +FIX=0 +MIN=90", "FAIL"),
    ("BUG-015", "x8w64", "perf +BYTES=1024 +NQ=40 +FIX=0 +MIN=90", "FAIL"), ("BUG-015", "x16", "perf +BYTES=1024 +NQ=160 +FIX=0 +MIN=90", "FAIL"),
    ("BUG-016", "x8", "errcnt", "FAIL"),
    ("BUG-018", "x8", "ckctr +DIV=2", "PASS"), ("BUG-018", "x8", "ckctr +DIV=4", "FAIL"), ("BUG-018", "x8", "ckctr +DIV=6", "FAIL"),
    ("BUG-018", "x8", "ckctr +DIV=8", "FAIL"), ("BUG-018", "x8", "rand +DIV=6", "PASS"),
    ("BUG-019", "x8", "capovr", "FAIL"), ("BUG-026", "x8", "wrlost", "FAIL"),
    ("REGRESSION", "x8", "arlat +FIX=0", "PASS"), ("REGRESSION", "x8", "rand +POST=1", "PASS"), ("REGRESSION", "x16w64", "rand", "PASS"), ("REGRESSION", "x8", "rand +CSM=800 +FIX=0", "PASS"),
    ("REGRESSION", "x8", "basic", "PASS"), ("REGRESSION", "x8", "rand", "PASS"), ("REGRESSION", "x8w64", "rand", "PASS"),
    ("REGRESSION", "x8", "rand +FIX=0 +COL=2", "PASS"), ("REGRESSION", "x8w64b64", "rand", "FAIL"),
    ("BUG-031", "x8", "fifthwr +NR=40", "FAIL"), ("BUG-031", "x8", "fifthwr +NR=40 +POST=1", "FAIL"), ("BUG-031", "x16w64", "fifthwr +NR=40", "FAIL"),
    ("BUG-032", "x8", "fixend", "FAIL"), ("BUG-032", "x16cs2", "fixend", "FAIL"),
    ("BUG-029", "x8", "scan", "FAIL"), ("BUG-029", "x16", "scan", "FAIL"),
    ("REGRESSION", "x8cs2", "rand", "PASS"), ("REGRESSION", "x8async", "rand", "PASS"),
    ("REGRESSION", "x16", "rand +FIX=0 +COL=2", "FAIL"), ("REGRESSION", "x16", "rand +BLEN=2 +CSM=40", "FAIL"),
]


def tool(name):
    root = os.environ.get("OSSCAD")
    return os.path.join(root, "bin", name) if root else name


def sources(override):
    out = []
    with open(os.path.join(RTL, "filelist.f"), encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if line and not line.startswith("#"):
                copy = os.path.join(override, line) if override else ""
                if copy and not os.path.isfile(copy):
                    copy = os.path.join(override, os.path.basename(line))
                out.append(copy if copy and os.path.isfile(copy) else os.path.join(RTL, line))
    return out


def build(cfg, a):
    dq, aw, ncs, asy, rdb, wrb = CONFIGS[cfg]
    tests = os.path.join(IP, "verification", "tests")
    top = "m_vlsit_tb_hyperram_dev"
    par = ["-P%s.%s=%d" % (top, k, v) for k, v in zip(("DQ", "AW", "NCS", "ASYNC", "RDB", "WRB"), (dq, aw, ncs, asy, rdb, wrb))]
    src = sources(a.rtl)
    with open(next(f for f in src if f.endswith("m_vlsit_hyperram_controller.sv")), encoding="utf-8") as fh:
        old = [] if "i_scan_mode" in fh.read() else ["-DHR_NO_SCAN_PORT"]
    cmd = [tool("iverilog"), "-g2012"] + old + [ "-I", tests, "-s", top] + par + ["-o", os.path.join(a.out, cfg + ".vvp"),
           os.path.join(IP, "verification", "models", "m_vlsit_hr_dev_model.sv"), os.path.join(tests, top + ".sv")] + src
    p = subprocess.run(cmd, capture_output=True, text=True)
    with open(os.path.join(a.out, cfg + ".build.log"), "w", encoding="utf-8") as fh:
        fh.write(p.stdout + p.stderr)
    return cfg, p.returncode


def run(case, a):
    bug, cfg, test, before = case
    log = os.path.join(a.out, "%s_%s.log" % (cfg, re.sub(r"[^A-Za-z0-9]+", "_", test)))
    try:
        p = subprocess.run([tool("vvp"), "-n", os.path.join(a.out, cfg + ".vvp")] + ("+T=" + test).split(),
                           capture_output=True, text=True, timeout=a.timeout)
        text = p.stdout + p.stderr
    except subprocess.TimeoutExpired as e:
        text = (e.stdout or b"").decode("utf-8", "replace") + "\nRUN STOPPED after %d s\n" % a.timeout
    with open(log, "w", encoding="utf-8") as fh:
        fh.write(text)
    # No verdict (time limit, crash) is a failure of its own and never the expected result.
    m = re.search(r"^RESULT \S+ (PASS|FAIL|TIMEOUT)", text, re.M)
    res = "NO RESULT" if not m else ("FAIL" if m.group(1) != "PASS" else "PASS")
    want = before if a.before else "PASS"
    info = [x.strip() for x in text.splitlines() if x.startswith("  ") and "AFIFO_MSYNC" not in x]
    return dict(bug=bug, config=cfg, test=test, result=res, expected=want, ok=res == want, log=log, info=info[-1] if info else "")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out"); ap.add_argument("--rtl", default=""); ap.add_argument("--before", action="store_true")
    ap.add_argument("--bug", nargs="*"); ap.add_argument("--jobs", type=int, default=4); ap.add_argument("--timeout", type=int, default=300)
    ap.add_argument("--list", action="store_true")
    a = ap.parse_args()
    cases = [c for c in CASES if not a.bug or c[0] in a.bug]
    if a.list:
        for c in cases:
            print("%-11s %-10s %-45s before: %s" % c)
        return 0
    if not a.out:
        ap.error("--out is required")
    a.out = os.path.abspath(a.out); os.makedirs(a.out, exist_ok=True)
    os.environ["TMP"] = os.environ["TEMP"] = a.out   # make of MSYS2 removes both, Icarus Verilog needs one
    root = os.environ.get("OSSCAD")
    if root:
        os.environ["PATH"] = os.pathsep.join([os.path.join(root, "bin"), os.path.join(root, "lib"), os.environ["PATH"]])
    with cf.ThreadPoolExecutor(a.jobs) as ex:
        bad = [c for c, rc in ex.map(lambda c: build(c, a), sorted({c[1] for c in cases})) if rc]
        if bad:
            print("BUILD FAILED:", ", ".join(bad)); return 1
        res = []
        for r in ex.map(lambda c: run(c, a), cases):
            res.append(r)
            print("%-4s %-11s %-10s %-45s %-9s %s" % ("ok" if r["ok"] else "BAD", r["bug"], r["config"], r["test"], r["result"], r["info"][:110]), flush=True)
    with open(os.path.join(a.out, "results.json"), "w", encoding="utf-8") as fh:
        json.dump(res, fh, indent=1)
    n = sum(not r["ok"] for r in res)
    print("RESULT: %s, %d runs, %d unexpected" % ("PASS" if not n else "FAIL", len(res), n))
    return 1 if n else 0


if __name__ == "__main__":
    sys.exit(main())
