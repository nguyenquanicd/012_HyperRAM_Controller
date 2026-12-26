#!/usr/bin/env python3
"""Elaborate the controller with legal and illegal parameter values (section 8 of the specification).

    python run_param_check.py [--out DIR]

Only the files of rtl/filelist.f are used, so the run also shows that the list is complete. A legal
set must elaborate; an illegal value must stop the elaboration with the $error of the RTL that names
the parameter. DIR takes the temporary files (default: the system folder). Icarus Verilog is taken from PATH or from the folder in the variable OSSCAD.
"""
import argparse, concurrent.futures as cf, os, subprocess, sys

RTL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "rtl")
TOP = "m_vlsit_hyperram_controller"
LEGAL = [{}, {"PARA_MEM_DQ_W": 16, "PARA_AXI_DATA_W": 64, "PARA_NUM_CS": 2}, {"PARA_AXI_CLK_ASYNC": 1},
         {"PARA_WR_BUF_BYTES": 64, "PARA_RD_BUF_BYTES": 2048, "PARA_PAGE_BYTES": 128, "PARA_DLY_TAP_W": 8},
         {"PARA_MEM_SIZE_BYTES": 1024, "PARA_DLY_TAP_W": 1}]
ILLEGAL = [("PARA_AXI_DATA_W", 128), ("PARA_MEM_DQ_W", 32), ("PARA_MEM_SIZE_BYTES", 0),
           ("PARA_MEM_SIZE_BYTES", 1000), ("PARA_MEM_SIZE_BYTES", 67108864), ("PARA_AXI_CLK_ASYNC", 2),
           ("PARA_NUM_CS", 3), ("PARA_DLY_TAP_W", 0), ("PARA_DLY_TAP_W", 9), ("PARA_WR_BUF_BYTES", 32),
           ("PARA_WR_BUF_BYTES", 96), ("PARA_RD_BUF_BYTES", 4096), ("PARA_RD_BUF_BYTES", 100),
           ("PARA_PAGE_BYTES", 64), ("PARA_PAGE_BYTES", 1000)]


def elaborate(par):
    with open(os.path.join(RTL, "filelist.f"), encoding="utf-8") as fh:
        files = [x.strip() for x in fh if x.strip() and not x.startswith("#")]
    cmd = [os.path.join(os.environ["OSSCAD"], "bin", "iverilog") if os.environ.get("OSSCAD") else "iverilog",
           "-g2012", "-t", "null", "-s", TOP] + ["-P%s.%s=%d" % (TOP, k, v) for k, v in par.items()] + files
    p = subprocess.run(cmd, cwd=RTL, capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out")
    a = ap.parse_args()
    if a.out:
        # make of MSYS2 removes TMP and TEMP, and Icarus Verilog needs one of them.
        os.makedirs(a.out, exist_ok=True)
        os.environ["TMP"] = os.environ["TEMP"] = os.path.abspath(a.out)
    if os.environ.get("OSSCAD"):
        r = os.environ["OSSCAD"]
        os.environ["PATH"] = os.pathsep.join([os.path.join(r, "bin"), os.path.join(r, "lib"), os.environ["PATH"]])
    bad = 0
    jobs = [(p, None) for p in LEGAL] + [({n: v}, n) for n, v in ILLEGAL]
    with cf.ThreadPoolExecutor(6) as ex:
        for (par, name), (rc, text) in zip(jobs, ex.map(lambda j: elaborate(j[0]), jobs)):
            msg = [x for x in text.splitlines() if name and name + " shall be" in x]
            ok = (rc == 0) if name is None else (rc != 0 and bool(msg))
            bad += not ok
            print("%-4s %-8s %s" % ("ok" if ok else "BAD", "legal" if name is None else "illegal", par or "defaults"))
            if not ok:
                print("\n".join(text.splitlines()[-5:]))
    print("RESULT: %s, %d elaborations, %d unexpected" % ("PASS" if not bad else "FAIL", len(jobs), bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
