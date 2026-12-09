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
