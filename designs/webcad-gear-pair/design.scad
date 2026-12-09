// 20T/40T spur gear pair on a mounting frame — OpenSCAD port of WebCAD's
// engineering_gear_pair sample, WITH THE MESH FIXED.
// Units: millimeters (mm)
// Target Printer: Original Prusa MK3.9S HF0.4 (250 x 210 x 220 mm)
// Orientation: OpenSCAD Z-up. WebCAD was Y-up; its Y axis maps to Z here
// (plate lies flat on the bed, gear axes vertical along Z).
// WebCAD original: FAIL — gears penetrated 5 mm at the mesh at CD 60.3 mm.
// This port uses true BOSL2 involute teeth, CD 60.5 mm, 0.3 mm backlash,
// and half-pitch tooth phasing. See spec.md for the numbers.

include <BOSL2/std.scad>
include <BOSL2/gears.scad>

/* [View & Export] */
render_mode = "assembled"; // [assembled:Assembled, print_plate:Print Plate]

/* [Gears — Mesh] */
// Gear module (pitch diameter / teeth) (mm)
gear_module = 2; // [1.8:0.1:2.2]
// Pinion tooth count
pinion_teeth = 20; // [12:1:30]
// Wheel tooth count
wheel_teeth = 40; // [20:1:60]
// Gear face thickness (mm)
gear_thickness = 10; // [6:0.5:16]
// Pressure angle (deg)
pressure_angle = 20; // [14.5:0.5:25]
// Backlash — circumferential tooth thinning per gear, extra for printed fit (mm)
gear_backlash = 0.3; // [0:0.05:0.6]
// Center distance — pitch radii sum (60) + 0.5 printed-fit clearance (mm)
center_distance = 60.5; // [60:0.1:62]
// Wheel tooth phasing — half of the wheel tooth pitch (360/40/2), puts a gap facing the pinion tooth (deg)
wheel_phase_deg = 4.5; // [0:0.5:9]

/* [Gears — Bore & Keyway] */
// Gear bore diameter (mm)
gear_bore_dia = 8.2; // [6:0.1:12]
// Keyway slot width (mm)
keyway_width = 4; // [3:0.1:6]
// Keyway outer radius — key top (5.9) + 0.3 clearance (mm)
keyway_outer_r = 6.2; // [5.5:0.1:8]

/* [Shafts] */
// Shaft radius (mm)
shaft_radius = 3.9; // [3:0.1:6]
// Shaft length (mm)
shaft_height = 26; // [15:1:40]
// Key width (mm)
key_width = 3.6; // [2:0.1:6]
// Key length along the shaft axis (mm)
key_length = 9; // [5:0.5:15]
// Key radial thickness (mm)
key_thickness = 2.5; // [1.5:0.1:4]
// Key radial center — shaft surface (3.9) + half thickness, embedded 0.5 (mm)
key_radial_center = 4.65; // [3.5:0.05:6]

/* [Frame] */
// Frame plate length along X (mm)
plate_length = 130; // [80:1:200]
// Frame plate width along Y (mm)
plate_width = 80; // [40:1:150]
// Frame plate thickness (mm)
plate_thickness = 6; // [3:0.5:12]
// Plate center X — pinion axis sits at X=0, plate extends -35..+95 (mm)
plate_center_x = 30; // [-20:1:60]
// Boss radius around each shaft bore (mm)
boss_radius = 8; // [5:0.5:15]
// Boss height above the plate top (mm)
boss_height = 8; // [4:0.5:16]
// Frame bore radius — shaft (3.9) + 0.4 clearance (mm)
frame_bore_radius = 4.3; // [4:0.1:6]

/* [Hidden] */
$fn = 48;
// Derived gear geometry (BOSL2 involute, profile_shift=0, clearance=mod/4=0.5).
pinion_pitch_r = pitch_radius(mod=gear_module, teeth=pinion_teeth);
wheel_pitch_r = pitch_radius(mod=gear_module, teeth=wheel_teeth);
pinion_tip_r = outer_radius(mod=gear_module, teeth=pinion_teeth, profile_shift=0);
wheel_tip_r = outer_radius(mod=gear_module, teeth=wheel_teeth, profile_shift=0);
pinion_root_r = root_radius(mod=gear_module, teeth=pinion_teeth, backlash=gear_backlash, clearance=gear_module/4, profile_shift=0);
wheel_root_r = root_radius(mod=gear_module, teeth=wheel_teeth, backlash=gear_backlash, clearance=gear_module/4, profile_shift=0);
// Tip/root clearances at the corrected center distance (must stay >= 0.5).
pinion_tip_clearance = center_distance - wheel_root_r - pinion_tip_r;
wheel_tip_clearance = center_distance - pinion_root_r - wheel_tip_r;
// Design-intent checks (WebCAD `require` equivalents) — fail the build, don't just warn.
assert(abs((pinion_pitch_r + wheel_pitch_r) - 60) < 0.01, "pitch radii must sum to 60");
assert(pinion_tip_clearance >= 0.5, str("pinion tip must clear wheel root, got ", pinion_tip_clearance));
assert(wheel_tip_clearance >= 0.5, str("wheel tip must clear pinion root, got ", wheel_tip_clearance));
assert(abs(wheel_teeth / pinion_teeth - 2) < 0.01, "ratio must be 2:1 (driven -0.5)");
echo(str("MESH pinion tip r=", pinion_tip_r, " root r=", pinion_root_r,
        " | wheel tip r=", wheel_tip_r, " root r=", wheel_root_r,
        " | CD=", center_distance,
        " | pinion-tip clearance=", pinion_tip_clearance,
        " wheel-tip clearance=", wheel_tip_clearance));

