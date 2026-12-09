---
name: cad-design
description: Design, iterate, and fork parametric 3D CAD models in OpenSCAD (+ BOSL2) from natural language descriptions, reference images, or hand sketches with verified dimensions and multi-view visual self-inspection. Use whenever the user asks to design, model, modify, or fork a 3D object or part.
---

# Phase 1 — Parametric CAD Design (OpenSCAD + BOSL2)

This skill covers **Phase 1: Concept, Geometry & Exact Dimensions**. Once the user approves the form and dimensions, transition to the **`3dp-production-refinement`** skill for printability engineering.

## 1. Gather Intent & Specifications

- Accept **natural language**, **reference photos**, or **hand sketches** (inspect any attached images carefully for proportions, symmetry, mounting features, and annotated dimensions).
- Lock down key **critical dimensions** (overall $X \times Y \times Z$, mating bores/shafts, mounting hole pitch, wall thickness). If critical mating dimensions are missing, ask concisely or state reasonable defaults clearly and expose them as top-level Customizer parameters so the user can adjust them immediately in the sidecar panel.

## 2. Project Folder Structure

Create each design in `designs/<kebab-case-name>/`:

- `spec.md` — Goal, reference notes, target dimensions, and print notes.
- `design.scad` — Clean parametric OpenSCAD source using BOSL2 (`include <BOSL2/std.scad>`).
- `presets.json` — Named parameter presets (optional, helpful for variants).
- `renders/` — 4-view inspection contact sheets.
- `exports/` — Verified `.stl` / `.3mf` files.

To fork an existing design without modifying the original:

```bash
.venv/bin/python tools/cad_tool.py fork <source-name> <new-name>
```

## 3. OpenSCAD + BOSL2 Authoring Rules

Follow these conventions so the **CAD Studio** sidecar panel automatically builds clean sliders and mode controls:

1. **Always include BOSL2**: `include <BOSL2/std.scad>` (resolved automatically from `libraries/BOSL2`). Use BOSL2 for threads (`BOSL2/threading.scad`), gears (`BOSL2/gears.scad`), joinery (`BOSL2/joiners.scad`), walls/chamfers (`offset_sweep`, `rect`, `cuboid`, `cyl`, `teardrop2d`, `prismoid`).
2. **Customizer Parameter Block at the top** (before the first `module` or `function`):
   - Group parameters with `/* [Section Name] */` comments.
   - Always include `render_mode`:
     ```openscad
     /* [View & Export] */
     render_mode = "assembled"; // [assembled:Assembled, print_plate:Print Plate]
     ```
   - Annotate numeric parameters with `[min:step:max]` ranges and clear 1-line comments above them:
     ```openscad
     /* [Dimensions] */
     // Overall length (mm)
     length = 80; // [20:1:200]
     ```
   - Place internal constants (`$fn = 48;` or derived values) after `/* [Hidden] */`.
3. **Avoid common BOSL2 pitfalls**:
   - Never pass both non-zero `rounding` and `chamfer` to `cuboid()`. To combine rounded 2D corners with top/bottom chamfers, use `offset_sweep(rect([w, l], rounding=...), height=t, top=os_chamfer(...), bottom=os_chamfer(...))`.
   - BOSL2 3D `teardrop()` is oriented horizontally (along Y) by default; when cutting holes inside rotated local frames, prefer `linear_extrude(height=...) teardrop2d(d=..., ang=45)`.
   - Ensure boolean overlaps (`0.2`–`0.5 mm` overlap on unions, `1`–`2 mm` overshoot on subtractions) to avoid coplanar zero-thickness faces.
   - Seat models cleanly on `Z = 0` (`min_z = 0`).

## Lessons borrowed from WebCAD (ArchScript)

WebCAD's 127 shipped ArchScript examples are a second design language to
learn from. Samples we built Dec 9, 2026 live in `webcad-samples/` with
their verdicts. Steal these patterns; they are all things OpenSCAD/BOSL2
can express, but WebCAD's validator forces them as discipline.

- **Parametric family = one component with defaults, named instances.**
  WebCAD writes `component Bracket(width = 40, thickness = 6, bore = 4)`
  and then `instance small = Bracket`, `instance medium =
  Bracket(width = 60, bore = 5)`. Our equivalent is one module with
  defaults plus `presets.json` — but make the pattern explicit: the module
  IS the family, presets are named instances, and every preset must be
  verified (the bracket family passed all three sizes in one build).
