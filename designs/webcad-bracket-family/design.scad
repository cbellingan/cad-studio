// WebCAD Bracket Family — parametric flat mounting-plate family
// Translated from WebCAD ArchScript (component Bracket, three instances)
// Units: millimeters (mm)
// Target Printer: Original Prusa MK3.9S HF0.4 (250 x 210 x 220 mm)

include <BOSL2/std.scad>

/* [View & Export] */
render_mode = "assembled"; // [assembled:Assembled, print_plate:Print Plate, part:Single Bracket (Customizer Params)]

/* [Family Defaults] */
// Default plate width (mm) — small preset
bracket_width = 40; // [20:1:120]
// Default plate thickness (mm)
bracket_thickness = 6; // [3:0.5:12]
// Default bore diameter (mm)
bracket_bore = 4; // [3:0.5:10]

/* [Plate Geometry] */
// Plate depth, constant across the family (mm)
plate_depth = 24; // [16:1:40]
// Corner fillet radius (mm)
corner_radius = 4; // [2:0.5:8]
// Counterbore depth from the top face (mm)
counterbore_depth = 2; // [1:0.5:4]
// Gap between plates on the plate / in the assembly (mm)
plate_gap = 12; // [4:1:30]

/* [Hidden] */
$fn = 48;

// Named feature datums (WebCAD connectors, translated):
//   mounting hole centre x = -width/4, locating hole centre x = +width/4
//   hole pitch (centre distance) = width/2
//   top face z = thickness, counterbore dia = bore + 4

module bracket(width=40, thickness=6, bore=4) {
    mounting_x = -width / 4;   // mounting hole (counterbored)
    locating_x =  width / 4;   // locating hole (plain through)
    cbore_d = bore + 4;        // counterbore diameter
    difference() {
        // Flat plate: width x plate_depth, corner fillet, thickness along Z
        linear_extrude(height=thickness)
            rect([width, plate_depth], rounding=corner_radius);
        // Mounting hole: through bore + counterbore from the top face
        translate([mounting_x, 0, -1])
            cyl(d=bore, h=thickness + 2, anchor=BOTTOM);
        translate([mounting_x, 0, thickness - counterbore_depth])
            cyl(d=cbore_d, h=counterbore_depth + 1, anchor=BOTTOM);
        // Locating hole: plain through bore
        translate([locating_x, 0, -1])
            cyl(d=bore, h=thickness + 2, anchor=BOTTOM);
    }
}

// Family instances (WebCAD: small / medium / large), laid flat on Z=0,
// side by side along X with plate_gap between them. Total X span:
// 40 + 60 + 80 + 2*plate_gap = 204 mm, centred on X=0, Y centred on 0.
module bracket_family() {
    total_w = 40 + 60 + 80 + 2 * plate_gap;
    translate([-total_w / 2 + 40 / 2, 0, 0])
        bracket(width=40, thickness=6, bore=4);          // small
    translate([-total_w / 2 + 40 + plate_gap + 60 / 2, 0, 0])
        bracket(width=60, thickness=6, bore=5);          // medium
    translate([-total_w / 2 + 40 + plate_gap + 60 + plate_gap + 80 / 2, 0, 0])
        bracket(width=80, thickness=8, bore=6);          // large
}

// ---------------------------------------------------------------------------
// Render Dispatch
// ---------------------------------------------------------------------------

if (render_mode == "assembled") {
    bracket_family();
} else if (render_mode == "print_plate") {
    // Same flat layout: all three plates seated on Z=0, spaced apart,
    // no collisions — the natural print orientation (thickness along Z).
    bracket_family();
} else if (render_mode == "part") {
    // Single bracket from the Customizer parameters above (defaults = small).
    // Used to verify each preset individually via --param overrides.
    bracket(width=bracket_width, thickness=bracket_thickness, bore=bracket_bore);
}
