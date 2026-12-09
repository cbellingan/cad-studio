# webcad-m12-bolt-nut — M12 × 1.75 Bolt + Nut

## Goal

OpenSCAD (BOSL2) translation of the WebCAD ArchScript sample `M12 bolt + nut`:
a hex-head M12 bolt with an external ISO metric thread and a hex nut with a
matching internal thread, as two separate printable bodies.

## WebCAD original — verdict

The ArchScript source **validates clean in WebCAD, but the build never
returned**: the `screwSurface` + helical joint + 33-sample fit sweep exceeded
the ~40 s transport timeout and wedged the single build slot. This OpenSCAD
version is therefore the **first verified build of this pair** — it compiles
in ~2 s and verifies watertight.

## Thread spec

- **M12 × 1.75, ISO metric, right-hand, single start** (ISO coarse pitch)
- Bolt: external thread, major diameter 12.00 mm, length 40 mm
- Nut: internal thread, 10 mm thick, cut with a `threaded_rod(internal=true)`
  cutter body following the WebCAD `threadCut` pattern
- BOSL2 ISO thread depth: cos(30°) × 5/8 × 1.75 = **0.947 mm**
- Bolt minor diameter: 12.00 − 2 × 0.947 = **10.11 mm**

## Printable clearance (explicit)

- **0.20 mm diametral (0.10 mm radial)** clearance, applied **only to the
  nut's internal-thread cutter major diameter**: cutter = **12.20 mm** vs
  bolt major = **12.00 mm**.
- The clearance is preserved at the thread root as well: nut internal minor
  = 12.20 − 2 × 0.947 = **10.31 mm** vs bolt minor 10.11 mm → also 0.20 mm.
- `$slop` is set to 0 globally so the clearance comes only from this explicit
  number, not from BOSL2's hidden slop. Two `assert()`s in `design.scad`
  fail the build if the clearance drops below 0.1 mm or the root clearance
  stops matching the diametral clearance.
- WebCAD's own fit sweep asked for minClearance 0.08 mm; 0.20 mm is the
  looser, print-friendly choice for 0.4 mm-nozzle FDM. If the printed nut
  feels loose, reduce `thread_clearance` toward 0.15 mm; if it binds,
  raise it toward 0.30 mm. (No physical fit test has been done yet —
  Phase 2 should print the pair and check the screw fit through several
  full turns, per the skill's fit-sweep lesson.)

## What was translated (and what changed)

| WebCAD | OpenSCAD |
|---|---|
| Bolt axis = Y, head at y 0..8 | Bolt axis = +Z, head at z 0..8, both parts seat on Z = 0 |
| Head hex, circumradius 10 (vertices ±10, ±5/±8.660254) | Same polygon, verbatim, `linear_extrude` 8 mm |
| Thread `screwSurface`, height 40, centred y 27.75 (spans 7.75..47.75) | `threaded_rod(d=12, l=40, pitch=1.75)`, base at z 7.75 (0.25 mm overlap into the head, matching the WebCAD runout) |
| Nut hex, circumradius 10.5, 10 thick | Same polygon, verbatim, `linear_extrude` 10 mm |
| Nut cutter `screwSurface` internal, height 10.2, centred at 5 | `threaded_rod(d=12.2, l=10.2, pitch=1.75, internal=true)`, base at z −0.1 (0.1 mm overshoot per face) |
| Helical joint, engagement 1800° (5 turns), fit sweep 33 samples | Not modelled — OpenSCAD has no joints. The clearance is verified numerically (above) instead of by sweep. |
| Colours: bolt `4F6D8A` blue-grey, nut `D6A84B` brass | Not carried over (single-material FDM print) |

Deviations: axis changed Y → Z (OpenSCAD convention); the engagement joint
and fit sweep are not modelled; colours dropped. All dimensions are faithful.

## Verified dimensions

| Mode | X × Y × Z (mm) | Bodies | Watertight | Bed fit |
|---|---|---|---|---|
| `assembled` (bolt + nut side by side, 30 mm centres) | 50.50 × 18.19 × 47.75 | 2 | yes | PASS |
| `print_plate` (bolt on its side, nut flat) | 56.50 × 47.75 × 17.32 | 2 | yes | PASS |

- Assembled: bolt head spans x −10..10, nut centre x 30 (gap 9.5 mm).
- Print plate: bolt axis along Y, resting on a head flat; nut flat on a hex
  face at x +18, bolt centre x −18. No collisions (9.5 mm+ clearances).
- Mass (PLA, ~20% infill heuristic): ~4.3 g for the pair.

## Print notes

- Print the pair from `print_plate` mode; the parts are separate bodies.
- **Bolt-on-its-side caveat:** the head flat (17.32 mm flat-to-flat) is the
  bolt's only bed contact — the Ø12 shank's lowest crest floats **2.66 mm**
  above the bed at the tip, so the shank's first layers print over air.
  Phase 2 should either add support under the shank or tilt the bolt ~3.8°
  so the thread crest touches the bed. (A real bolt lies tilted this way;
  the model keeps the axis horizontal per the translation spec.)
- Nut prints flat on a hex face; internal thread is a normal FDM overhang
  (verify: 0 mm² severe >60° overhang in assembled mode).
- No supports needed for the nut; none for the bolt head. See the caveat
  above for the bolt shank.
- Suggested: 0.20 mm layers, 3 perimeters, 20% infill, no brim needed
  (nut face contact ~203 mm², head flat ~139 mm²).

## Files

- `design.scad` — parametric source (Customizer block at top, `render_mode`)
- `renders/webcad-m12-bolt-nut_assembled_sheet.png` — 4-view sheet
- `renders/webcad-m12-bolt-nut_print_plate_sheet.png` — 4-view sheet
- `exports/webcad-m12-bolt-nut_print_plate.stl` — verified print STL
- `exports/webcad-m12-bolt-nut_assembled.stl` — assembled STL (from verify)
