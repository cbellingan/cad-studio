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
