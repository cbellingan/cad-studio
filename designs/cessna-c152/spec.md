# Cessna 152 — 3D Printable Model with Working Control Surfaces

## Goal
A scale-proportioned, 3D-printable **Cessna 152** high-wing trainer (~1:33.4 scale, **303.9 mm wingspan × 234.8 mm length × 83.5 mm height**) with **working control surfaces** (left/right ailerons, left/right flaps, elevator, and rudder), rolling tricycle landing gear, and a spinning propeller — engineered to print **flat with zero supports** in **two plates** on an Original Prusa MK3.9S (`250 × 210 × 220 mm`), with the fuselage split cleanly into **Left and Right halves**.

## Verified Dimensions & Mesh Audit

| Export File | Footprint (X × Y × Z) | Bodies | Watertight | Prusa Bed Fit | Overhangs (>60°) | Est. PLA (20% infill) |
|---|---|---|---|---|---|---|
| `cessna-c152_plate_1_fuselage.stl` | `220.50 × 184.00 × 15.50 mm` | 9 | Pass | Pass | **OK** (`0` sig. patches) | ~76 g |
| `cessna-c152_plate_2_wings_tail.stl` | `213.82 × 155.70 × 7.60 mm` | 11 | Pass | Pass | **OK** (`0` sig. patches) | ~41 g |
| `cessna-c152_assembled.stl` (preview) | `234.80 × 303.91 × 83.50 mm` | 23 | Preview | — | — | ~117 g total |

Individual sub-part STLs are also exported in `exports/`:
- `cessna-c152_part_fuselage_left.stl` (`202.50 × 68.00 × 15.50 mm`)
- `cessna-c152_part_fuselage_right.stl` (`202.50 × 68.00 × 15.50 mm`)
- `cessna-c152_part_wing_left.stl` (`145.10 × 46.00 × 7.60 mm`)
- `cessna-c152_part_wing_right.stl` (`145.10 × 46.00 × 7.60 mm`)
- `cessna-c152_part_control_surfaces.stl` (`129.65 × 37.00 × 5.00 mm`)
- `cessna-c152_part_tail_group.stl` (`127.50 × 49.99 × 5.19 mm`)
- `cessna-c152_part_gear_prop.stl` (`219.50 × 32.00 × 11.00 mm`)

## Production Print Plan (Original Prusa MK3.9S HF0.4)
- **PrusaSlicer Preset**: `0.20mm STRUCTURAL @MK4S HF0.4` (or `0.15mm STRUCTURAL` for even smoother curved fuselage lofting)
- **Material**: PLA or PETG (PLA recommended for crisp hinge bores and easy CA gluing; print control surfaces / spinner in a contrasting accent color if desired via `part_control_surfaces` + `part_tail_group`!)
- **Perimeters**: `3` perimeters (`1.35 mm` walls)
- **Infill**: `15%–20%` Gyroid
- **Supports**: **None!** Every part rests flat on `Z = 0` with large bed contact (`>12,900 mm²` per plate) and 45° teardrop bores / beveled knuckles.
- **Brim**: None needed (standard Prusa textured/smooth PEI bed adhesion is plenty; optionally enable a 3 mm outer brim on small wheels/spinner only if your bed adhesion is low).
- **Hardware Needed**: Raw **`1.75 mm` filament** right off your spool + CA (super) glue!

## Assembly Instructions (Using Raw 1.75 mm Filament Pins)
1. **Dry-fit hinge pins**: Straighten a length of raw `1.75 mm` filament by rolling/flexing it gently. Test-slide it through the teardrop hinge bores of the wings, flaps, ailerons, horizontal stabilizer, elevator, and rudder (if tight from elephant foot or seam zits, run a `2.0–2.2 mm` drill bit by hand or widen `hinge_clearance` slider).
2. **Assemble Horizontal Stabilizer + Elevator**: Mate the elevator knuckles into the horizontal stabilizer knuckles and slide a **`94 mm` piece of 1.75 mm filament** straight through from one tip to the other. Dab a tiny drop of CA on the two outer stabilizer tips only (keep glue clear of the elevator knuckles!).
3. **Assemble Left & Right Fuselage Halves**:
   - Insert **five `11 mm` filament dowel pins** into the alignment holes on the flat `Y = 0` face of the Left Fuselage Half.
   - Slide the **Horizontal Stabilizer** halfway into the tailcone through-slot, seat the **Main Landing Gear Arch** into the transverse belly slot, and seat the **Nose Gear Strut** into the nose belly pocket.
   - Apply CA glue to the flat `Y = 0` mating face (keep glue away from the rudder hinge bore and nose prop shaft bore!), align the Right Fuselage Half over the 5 dowel pins, and press firmly together.
4. **Install Working Rudder**: Interleave the rudder knuckles with the vertical fin knuckles and slide a **`41 mm` piece of 1.75 mm filament** down through the vertical hinge line.
5. **Assemble Wings, Flaps & Ailerons**:
   - For each wing (Left & Right), interleave the **Flap** (inboard) and **Aileron** (outboard) with the wing knuckles and slide a single **`130 mm` piece of 1.75 mm filament** in from the wing root rib all the way into the blind pocket of the wingtip cap!
   - Both flap (`0°–40°`) and aileron (`±25°`) now pivot completely independently on the same continuous pin — and when you insert the wing spar tongue into the fuselage cabin roof socket, the fuselage side automatically captures the pin!
   - Glue (or snug press-fit) both **Wings** into the cabin roof sockets and snap/glue the two **Wing Struts** into the lower fuselage and under-wing sockets.
6. **Install Wheels & Spinning Propeller**:
   - Thread a **`12 mm` filament axle** through each main gear leg tip + main wheel, and through the single-sided nose gear strut + nose wheel (mushroom/warm-flatten or dab CA on the inner pin tip so wheels roll freely).
   - Press a **`22 mm` filament shaft** into the **Spinner**, through the **Propeller** hub (dab of CA between prop & shaft), and insert into the free-spinning nose cowling bore!
