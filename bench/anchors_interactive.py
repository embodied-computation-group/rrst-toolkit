"""Interactive anchor measurement (tube in). MOVES THE WEDGE. Needs pyserial.

  python bench/anchors_interactive.py <DEVICE_ID> <RUN_CURRENT_MA as shown by s, e.g. 994>

Run in its own terminal window (it reads the keyboard). Calibrates once, then you step the wedge.
Keys (then Enter):
  (empty)  close by the current step        o  open by the current step
  1 / 5 / 2 / 0   step = 1 mm / 0.5 mm / 0.25 mm / 0.1 mm
  z  mark ZERO here (wedge first touches the tube; a paper strip just held)
  f  mark FULL here (barely possible to inhale, comfortable effort)
  q  quit: park open at 1600 and print the result
Never moves closer than 100 steps to the max endstop. Every action is logged to rrst_bench_292A.log.
"""
import re
import sys
import time
from pathlib import Path

import serial
import serial.tools.list_ports as lp

MM = 1600
if len(sys.argv) != 3:
    sys.exit(__doc__)
DEVICE, CURRENT = sys.argv[1], sys.argv[2]
LOG = Path(__file__).parent / "sessions" / f"anchors__device_{DEVICE}__{time.strftime('%Y-%m-%d')}.log"
STEPS = {"1": MM, "5": MM // 2, "2": MM // 4, "0": MM // 10}
ports = [p for p in lp.comports() if p.vid == 0x16C0 and p.pid == 0x0483]
if len(ports) != 1:
    sys.exit(f"expected exactly one Teensy, found {len(ports)}")
s = serial.Serial()
s.port, s.baudrate, s.timeout = ports[0].device, 115200, 0.1
s.dtr = True
s.open()


def log(msg, show=True):
    line = f"{time.strftime('%Y-%m-%d %H:%M:%S')} {msg}"
    if show:
        print(msg, flush=True)
    with LOG.open("a", encoding="utf8") as f:
        f.write("anchors: " + line + "\n")


def until(marks, timeout):
    buf, start = "", time.time()
    while time.time() - start < timeout:
        buf += s.read(4096).decode(errors="replace")
        for m in marks:
            if m in buf:
                return m, buf
    return None, buf


def cmd(text, marks=("Valve>",), timeout=5):
    s.write(text.encode() + b"\n")
    return until(marks, timeout)


def move(target):
    cmd("a", ("Enter absolute",), 3)
    m, out = cmd(str(target), ("Move complete", "rror"), 20)
    until(("Valve>",), 2)
    return m == "Move complete", out


try:
    time.sleep(0.5)
    s.reset_input_buffer()
    _, st = cmd("s")
    if DEVICE not in st or f"Run Current:      {CURRENT} mA" not in st:
        sys.exit(f"wrong unit or run current is not {CURRENT} mA - nothing moved")
    input("Tube seated, hands clear. Press Enter to calibrate (the wedge closes fully and opens) ...")
    log("calibrating ...")
    m, out = cmd("c", ("Max Endstop found", "ERROR"), 60)
    if m != "Max Endstop found":
        sys.exit(f"calibration failed: {out.strip()[-200:]}")
    maxpos = int(re.search(r"Max Position: (\d+)", out).group(1))
    until(("Valve>",), 5)
    cmd("e")
    limit = maxpos - 100
    log(f"calibrated: MaxPosition {maxpos}")
    pos = maxpos - 18 * MM
    ok, out = move(pos)
    if not ok:
        sys.exit(f"move failed: {out.strip()[-200:]}")
    step, zero, full = MM, None, None
    print(__doc__.split("Keys (then Enter):")[1].split("Never")[0])
    while True:
        key = input(f"[{pos} steps, {(maxpos - pos) / MM:.2f} mm from max, step {step / MM:g} mm] > ").strip().lower()
        if key in STEPS:
            step = STEPS[key]
            continue
        if key in ("", "o"):
            target = pos + step if key == "" else pos - step
            target = max(1600, min(target, limit))
            if target == pos:
                print("at the limit")
                continue
            ok, out = move(target)
            if not ok:
                log(f"move to {target} FAILED: {out.strip()[-200:]}")
                break
            pos = target
            log(f"at {pos} ({(maxpos - pos) / MM:.2f} mm from max)", show=False)
        elif key == "z":
            zero = pos
            log(f"ZERO (contact) at {pos} -> zeroOffset {maxpos - pos}")
        elif key == "f":
            full = pos
            log(f"FULL (barely possible) at {pos} -> fullOffset {maxpos - pos}")
        elif key == "q":
            break
    move(1600)
    log("parked open at 1600")
    log(f"RESULT maxPosition {maxpos}, zeroStep {zero}, fullStep {full}, "
        f"zeroOffset {maxpos - zero if zero else None}, fullOffset {maxpos - full if full else None}")
finally:
    s.dtr = False
    s.close()
    print("port closed (driver off). Done.")
