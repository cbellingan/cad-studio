# WebCAD Wall Bracket

Single-part L-bracket — a faithful OpenSCAD (BOSL2) translation of the WebCAD
ArchScript sample `Bracket`, for the **Original Prusa MK3.9S HF0.4**
(250 × 210 × 220 mm bed).

## Goal

Reproduce the WebCAD sample exactly in OpenSCAD so the same part can be
printed: a vertical wall plate, a horizontal shelf at its top, and a box
gusset (rib) bracing the shelf to the wall plate, all unioned into one body.

## Translation (WebCAD Y-up → OpenSCAD Z-up)

WebCAD Y → Z (height), WebCAD Z → Y (depth), X unchanged.

| Part | WebCAD box (size @ center) | OpenSCAD box (extent) |
| :--- | :--- | :--- |
| Wall plate | 12 × 120 × 80 @ [6, 60, 0] | X 0–12, Y −40–40, Z 0–120 |
| Shelf | 140 × 12 × 80 @ [82, 114, 0] | X 12–152, Y −40–40, Z 108–120 |
| Rib (gusset) | 12 × 40 × 24 @ [18, 88, 0] | X 12–24, Y −12–12, Z 68–108 |

The rib is reproduced as the original box — **not** redesigned into a
triangle. The only deviation from the literal boxes is a 0.5 mm overlap
where the shelf and rib meet the wall plate (and the rib meets the shelf),
so the union is one manifold body with no coplanar zero-thickness faces.
Outer faces, and therefore all nominal dimensions, are unchanged.

Datums (WebCAD connectors): `wallFace` at X = 0, `tipFace` at X = 152,
Z = 114 (shelf centerline). Both are exposed as Customizer parameters
(`wall_face_x`, `tip_face_x`, `tip_face_z`) and guarded by `assert`s.

## Verified dimensions

| Mode | Bounding box (X × Y × Z) | Watertight | Bed fit |
| :--- | :--- | :---: | :---: |
| `assembled` | 152.00 × 80.00 × 120.00 mm | Yes, 1 body | — |
| `print_plate` | 120.00 × 80.00 × 152.00 mm | Yes, 1 body | PASS (250 × 210) |

## Print plate orientation

`print_plate` lays the bracket flat on its back: the wall plate's back
face (X = 0) on the bed (rotate −90° about Y). The wall plate becomes a
horizontal 120 × 80 mm base and the shelf stands up as a vertical fin,
braced by the rib at its foot. Footprint 120 × 80 mm, height 152 mm —
the largest bed-contact face (9,600 mm²) and **zero overhangs**: the
shelf and rib both sit directly on the wall-plate base, so every
downward face is supported. No supports, no brim needed.

(Orientation tried first and rejected: laid on its side profile,
152 × 120 footprint, 80 tall — left a 480 mm² severe-overhang patch
under the rib, 28 mm off the bed. The back-laid orientation eliminates it.)

## WebCAD FEA reference (not re-run — OpenSCAD has no FEA)

WebCAD study `bracketStress`: part fixed at `wallFace`, 200 N tip load at
`tipFace` (force [0, −200, 0]), material Al 6061, 6 mm mesh. Verdict **PASS**:

- Max von Mises stress: **7.49 MPa**
- Max displacement: **0.124 mm**
- Yield (Al 6061): **276 MPa** → safety factor **~37**

The part is massively over-designed for that load. These numbers are the
reference the OpenSCAD version is checked against by eye: same proportions,
same rib placement, same load path. They are not a re-run and not a code
check — a load-bearing print should be re-checked in WebCAD before use.

## Print notes (MK3.9S HF0.4)

- Preset: `0.20mm STRUCTURAL @MK4S HF0.4`, 3–4 perimeters, 20% infill.
- Material: PLA for a display/desk part; PETG (or printed in a stronger
  orientation) if the bracket will carry real load — note the FEA above
  was for aluminum, not printed plastic.
- Supports / brim: none in `print_plate` mode.
