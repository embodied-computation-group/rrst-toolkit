# Bench check and calibration

Do this for **every 2.0 unit** before its first study, and again after any mechanical
work, firmware update or settings change. Record the results with the date and your
initials. They become that device's calibration record.

!!! todo "TODO(toolkit): device record format"
    The toolkit will store one record per device, keyed by the firmware's Device ID:
    firmware version, `MaxPosition` and its tolerance, the measured stimulus anchors, the
    saved settings and the checks below. The format is being designed in the
    repository's `TASKS.md`.

!!! danger "Before anything moves"
    - Fit or remove the tube **only while the wedge is parked open and nothing is running**.
      A calibration (`c`) closes the wedge fully onto the max endstop, and scripts that
      repeat it open and close the wedge between runs: a tube fitted mid-script is clamped.
    - Whoever drives the device says **"don't touch the unit until …"** before every move,
      and says when it is safe again ("PARKED OPEN, ALL RUNS DONE").
    - **Grinding plus "Max endstop not found" = the motor is stalling.** Stop. Don't retry.
      Check the tube is seated, then the run current (section 2a). Repeated stalls can
      damage the mechanism.

## 1. Read-only status

From MATLAB, with the toolkit on the path:

```matlab
st = readStatus("COM5")   % bench/readStatus.m: sends only 's'; nothing moves
```

Or use the Control Panel's **Live Status**. Record:

- `Software Version` and `Device ID`
- current, speed, acceleration, microsteps and chopper mode
- the retract distance

## 2. Calibrate and repeat

Run `c` several times (the Control Panel or the toolkit's `rrst.Device`) and record each
reported `Max Position`. Values should agree within a few steps.

!!! todo "TODO(bench): repeatability tolerance"
    Set the acceptable spread of `MaxPosition` across repeated calibrations, from the
    first bench measurements.

## 2a. Run current with the tube in

The last phase of `c` re-approaches the max endstop slowly (1000 steps/s) against the
compressed tube, and needs enough motor current. On 2026-11-27 unit 292A41D76D5B6BAB
stalled there at 795 mA (grinding, "Max endstop not found") and passed 5 out of 5 at
994 mA (a 1000 mA request, Martin's Precise-Piston default; spread 46 steps). Unit
2E4441D76D5F2996 passes at 795 mA.

- First check the driver link: `x` (read-only) must not say "TMC2209 UART link is down".
- Then try 1000 mA for one calibration without saving (`i`, `1000`; no `v`). If that
  passes repeatedly, save it on that unit (`v`) and record it in the device record. The
  task does not set the current; it comes from the unit's saved settings.
- A tube-in calibration takes about 25-30 s in total. Don't abort it early.

## 3. Measure the stimulus anchors

The task's obstruction scale is anchored to two **physical** positions on each device:

- **0 %: first contact.** The wedge just touches the tube; a sheet of paper between wedge
  and tube is just held in place.
- **100 %: full scale.** It is barely possible to inhale through the circuit.

How to find them (as done for 292A41D76D5B6BAB on 2026-11-27, with
`bench/anchors_interactive.py`, which steps the wedge from the keyboard and logs every move):

- **Zero, the paper trick.** Hold a strip of paper between the wedge and the seated tube
  and close in 1 mm steps until the wedge is about 2 mm away, then in 0.1 to 0.25 mm
  steps. Zero is the first step at which the strip is just held. If you overshoot, open a
  few steps and approach again from the open side.
- **Full scale.** Breathe in through the mouthpiece and filter after each step. Close
  past the point in 1 mm steps, then open again in 0.1 mm steps: full scale is the step
  where inhaling becomes **barely possible with comfortable effort**, not impossible.
  ("Impossible" put full scale 0.1 mm further on 292A and is not the criterion.)

Step the wedge with `a` + position and find both positions. Record each as **steps back
from `MaxPosition`**. The firmware's computed "first-contact position"
(`MaxPosition` − 15 mm) is only an estimate. Keep full scale short of the max endstop, so
the endstop isn't struck on high-load trials.

!!! todo "TODO(bench): anchor procedure"
    Define who judges "barely possible to inhale" (and how many people), the step size
    for searching, and whether to add a constant-flow resistance curve (paper §8:
    0.95 L/s, pressure and flow at 17 obstruction steps).

## 4. Move timing

Time moves across the range (the toolkit logs `elapsed` for every move). At the default
16000 steps/s and 10000 steps/s², a 24000-step move takes about 3.1 s. The pause between
breaths in the task must be longer than the slowest move.

## 5. Masking check

With the participant's headphones and masking noise on, check that a naive listener
can't tell the two motor moves apart (different distances and directions) at the
participant's seat.

## 6. MATLAB connection check

Confirm that calibration succeeds when the port is opened with `rrst.openPort`, which
asserts DTR. The firmware disables the driver if the host doesn't assert DTR.