- **Name every functional feature and expose it as a datum.** WebCAD
  names holes (`hole mounting = through blank ... counterbore ...`) and
  publishes connectors (`connector mountingAxis = axis of mounting`,
  `connector top = face of blank.top`). In OpenSCAD, name the feature
  (a module or a named variable for its position) and put its key
  coordinates in the Customizer block so an assembly can reference them.
  A hole nobody can find by name is a hole that will be re-drilled.
- **Encode design intent as checks that fail the build, not just dims.**
  WebCAD's `require mountingCenters = distance ... equals cd tolerance
  0.01` and `require transmissionRatio = ratio ... equals -0.5` are
  checks on relationships (center distance, ratio), not bounding boxes.
  Our `verify` dimension checks should include the same: center distances
  between mating features, bore/shaft fits, gear ratios. A model that is
  the right size but the wrong ratio is still wrong.
- **Gear mesh: verify tip/root clearance and phasing, never just center
  distance.** The shipped `engineering_gear_pair` example FAILS WebCAD's
  own build: the gears penetrate 5 mm at the mesh even though the center
  distance (60.3 mm) and the ratio check pass. Center distance =
  (z1+z2)/2 * module + clearance is necessary but not sufficient — the
  pinion tip must clear the wheel root (addendum + dedendum) and the teeth
  must be phased tooth-into-gap. WebCAD's verdict: "fix the geometry
  (offset, notch or slim the parts), never the joint range" — never cheat
  by limiting motion. In BOSL2 (`BOSL2/gears.scad`), always render a
  meshed pair and check for tooth overlap in the contact sheet, and prefer
  a little extra backlash for printed gears.
- **Printable threads: cut the internal thread, and sweep the fit.**
  WebCAD builds an external thread with `screwSurface profile isoMetric
  ... fitClass normal runout ... leadIn ...` and cuts the internal thread
  with a cutter body (`threadCut nut cutter`) — the same pattern BOSL2
  threading needs: an external thread plus a slightly oversized internal
  cutter, with explicit clearance. WebCAD also runs a `diagnostic
  fitSweep = contact { sweep ... minClearance 0.08 }` that checks
  clearance through the full engagement. Our equivalent: after modelling
  a threaded pair, verify the nut's clearance at several rotations (or at
  least at the tightest point) — a thread that fits at 0° and binds at
  90° is a failed print.
- **FEA is a capability OpenSCAD does not have — use WebCAD for it.**
  A load-bearing bracket gets a study: `study = fea { part, fix (the
  mounting face), load (the tip, force vector), material, mesh }`. The
  wall-bracket sample (Al 6061, 200 N tip load, 6 mm mesh) converged at
  7.49 MPa max von Mises and 0.124 mm displacement against a 276 MPa
  yield — a first check, not a code check. When a design carries real
  load, run the same check in WebCAD before printing, and record the
  safety factor in `spec.md`.
- **Smell check: flag named things nothing references.** WebCAD's build
  reports "SMELL — connectors declared but never mated" and an assembly
  DOF report. Adopt the habit: after `verify`, check that every
  Customizer parameter and every named feature is actually used by the
  model. An unused parameter is a stale knob; an unmated connector is a
  mating face nobody designed for.

## 4. Mandatory Verification & Visual Self-Inspection Loop

After **every** edit to `design.scad`, run both commands:

```bash
# 1. Compile & verify exact dimensions, watertightness, bed fit, and overhangs
.venv/bin/python tools/cad_tool.py verify <design> --mode assembled \
  --expect-x <X> --expect-y <Y> --expect-z <Z> --tol 0.25

# 2. Render 4-view contact sheet (ISO / FRONT / RIGHT / TOP)
.venv/bin/python tools/cad_tool.py sheet <design> --mode assembled
```

Then **call `view_file`** on `designs/<design>/renders/<design>_assembled_sheet.png`!
Check visually for:
- Floating or detached bodies (`body_count > 1` when expecting a single part)
- Misaligned holes, reversed orientations, or missing fillets/chamfers
- Seam notches where sub-shapes join
- Proportions matching the user's sketch/photo/description

Fix any issues and re-verify before responding to the user.

## 5. Present & Hand Off

- Summarize verified dimensions ($X \times Y \times Z$ mm), key adjustable parameters, and any tradeoffs.
- Surface `[CAD Studio](sidecar://cad-studio/viewer/)` so the user can orbit the 3D model and tweak sliders live.
- Ask if they want to iterate further on the design or move to **Phase 2: Production Refinement for 3D Printing** (`3dp-production-refinement`).
