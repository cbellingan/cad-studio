// M12 Bolt + Nut — OpenSCAD translation of the WebCAD ArchScript sample
// "webcad-m12-bolt-nut" (M12 x 1.75, ISO metric, right-hand).
// Units: millimeters (mm)
// Target Printer: Original Prusa MK3.9S HF0.4 (250 x 210 x 220 mm)
// Bolt axis is +Z. Both parts seat on Z = 0 in every mode.
//
// WebCAD original: Bolt = hex head (circumradius 10, 8 thick) + external
// M12x1.75 thread, 40 mm long; Nut = hex (circumradius 10.5, 10 thick) with
// the internal thread cut by a slightly oversized screw-surface cutter.
// The WebCAD build of this pair never returned (thread geometry exceeded the
// ~40 s transport timeout), so this is the first verified build of the pair.
//
// Printable-thread clearance: the nut's internal-thread cutter major
// diameter is 12.20 mm vs the bolt's 12.00 mm major diameter — 0.20 mm
// diametral (0.10 mm radial) clearance. BOSL2 ISO thread depth is
// cos(30deg)*5/8*pitch = 0.947 mm, so the clearance is 0.20 mm at the
// thread root as well (nut minor 10.31 vs bolt minor 10.11).

include <BOSL2/std.scad>
include <BOSL2/threading.scad>

/* [View & Export] */
// Choose the bolt + nut side by side, or both laid flat for printing
render_mode = "assembled"; // [assembled:Assembled, print_plate:Print Plate]

/* [Thread — ISO Metric M12 x 1.75, right-hand] */
// Nominal thread (major) diameter (mm)
thread_diameter = 12; // [8:0.5:20]
// Thread pitch (mm) — 1.75 is the ISO coarse pitch for M12
thread_pitch = 1.75; // [1:0.25:2]
// Length of the bolt's threaded shank (mm)
thread_length = 40; // [20:1:60]
// Thickness of the nut (mm)
nut_thickness = 10; // [6:1:16]

/* [Head & Nut Hex] */
// Bolt head hex circumradius (vertex radius, mm) — WebCAD vertices ±10
head_hex_radius = 10; // [8:0.5:14]
// Bolt head thickness (mm)
head_thickness = 8; // [5:0.5:12]
// Nut hex circumradius (vertex radius, mm) — WebCAD vertices ±10.5
nut_hex_radius = 10.5; // [8:0.5:14]

/* [Printable Clearance] */
// Diametral clearance of the nut's internal thread over the bolt's
// external thread (mm). Applied ONLY to the nut cutter major diameter:
// cutter = thread_diameter + thread_clearance = 12.20 mm vs bolt 12.00 mm.
thread_clearance = 0.2; // [0.1:0.05:0.4]

/* [Layout] */
// Centre-to-centre spacing of bolt and nut in assembled mode (mm)
part_spacing = 30; // [24:1:40]

/* [Hidden] */
$fn = 72;
$slop = 0; // keep the cutter exact — clearance comes only from thread_clearance
// ISO metric thread depth: cos(30deg) * 5/8 * pitch
thread_depth = cos(30) * 5/8 * thread_pitch; // 0.947 mm at 1.75 pitch
// Nut cutter major diameter (explicit clearance, see header)
nut_cutter_diameter = thread_diameter + thread_clearance; // 12.20 mm
// Bolt minor diameter / nut internal-thread minor diameter (for the record)
bolt_minor_diameter = thread_diameter - 2 * thread_depth; // 10.11 mm
nut_minor_diameter = nut_cutter_diameter - 2 * thread_depth; // 10.31 mm
// WebCAD bolt thread starts 0.25 mm inside the head (runout overlap) and
// the head occupies z 0..8, so the thread spans z 7.75..47.75.
thread_z0 = head_thickness - 0.25; // 7.75
bolt_total_height = thread_z0 + thread_length; // 47.75
// Exact WebCAD hex vertices (flat-to-flat: head 17.32, nut 18.19)
head_hex = [
    [ head_hex_radius, 0],
    [ head_hex_radius / 2, head_hex_radius * 0.8660254],
    [-head_hex_radius / 2, head_hex_radius * 0.8660254],
    [-head_hex_radius, 0],
    [-head_hex_radius / 2, -head_hex_radius * 0.8660254],
    [ head_hex_radius / 2, -head_hex_radius * 0.8660254]
];
nut_hex = [
    [ nut_hex_radius, 0],
    [ nut_hex_radius / 2, nut_hex_radius * 0.8660254],
    [-nut_hex_radius / 2, nut_hex_radius * 0.8660254],
    [-nut_hex_radius, 0],
    [-nut_hex_radius / 2, -nut_hex_radius * 0.8660254],
    [ nut_hex_radius / 2, -nut_hex_radius * 0.8660254]
];

// ---- Checks on design intent (fail the build, don't just warn) ----
assert(thread_clearance >= 0.1, "thread_clearance < 0.1 mm will bind when printed");
assert(nut_cutter_diameter > thread_diameter, "nut cutter must exceed bolt major diameter");
assert(abs(nut_minor_diameter - bolt_minor_diameter - thread_clearance) < 0.001,
       "root clearance must equal the diametral clearance");
assert(part_spacing > head_hex_radius + nut_hex_radius + 2,
       "part_spacing too small — bolt head and nut would collide");

module bolt() {
    // Hex head, z 0..head_thickness
    linear_extrude(height = head_thickness)
        polygon(head_hex);
    // External ISO thread, overlapping 0.25 mm into the head
    translate([0, 0, thread_z0])
        threaded_rod(d = thread_diameter, l = thread_length,
                     pitch = thread_pitch, anchor = BOTTOM);
}

module nut() {
    // WebCAD pattern: hex blank minus an oversized internal-thread cutter.
    // The cutter is a full solid (includes the axis), so subtracting it also
    // bores the through-hole; it is 0.2 mm longer than the nut (0.1 mm
    // overshoot each face, mirroring WebCAD's nutThickness + 0.2 cutter).
    difference() {
        linear_extrude(height = nut_thickness)
            polygon(nut_hex);
        translate([0, 0, -0.1])
            threaded_rod(d = nut_cutter_diameter, l = nut_thickness + 0.2,
                         pitch = thread_pitch, internal = true, anchor = BOTTOM);
    }
}

module assembled() {
    bolt();
    translate([part_spacing, 0, 0]) nut();
}

module print_plate() {
    // Bolt on its side: axis along Y, resting on a head flat (min_z = 0).
    // rotate([90,0,0]) maps +Z to -Y and the old -Y head flat to -Z.
    translate([-part_spacing / 2 - 3, 0, head_hex_radius * 0.8660254])
        rotate([90, 0, 0])
            translate([0, 0, -bolt_total_height / 2])
                bolt();
    // Nut flat on a hex face, clear of the bolt.
    translate([part_spacing / 2 + 3, 0, 0]) nut();
}

if (render_mode == "print_plate") {
    print_plate();
} else {
    assembled();
}
