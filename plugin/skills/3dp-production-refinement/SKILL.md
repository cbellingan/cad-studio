---
name: 3dp-production-refinement
description: Perform Phase 2 Design-for-3D-Printing (DFM) production refinement on an approved OpenSCAD model. Audits overhangs, build-plate fit, orientation, wall thicknesses, tolerances, and part splitting (with alignment pins/dovetails/joints) for easy, support-free printing on the user's Prusa MK3.9S HF0.4 printer, then exports verified printable STLs/3MFs.
---

# Phase 2 — 3D Printing Production Refinement (DFM)

Use this skill after the user approves the Phase 1 design (or explicitly asks to optimize/prepare a model for 3D printing).

## 1. Read Target Printer Profile

Always inspect `printer_profile.json` in the workspace root first. Default target:
- **Printer**: Original Prusa MK3.9S (`HF0.4` nozzle)
- **Build Volume**: `250 × 210 × 220 mm` ($X \times Y \times Z$)
- **Extrusion Width**: `0.45 mm` (standard `0.20mm STRUCTURAL @MK4S HF0.4`)
- **Wall thickness multiples**:
  - Minimum (2 perimeters): `0.90 mm`
  - Standard (3 perimeters): `1.35 mm`
  - Strong (4 perimeters): `1.80 mm`
  - Structural (6 perimeters): `2.70 mm`
- **Clearances (per side)**:
  - Press-fit / friction: `0.12 mm`
  - Snug alignment pins / dovetails / lap joints: `0.20 mm` (expose as `fit_clearance` slider!)
  - Free sliding / threads / hinges: `0.25 – 0.30 mm`
- **Overhang limits**: Avoid $>45^\circ$ downward faces; eliminate $>60^\circ$ unsupported overhangs whenever possible.
- **Max clean bridge**: $\le 25\,\text{mm}$.

## 2. Run Baseline Printability Audit

Run the verifier on the current assembled model:

```bash
.venv/bin/python tools/cad_tool.py verify <design> --mode assembled
```

Record:
- Bounding box vs. `250 × 210 × 220 mm` bed
- `bed_contact_area_mm2` (watch for tiny footprints `< 50 mm²` that risk detaching)
- `overhangs.area_mm2` ($>45^\circ$) and `overhangs.severe_area_mm2` ($>60^\circ$)
- `is_watertight` and `body_count`

## 3. Apply Production Refinement Strategies

Think like an experienced additive manufacturing engineer. Aim for **zero supports** (or minimal, effortless supports) and **strong layer orientation**:

### A. Orientation First
- Place the largest flat face on `Z = 0` for rock-solid bed adhesion.
- Align primary tensile/bending loads **within the X-Y layer plane** rather than across Z layer lines whenever possible.

### B. Smart Part Splitting (When Single-Piece Printing Is Hard or Exceeds Bed)
When an object has unavoidable overhangs on both top & bottom (e.g., an airplane wing, sphere, curved fuselage, tall bracket with overhangs on two axes) OR exceeds `250 × 210 × 220 mm`:
1. **Choose a natural split plane** that gives EVERY piece a large flat bed-contact face:
   - *Airplane wing (small)*: Split along the chord plane into **top half** and **bottom half** (flat chord plane on bed -> zero supports, smooth airfoil skin!), OR split spanwise into **root / mid / tip** sections standing vertically on their airfoil root ribs!
   - *Enclosures / housings*: Split into bottom tray + snap/screw lid with recessed lip/rabbet joint.
   - *Long beams / rails*: Split lengthwise with **BOSL2 dovetail joints** (`BOSL2/joiners.scad`) or scarf/lap joints + bolt holes.
2. **Always include self-aligning joinery** so glue-up or assembly is foolproof:
   - **Alignment pin holes** (e.g., `1.85 mm` holes for snippets of raw `1.75 mm` filament as cheap precision dowel pins, OR `3.2 mm` / `4.2 mm` holes for M3/M4 hardware or printed alignment pegs!).
   - **Integral alignment pegs/sockets**, **rabbet lips**, or **dovetails** with a parametric `fit_clearance = 0.2; // [0.05:0.05:0.5]` slider.
   - **Small glue relief chamfers** (`0.4 mm`) along split seams to prevent elephant-foot lip interference during assembly!

### C. Local 3DP Geometry Tweaks
- **Horizontal holes**: Use 45° **teardrop** profiles (`teardrop2d(d=..., ang=45)`) in print modes so round bores print without top-arc sagging.
- **Counterbored holes facing down**: Add a single-layer (`0.2 mm`) **sacrificial bridge membrane** across the step so the upper bore bridges cleanly without supports (poke through with drill/screw after printing).
- **Bottom edges on the bed**: Add a `0.4 mm` 45° bottom chamfer (or rely on MK3.9S's `0.2 mm` elephant-foot compensation + chamfer on mating faces).
- **Sharp overhangs**: Convert horizontal ledges to 45° chamfers or stepped ribs.
- **Thin walls**: Snap wall thicknesses to multiples of `0.45 mm` (and $\ge 1.35\,\text{mm}$ for structural parts).

## 4. Structure `render_mode` for Clean Viewing & Slicing

Update `design.scad` so `render_mode` supports:
- `assembled` — Full assembled model (for verifying final fit and appearance; optionally show split seam or `exploded` view).
- `print_plate` — All printable parts laid flat on `Z = 0`, spaced by `8–12 mm`, fitting cleanly inside the `250 × 210 mm` Prusa MK3.9S bed.
- Individual part modes (`part_top`, `part_bottom`, `part_root`, etc.) whenever a design is split into multiple pieces, so each part can be inspected and exported individually.

Example Customizer header:
```openscad
/* [View & Export] */
render_mode = "print_plate"; // [assembled:Assembled, exploded:Exploded, print_plate:Print Plate, part_top:Part — Top Half, part_bottom:Part — Bottom Half]
```

## 5. Export, Verify Every Part & Visually Inspect

```bash
# Export & verify every printable part + combined print plate
.venv/bin/python tools/cad_tool.py export-parts <design>

# Render 4-view contact sheet of the print plate (and exploded view if multi-part)
.venv/bin/python tools/cad_tool.py sheet <design> --mode print_plate
```

Inspect `designs/<design>/renders/<design>_print_plate_sheet.png` with `view_file`!
Confirm:
- Every part sits flat at `Z = 0` (`seated=True`)
- Every part is `watertight=True`
- `fits_bed=True` for `250 × 210 × 220 mm`
- Severe overhangs (`>60°`) are eliminated or minimized (`< 1–2%` unless explicitly noted)
- Parts do not collide on `print_plate`

## 6. Document Print Settings in `spec.md` & Report

Update `designs/<design>/spec.md` with a **Production Print Plan** section:
- Recommended PrusaSlicer preset (e.g., `0.20mm STRUCTURAL @MK4S HF0.4`)
- Perimeters, infill %, material (PLA / PETG / ASA), brim/supports (ideally "None")
- Assembly instructions (e.g., filament alignment pins + CA glue or M3 bolts)
- List exported `.stl` files and tell the user they can click **PrusaSlicer** right in `[CAD Studio](sidecar://cad-studio/viewer/)` to slice immediately!
