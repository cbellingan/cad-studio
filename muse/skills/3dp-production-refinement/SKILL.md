# 3D Printing Production Refinement (DFM)

Use this skill after the user approves the Phase 1 design (or explicitly asks to optimize or prepare a model for 3D printing).

## Environment

- Work in the cad-studio repo. See `muse/README.md` for toolchain setup (OpenSCAD Nightly with the Manifold backend, BOSL2, and the Python verifier).
- Run the CLI from the repo root with the repo venv: `.venv/bin/python tools/cad_tool.py <command>`, with `OPENSCAD_BIN` pointing at the OpenSCAD binary.
- Render contact sheets under a display. On a headless Linux machine prefix the `sheet` command with `xvfb-run -a`; on macOS it renders directly.
- The Antigravity sidecar viewer (`sidecar://cad-studio/viewer/`) does not exist in Muse. Present the 4-view contact sheet image and the exported STL files instead.

## Read target printer profile

- Always inspect `printer_profile.json` in the workspace root first. Default target:
  - Printer: Original Prusa MK3.9S (`HF0.4` nozzle)
  - Build Volume: `250 x 210 x 220 mm` (X by Y by Z)
  - Extrusion Width: `0.45 mm` (standard `0.20mm STRUCTURAL @MK4S HF0.4`)
  - Wall thickness multiples: minimum (2 perimeters) `0.90 mm`, standard (3 perimeters) `1.35 mm`, strong (4 perimeters) `1.80 mm`, structural (6 perimeters) `2.70 mm`
  - Clearances (per side): press-fit and friction `0.12 mm`, snug alignment pins, dovetails, and lap joints `0.20 mm` (expose as `fit_clearance` slider), free sliding, threads, and hinges `0.25 to 0.30 mm`
  - Overhang limits: avoid over 45 degree downward faces, eliminate over 60 degree unsupported overhangs whenever possible
  - Max clean bridge: 25 mm or less

## Run baseline printability audit

- Run the verifier on the current assembled model: `.venv/bin/python tools/cad_tool.py verify <design> --mode assembled`.
- Record bounding box vs the `250 x 210 x 220 mm` bed, `bed_contact_area_mm2` (watch for tiny footprints under 50 mm2 that risk detaching), `overhangs.area_mm2` (over 45 degrees) and `overhangs.severe_area_mm2` (over 60 degrees), `is_watertight`, and `body_count`.

## Apply production refinement strategies

- Think like an experienced additive manufacturing engineer. Aim for zero supports (or minimal, effortless supports) and strong layer orientation.

### Orientation first

- Place the largest flat face on `Z = 0` for rock-solid bed adhesion.
- Align primary tensile and bending loads within the X-Y layer plane rather than across Z layer lines whenever possible.

### Smart part splitting

- When an object has unavoidable overhangs on both top and bottom (for example an airplane wing, sphere, curved fuselage, or tall bracket with overhangs on two axes) or exceeds `250 x 210 x 220 mm`, split it.
- Choose a natural split plane that gives every piece a large flat bed-contact face.
  - Small airplane wing: split along the chord plane into top half and bottom half (flat chord plane on bed gives zero supports and a smooth airfoil skin), or split spanwise into root, mid, and tip sections standing vertically on their airfoil root ribs.
  - Enclosures and housings: split into bottom tray plus snap or screw lid with recessed lip or rabbet joint.
  - Long beams and rails: split lengthwise with BOSL2 dovetail joints (`BOSL2/joiners.scad`) or scarf and lap joints plus bolt holes.
- Always include self-aligning joinery so glue-up or assembly is foolproof.
  - Alignment pin holes (for example `1.85 mm` holes for snippets of raw `1.75 mm` filament as cheap precision dowel pins, or `3.2 mm` and `4.2 mm` holes for M3 and M4 hardware or printed alignment pegs).
  - Integral alignment pegs and sockets, rabbet lips, or dovetails with a parametric `fit_clearance = 0.2; // [0.05:0.05:0.5]` slider.
  - Small glue relief chamfers (`0.4 mm`) along split seams to prevent elephant-foot lip interference during assembly.

### Local 3D printing geometry tweaks

- Horizontal holes: use 45 degree teardrop profiles (`teardrop2d(d=..., ang=45)`) in print modes so round bores print without top-arc sagging.
- Counterbored holes facing down: add a single-layer (`0.2 mm`) sacrificial bridge membrane across the step so the upper bore bridges cleanly without supports (poke through with drill or screw after printing).
- Bottom edges on the bed: add a `0.4 mm` 45 degree bottom chamfer (or rely on MK3.9S `0.2 mm` elephant-foot compensation plus chamfer on mating faces).
- Sharp overhangs: convert horizontal ledges to 45 degree chamfers or stepped ribs.
- Thin walls: snap wall thicknesses to multiples of `0.45 mm` (and 1.35 mm or more for structural parts).

## Structure render_mode for clean viewing and slicing

- Update `design.scad` so `render_mode` supports `assembled` (full assembled model, optionally with a split seam or `exploded` view), `print_plate` (all printable parts laid flat on `Z = 0`, spaced by 8 to 12 mm, fitting cleanly inside the `250 x 210 mm` Prusa MK3.9S bed), and individual part modes (`part_top`, `part_bottom`, `part_root`, and so on) whenever a design is split into multiple pieces, so each part can be inspected and exported individually.
- Example Customizer header:
  ```openscad
  /* [View & Export] */
  render_mode = "print_plate"; // [assembled:Assembled, exploded:Exploded, print_plate:Print Plate, part_top:Part — Top Half, part_bottom:Part — Bottom Half]
  ```

## Export, verify every part, and visually inspect

- Export and verify every printable part plus the combined print plate: `.venv/bin/python tools/cad_tool.py export-parts <design>`.
- Render a 4-view contact sheet of the print plate (and exploded view if multi-part): `xvfb-run -a .venv/bin/python tools/cad_tool.py sheet <design> --mode print_plate` (drop the `xvfb-run -a` prefix on macOS).
- Read `designs/<design>/renders/<design>_print_plate_sheet.png` and inspect it visually.
- Confirm every part sits flat at `Z = 0` (`seated=True`), every part is `watertight=True`, `fits_bed=True` for `250 x 210 x 220 mm`, severe overhangs (over 60 degrees) are eliminated or minimized (under 1 to 2 percent unless explicitly noted), and parts do not collide on `print_plate`.

## Document print settings in spec.md and report

- Update `designs/<design>/spec.md` with a Production Print Plan section: recommended PrusaSlicer preset (for example `0.20mm STRUCTURAL @MK4S HF0.4`), perimeters, infill percent, material (PLA, PETG, ASA), brim and supports (ideally "None"), assembly instructions (for example filament alignment pins plus CA glue or M3 bolts).
- List exported `.stl` files and attach them so the user can slice immediately.
