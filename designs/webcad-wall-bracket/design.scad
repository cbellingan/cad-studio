// WebCAD Wall Bracket — OpenSCAD translation of the WebCAD ArchScript sample
// Units: millimeters (mm)
// Target Printer: Original Prusa MK3.9S HF0.4 (250 x 210 x 220 mm, 0.45 mm extrusion width)
//
// Original (WebCAD, Y-up): wall_plate 12x120x80 at [6,60,0], shelf
// 140x12x80 at [82,114,0], rib 12x40x24 at [18,88,0], all unioned.
// Mapping to OpenSCAD (Z-up): WebCAD Y -> Z (height), WebCAD Z -> Y (depth).
// The wall plate's back face sits at X=0 and the bracket sits on Z=0.
// See spec.md for the WebCAD FEA reference numbers (OpenSCAD has no FEA).

include <BOSL2/std.scad>

/* [View & Export] */
render_mode = "assembled"; // [assembled:Assembled, print_plate:Print Plate (Laid On Side)]

/* [Dimensions] */
// Wall plate thickness, X (mm)
wall_thickness = 12; // [6:1:20]
// Wall plate height, Z (mm)
wall_height = 120; // [60:1:200]
// Bracket depth, Y — wall plate and shelf (mm)
bracket_depth = 80; // [40:1:120]
// Shelf length beyond the wall plate front face, X (mm)
shelf_length = 140; // [60:1:200]
// Shelf thickness, Z (mm)
shelf_thickness = 12; // [6:1:20]
// Rib thickness along X (mm)
rib_thickness = 12; // [6:1:20]
// Rib height along Z (mm)
rib_height = 40; // [20:1:80]
// Rib depth along Y, centered (mm)
rib_depth = 24; // [12:1:40]

/* [Datums — WebCAD connectors, Z-up] */
// X of the wall mounting face (wallFace connector)
wall_face_x = 0;
// X of the shelf tip face (tipFace connector)
tip_face_x = 152;
// Z of the shelf tip centerline (tipFace connector, WebCAD Y=114)
tip_face_z = 114;

/* [Hidden] */
$fn = 48;
// Boolean overlap so the three boxes union into one manifold body
// (no coplanar zero-thickness faces at the joins)
join_overlap = 0.5;

// Design-intent checks (WebCAD `require` equivalents): relationships, not just dims.
assert(wall_height > shelf_thickness + rib_height,
    "wall must be taller than shelf + rib so the rib fits below the shelf");
assert(tip_face_x == wall_thickness + shelf_length,
    "tip face must sit one shelf-length beyond the wall plate front face");
assert(tip_face_z == wall_height - shelf_thickness / 2,
    "tip face must sit on the shelf centerline");
assert(rib_depth < bracket_depth,
    "rib must be narrower than the bracket depth (centered gusset)");

module bracket_core() {
    union() {
        // Wall plate: X 0..12, Y -40..40, Z 0..120
        translate([wall_thickness / 2, 0, wall_height / 2])
            cuboid([wall_thickness, bracket_depth, wall_height], anchor=CENTER);

        // Shelf: X 11.5..152 (0.5 overlap into the wall plate), Y -40..40,
        // Z 108..120 (top of the wall plate)
        shelf_x0 = wall_thickness - join_overlap;
        shelf_x1 = wall_thickness + shelf_length;
        translate([(shelf_x0 + shelf_x1) / 2, 0, wall_height - shelf_thickness / 2])
            cuboid([shelf_x1 - shelf_x0, bracket_depth, shelf_thickness], anchor=CENTER);

        // Rib (gusset, reproduced as the original box, not redesigned):
        // X 11.5..24, Y -12..12, Z 68..108.5 (0.5 overlap into wall plate and shelf)
        rib_x0 = wall_thickness - join_overlap;
        rib_x1 = wall_thickness + rib_thickness;
        rib_z0 = wall_height - shelf_thickness - rib_height;
        rib_z1 = wall_height - shelf_thickness + join_overlap;
        translate([(rib_x0 + rib_x1) / 2, 0, (rib_z0 + rib_z1) / 2])
            cuboid([rib_x1 - rib_x0, rib_depth, rib_z1 - rib_z0], anchor=CENTER);
    }
}

// ---------------------------------------------------------------------------
// Render Dispatch
// ---------------------------------------------------------------------------

if (render_mode == "assembled") {
    bracket_core();
} else if (render_mode == "print_plate") {
    // Laid flat on its back: the wall plate's back face (X=0) on the bed.
    // Rotate -90 deg about Y so the wall plate becomes a horizontal base
    // (120x80) and the shelf stands up as a vertical fin braced by the rib
    // at its foot. Footprint 120x80, height 152 — largest bed-contact face
    // (9600 mm2), and zero overhangs: the shelf and rib both sit directly
    // on the wall-plate base, so every downward face is supported.
    // (The side-laid alternative was tried first: a 480 mm2 severe-overhang
    // patch under the rib, 28 mm off the bed.)
    translate([wall_height, bracket_depth / 2, 0])
        rotate([0, -90, 0])
        bracket_core();
}
