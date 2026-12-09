# WebCAD Bracket Family

A parametric family of flat rectangular mounting plates, translated from a
WebCAD ArchScript sample (verdict: **PASS**). One component with defaults,
three named instances — the WebCAD parametric-family pattern, expressed in
OpenSCAD/BOSL2 as one module plus `presets.json`.

## Goal

Reproduce the WebCAD `Bracket` component faithfully in OpenSCAD: a flat
plate with two through-holes — a counterbored mounting hole and a plain
locating hole — in three sizes, all lying flat (thickness along Z) so the
natural print orientation is also the assembled orientation.

## WebCAD original → OpenSCAD translation

| WebCAD ArchScript | OpenSCAD equivalent |
|---|---|
| `component Bracket(width = 40, thickness = 6, bore = 4)` | `module bracket(width=40, thickness=6, bore=4)` |
| `sketch Outline on XY { rect center [0,0] size [width, 24] fillet 4 }` | `linear_extrude(height=thickness) rect([width, 24], rounding=4)` |
| `body blank = extrude Outline by thickness` | the plate body in `bracket()` |
| `hole mounting = through blank at [0 - width/4, 0] diameter bore counterbore bore + 4 depth 2` | through bore at x = −width/4 + counterbore (dia bore+4, depth 2 from top face) |
| `hole through blank at [width/4, 0] diameter bore as locating` | plain through bore at x = +width/4 |
| `connector mountingAxis / locatingAxis / top` | named datums in the source: `mounting_x`, `locating_x`, hole pitch = width/2, top face z = thickness |
| `color blank 6c9fc8` | not carried over (display colour only; the sheet renderer colours parts itself) |
| `instance small = Bracket at [0, 0, 0]` | `bracket(width=40, thickness=6, bore=4)` |
| `instance medium = Bracket(width = 60, bore = 5) at [0, 36, 0]` | `bracket(width=60, thickness=6, bore=5)` |
| `instance large = Bracket(width = 80, thickness = 8, bore = 6) at [0, 72, 0]` | `bracket(width=80, thickness=8, bore=6)` |

## Key dimensions (all three sizes)

| Preset | Width (X) | Depth (Y) | Thickness (Z) | Bore | Counterbore dia | Counterbore depth | Hole pitch (width/2) |
|:---|---:|---:|---:|---:|---:|---:|---:|
| small | 40 | 24 | 6 | 4 | 8 | 2 | 20 |
| medium | 60 | 24 | 6 | 5 | 9 | 2 | 30 |
| large | 80 | 24 | 8 | 6 | 10 | 2 | 40 |

- Corner fillet radius: 4 mm on all sizes.
- Mounting hole centre: x = −width/4; locating hole centre: x = +width/4.
- Plate gap in assembled / print_plate layout: 12 mm between plates.

## Verified dimensions

| Mode | Bounding Box (X × Y × Z) | Watertight | Bodies | Bed Fit (250×210×220) | Overhang >45° |
|:---|:---|:---:|---:|:---:|---:|
| `assembled` | 204.00 × 24.00 × 8.00 mm | Yes | 3 | PASS | 0.0 mm² |
| `print_plate` | 204.00 × 24.00 × 8.00 mm | Yes | 3 | PASS | 0.0 mm² |
| `part` small | 40.00 × 24.00 × 6.00 mm | Yes | 1 | PASS | 0.0 mm² |
| `part` medium | 60.00 × 24.00 × 6.00 mm | Yes | 1 | PASS | 0.0 mm² |
| `part` large | 80.00 × 24.00 × 8.00 mm | Yes | 1 | PASS | 0.0 mm² |

Each preset was verified individually via `part` mode with `--param`
overrides (see `design.scad` — the extra `part` render mode renders a
single bracket from the Customizer parameters, defaults = small).

## Layout note (deviation from the original)

The WebCAD instances stack along Y at 36 mm pitch (`[0,0,0]`, `[0,36,0]`,
`[0,72,0]`). The OpenSCAD layout places the three plates side by side
along X with a 12 mm gap, centred on the origin (total X span 204 mm).
Same plates, same spacing intent, but an X-row fits the 250 mm bed width
with margin and keeps the family readable in one top view. Both
`assembled` and `print_plate` use this flat layout — the plate's natural
print orientation (thickness along Z) is its assembled orientation, so
the two modes are geometrically identical.

## Print notes (Prusa MK3.9S HF0.4)

- Print the `print_plate` STL flat on the bed, no supports, no brim.
- Suggested: `0.20mm STRUCTURAL @MK4S HF0.4`, 3 perimeters, 20% infill.
- Whole family ≈ 15.8 g PLA at 20% infill (28.38 cm³).
- No FEA was run — this is a light mounting plate, not a load-bearing
  bracket; if it ever carries real load, run a WebCAD stress study first
  (see the `cad-design` skill's WebCAD lessons).
