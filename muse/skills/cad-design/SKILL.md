# Parametric CAD Design (OpenSCAD + BOSL2)

This skill covers Phase 1: Concept, Geometry and Exact Dimensions. Once the user approves the form and dimensions, transition to the `3dp-production-refinement` skill for printability engineering.

## Environment

- Work in the cad-studio repo. See `muse/README.md` for toolchain setup (OpenSCAD Nightly with the Manifold backend, BOSL2, and the Python verifier).
- Run the CLI from the repo root with the repo venv: `.venv/bin/python tools/cad_tool.py <command>`, with `OPENSCAD_BIN` pointing at the OpenSCAD binary.
- Render contact sheets under a display. On a headless Linux machine prefix the `sheet` command with `xvfb-run -a`; on macOS it renders directly.
- The Antigravity sidecar viewer (`sidecar://cad-studio/viewer/`) does not exist in Muse. Present the 4-view contact sheet image and the exported STL file instead.

## Gather intent and specifications

- Accept natural language, reference photos, or hand sketches (inspect any attached images carefully for proportions, symmetry, mounting features, and annotated dimensions).
- Lock down key critical dimensions (overall X by Y by Z, mating bores and shafts, mounting hole pitch, wall thickness). If critical mating dimensions are missing, ask concisely or state reasonable defaults clearly and expose them as top-level Customizer parameters so the user can adjust them immediately.

## Project folder structure

- Create each design in `designs/<kebab-case-name>/`.
- `spec.md` holds the goal, reference notes, target dimensions, and print notes.
- `design.scad` holds clean parametric OpenSCAD source using BOSL2 (`include <BOSL2/std.scad>`).
- `presets.json` holds named parameter presets (optional, helpful for variants).
- `renders/` holds 4-view inspection contact sheets.
- `exports/` holds verified `.stl` and `.3mf` files.
- Fork an existing design without modifying the original with `.venv/bin/python tools/cad_tool.py fork <source-name> <new-name>`.

## OpenSCAD and BOSL2 authoring rules

- Always include BOSL2: `include <BOSL2/std.scad>` (resolved automatically from `libraries/BOSL2`). Use BOSL2 for threads (`BOSL2/threading.scad`), gears (`BOSL2/gears.scad`), joinery (`BOSL2/joiners.scad`), walls and chamfers (`offset_sweep`, `rect`, `cuboid`, `cyl`, `teardrop2d`, `prismoid`).
- Put the Customizer Parameter Block at the top (before the first `module` or `function`).
  - Group parameters with `/* [Section Name] */` comments.
  - Always include `render_mode`:
    ```openscad
    /* [View & Export] */
    render_mode = "assembled"; // [assembled:Assembled, print_plate:Print Plate]
    ```
  - Annotate numeric parameters with `[min:step:max]` ranges and clear 1-line comments above them.
  - Place internal constants (`$fn = 48;` or derived values) after `/* [Hidden] */`.
- Avoid common BOSL2 pitfalls.
  - Never pass both non-zero `rounding` and `chamfer` to `cuboid()`. To combine rounded 2D corners with top and bottom chamfers, use `offset_sweep(rect([w, l], rounding=...), height=t, top=os_chamfer(...), bottom=os_chamfer(...))`.
  - BOSL2 3D `teardrop()` is oriented horizontally (along Y) by default. When cutting holes inside rotated local frames, prefer `linear_extrude(height=...) teardrop2d(d=..., ang=45)`.
  - Ensure boolean overlaps (0.2 to 0.5 mm overlap on unions, 1 to 2 mm overshoot on subtractions) to avoid coplanar zero-thickness faces.
  - Seat models cleanly on `Z = 0` (`min_z = 0`).

## Lessons borrowed from WebCAD (ArchScript)

WebCAD is connected in Muse (`/opt/hatch/connectors/webcad/CONNECTOR.md`)
and its 127 shipped ArchScript examples are a second design language to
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

## Using WebCAD (operational notes)

- Builds are **serial, one per account**. Never fire parallel builds;
  a second build returns `busy_user` while one runs.
- **Slow builds wedge the slot.** A build that exceeds the ~40 s
  transport timeout (the M12 thread sample, with `screwSurface` +
  helical joint + 33-sample fit sweep) returns a timeout on our side
  while the server-side build keeps running and holds the slot for
  minutes. Validate first (`validate_archscript` is instant and free),
  run builds with `scrub: false` when the joint motion is not what is
  being tested, and wait for the slot to free before retrying. Do not
  re-fire a timed-out build immediately.
- **Credits (Free plan, renew Jan 1):** builds, validation and pictures
  cost 0. A STEP export costs 1 AI credit; a single-part stress study
  costs 5 simulation credits. Free plan holds 10 AI + 10 sim credits.
  Spend STEP exports and FEA runs deliberately.
- **Shipped examples can be stale.** The gear-pair example fails its
  own build. Always `validate` then `execute` an example before trusting
  it, and treat a FAIL with a specific diagnosis as the useful result.

## Mandatory verification and visual self-inspection loop

- After every edit to `design.scad`, run both commands:
  ```bash
  .venv/bin/python tools/cad_tool.py verify <design> --mode assembled \
    --expect-x <X> --expect-y <Y> --expect-z <Z> --tol 0.25
  xvfb-run -a .venv/bin/python tools/cad_tool.py sheet <design> --mode assembled
  ```
  (Drop the `xvfb-run -a` prefix on macOS.)
- Read `designs/<design>/renders/<design>_assembled_sheet.png` and inspect it visually before responding.
- Check visually for floating or detached bodies (`body_count > 1` when expecting a single part), misaligned holes, reversed orientations, missing fillets or chamfers, seam notches where sub-shapes join, and proportions matching the user sketch, photo, or description.
- Fix any issues and re-verify before responding to the user.

## Present and hand off

- Summarize verified dimensions (X by Y by Z mm), key adjustable parameters, and any tradeoffs.
- Attach the 4-view contact sheet image and the exported STL so the user can inspect the model.
- Ask if they want to iterate further on the design or move to Phase 2: Production Refinement for 3D Printing (`3dp-production-refinement`).
