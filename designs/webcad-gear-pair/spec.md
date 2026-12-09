# webcad-gear-pair — 20T/40T Spur Gear Pair on a Frame

OpenSCAD (BOSL2) port of WebCAD's shipped `engineering_gear_pair` ArchScript
sample, with the mesh fixed. WebCAD is Y-up; this port is Z-up (plate lies
flat on the bed, gear axes vertical along Z).

## Goal

A demonstrable meshed spur pair: a 20-tooth pinion driving a 40-tooth wheel
(2:1, driven reverses, ratio −0.5) on a mounting frame, with shafts and keys.
Two render modes: `assembled` (meshed, seated on Z=0) and `print_plate`
(all five parts laid flat on the bed, spaced apart).

## Key dimensions (mm)

| Feature | Value |
|---|---|
| Module / pressure angle | 2 / 20° |
| Pinion / wheel teeth | 20T / 40T |
| Pitch radii | 20 / 40 (sum 60) |
| Tip (outer) radii | 22 / 42 |
| Root radii (BOSL2, clearance 0.5, backlash 0.3) | 17.51 / 37.50 |
| Gear thickness | 10, centered at Z=20 (spans 15–25) |
| Gear bore / keyway | Ø8.2, slot 4 wide to r=6.2 |
| Shaft | r=3.9, length 26 (assembled Z 2–28); key 3.6 × 9 × 2.5 at r=4.65 |
| Frame plate | 130 × 80 × 6, centered X=30 (spans −35…95) |
| Bosses / frame bores | r=8, h=8 above plate (top Z=14); bore r=4.3 |
| Center distance (corrected) | **60.5** |

## The WebCAD failure

WebCAD's verdict on its own sample: **FAIL**. At center distance 60.3 mm
(pitch sum 60 + 0.3) the gears penetrated **5 mm at the mesh** — "pinion_gear
reaches 5 mm inside wheel_gear" — even though the center-distance and ratio
`require` checks passed. On paper, standard involute geometry at CD 60.3
gives only 0.8 mm of tip/root clearance (60.3 − 37.5 − 22), and WebCAD's gear
primitive is not a true involute: its tooth form is too fat / tips too long,
so the pinion tip bottomed out in the wheel root and the teeth collided.
Center distance alone was never the whole story — tip/root clearance and
tooth phasing are what decide a mesh.

## The fix (applied here)

1. **True involute teeth** — BOSL2 `spur_gear()` (`mod=2`, `profile_shift=0`,
   `pressure_angle=20°`, `clearance=0.5`), not WebCAD's gear primitive.
2. **Corrected center distance 60.5 mm** — pitch sum 60 + 0.5 printed-fit
   clearance. (`gear_dist()` with 0.3 backlash would give 60.82; 60.5 sits
   between the theoretical 60 and that, keeping 3.5 mm tooth engagement.)
3. **Tip/root clearance ≈ 1.0 mm each way** (computed from BOSL2 radii):
   - Pinion tip vs wheel root: 60.5 − 37.50 − 22 = **1.00 mm**
   - Wheel tip vs pinion root: 60.5 − 17.51 − 42 = **0.99 mm**
   - Engagement depth: 3.5 mm of the 4.5 mm tooth height.
4. **Backlash 0.3 mm per gear** — circumferential tooth thinning, extra
   slack for printed gears.
5. **Tooth phasing** — BOSL2 centers a tooth on +Y, so the pinion presents
   a tooth dead-center toward the wheel (+X). The wheel is rotated
   **4.5° = half its 9° tooth pitch** (`wheel_phase_deg`), so a tooth *gap*
   faces the pinion tooth. Without this, tooth meets tooth.
6. **Design-intent asserts in the source** (WebCAD `require` equivalents):
   pitch radii sum to 60, both tip clearances ≥ 0.5 mm, ratio exactly 2:1.
   A build with a bad mesh fails instead of rendering.

Fits: shaft r=3.9 in frame bore r=4.3 (0.4 radial); gear bore Ø8.2 on Ø7.8
shaft (0.2 radial); key 3.6 wide in a 4-wide keyway (0.2/side, 0.3 radial
at the key top). The key and keyway both point +Y. Gears sit 1 mm above
the boss tops (Z=15 vs boss top Z=14), carried by the shafts, as in the
WebCAD original.

## Mesh verification (how it was checked)

- **Visual, close-up top view** (`renders/webcad-gear-pair_mesh_closeup_top.png`):
  pinion teeth sit inside wheel tooth gaps with visible dark clearance
  between flanks; no overlap. Also checked in the assembled 4-view sheet.
- **Numerical, zero-overlap test** on the exported assembled STL: the two
  gear solids were isolated (5 components total, as designed) and their
  cross-sections at Z=16, 20 and 24 were sampled on a 0.05 mm grid over the
  mesh zone (48,013 points; ~14,600 inside the pinion, ~16,400 inside the
  wheel). **Points inside both gears: 0 at all three heights.**
- `verify` passes for both modes (see below).

## Verified results

| Mode | Bounding box (X × Y × Z) | Watertight | Bodies | Bed fit |
|---|---|---|---|---|
| assembled | 137.41 × 83.83 × 28.00 mm | true | 5 | PASS |
| print_plate | 178.99 × 173.91 × 26.00 mm | true | 5 | PASS (250 × 210) |

Print plate: frame + pinion gear at (122, 0) + wheel gear at (10, 92) +
two shafts standing at (90, 92) and (115, 92); all parts on Z=0 with
≥ 5 mm gaps; overhangs OK, no warnings. Assembled-mode overhang warning
is expected (gears are horizontal in the assembly) — print from
`print_plate`. Mass ≈ 70.7 g PLA at 20% infill (126.7 cm³).

## Files

- `design.scad` — parametric source, Customizer block at top
- `renders/webcad-gear-pair_assembled_sheet.png` — 4-view sheet
- `renders/webcad-gear-pair_print_plate_sheet.png` — 4-view sheet
- `renders/webcad-gear-pair_mesh_closeup_top.png` — mesh close-up
- `exports/webcad-gear-pair_print_plate.stl` — printable (via `export-parts`)
- `exports/webcad-gear-pair_assembled.stl` — assembled reference (via `verify`)

No `presets.json` — the WebCAD sample has no meaningful variants; the mesh
parameters (module, CD, backlash, phasing) are Customizer knobs instead.