// Print-plate layout (hidden): frame stays at its assembled spot; gears and
// shafts are spaced apart with >= 5 mm gaps. Print bbox 179 x 174 mm.
pinion_print_pos = [122, 0];
wheel_print_pos = [10, 92];
shaft_a_print_pos = [90, 92];
shaft_b_print_pos = [115, 92];

// One spur gear with a round bore + rectangular keyway, centered at the
// origin, axis along Z, tooth centered on +Y (BOSL2 convention). The keyway
// slot points +Y, matching the shaft key.
module gear_with_keyway(teeth, phase_deg) {
    difference() {
        spur_gear(mod=gear_module, teeth=teeth, thickness=gear_thickness,
            pressure_angle=pressure_angle, profile_shift=0,
            backlash=gear_backlash, clearance=gear_module/4,
            spin=phase_deg, anchor=CENTER);
        // Bore (overshoot both faces so no coplanar faces remain).
        cyl(d=gear_bore_dia, h=gear_thickness + 2, anchor=CENTER);
        // Keyway: from inside the bore (r=3) out to keyway_outer_r.
        translate([0, (3 + keyway_outer_r) / 2, 0])
            cuboid([keyway_width, keyway_outer_r - 3, gear_thickness + 2], anchor=CENTER);
    }
}

// Shaft + key as one part, built with its bottom face at Z=0 so it can be
// stood on the bed for printing. Assembled placement lifts it by 2 mm so
// its lower end sits inside the frame bore.
module shaft_with_key() {
    union() {
        translate([0, 0, shaft_height / 2])
            cyl(r=shaft_radius, h=shaft_height, anchor=CENTER);
        // Key: radial center 4.65, spans Z 13.5..22.5 (inside the gear,
        // which sits at Z 15..25 when assembled).
        translate([0, key_radial_center, shaft_height / 2 + 5])
            cuboid([key_width, key_thickness, key_length], anchor=CENTER);
    }
}

// Frame: plate + two bosses, minus two shaft bores. Seated on Z=0.
module frame() {
    difference() {
        union() {
            translate([plate_center_x, 0, plate_thickness / 2])
                cuboid([plate_length, plate_width, plate_thickness], anchor=CENTER);
            for (x = [0, center_distance])
                translate([x, 0, plate_thickness + boss_height / 2])
                    cyl(r=boss_radius, h=boss_height, anchor=CENTER);
        }
        for (x = [0, center_distance])
            translate([x, 0, 7])
                cyl(r=frame_bore_radius, h=30, anchor=CENTER);
    }
}

module assembled() {
    color("#4a5563") frame();
    // Shafts: bottom 2 mm inside the frame bore, top at Z=28.
    color("#b08d57") translate([0, 0, 2]) shaft_with_key();
    color("#b08d57") translate([center_distance, 0, 2]) shaft_with_key();
    // Gears centered at Z=20 (span 15..25), 1 mm above the boss tops.
    color("#2563eb") translate([0, 0, 20]) gear_with_keyway(pinion_teeth, 0);
    color("#8f98a4") translate([center_distance, 0, 20]) gear_with_keyway(wheel_teeth, wheel_phase_deg);
}

module print_plate() {
    color("#4a5563") frame();
    color("#2563eb") translate([pinion_print_pos[0], pinion_print_pos[1], gear_thickness / 2])
        gear_with_keyway(pinion_teeth, 0);
    color("#8f98a4") translate([wheel_print_pos[0], wheel_print_pos[1], gear_thickness / 2])
        gear_with_keyway(wheel_teeth, wheel_phase_deg);
    color("#b08d57") translate([shaft_a_print_pos[0], shaft_a_print_pos[1], 0]) shaft_with_key();
    color("#b08d57") translate([shaft_b_print_pos[0], shaft_b_print_pos[1], 0]) shaft_with_key();
}

if (render_mode == "print_plate") {
    print_plate();
} else {
    assembled();
}
