// Parametric Gusseted Mounting Bracket — Phase 2 Production Refined
// Units: millimeters (mm)
// Target Printer: Original Prusa MK3.9S HF0.4 (250 x 210 x 220 mm, 0.45 mm extrusion width)

include <BOSL2/std.scad>

/* [View & Export] */
// Choose visual assembly, single-piece upright print, or max-strength split side-laid print
render_mode = "print_plate"; // [assembled:Assembled, print_plate:Print Plate (Upright Support-Free), print_plate_strong:Print Plate (Max-Strength Split), part_left:Part Left Half, part_right:Part Right Half]

/* [Dimensions] */
// Bracket width along the bend (mm)
bracket_width = 45; // [20:1:150]
// Base flange length (mm)
base_length = 60; // [25:1:150]
// Upright flange height (mm)
wall_height = 55; // [25:1:150]
// Flange thickness — multiple of 0.45 mm extrusion width (mm)
wall_thickness = 5.4; // [2.7:0.45:12.6]
// Outer corner rounding radius (mm)
corner_radius = 6; // [2:0.5:15]

/* [Reinforcement & Fasteners] */
// Add side gusset ribs for bending stiffness
add_gussets = true;
// Gusset thickness — multiple of 0.45 mm extrusion width (mm)
gusset_thickness = 3.6; // [1.8:0.45:9]
// Mounting hole diameter (M4 clearance = 4.4, M5 = 5.4) (mm)
hole_diameter = 4.4; // [3.2:0.2:10]
// Number of holes per flange
holes_per_flange = 2; // [1:1:4]
// Edge chamfer on exposed faces (mm)
edge_chamfer = 0.8; // [0:0.2:2]

/* [3DP Production Refinement (MK3.9S)] */
// Bottom elephant-foot relief chamfer for print bed contact (mm)
bed_chamfer = 0.4; // [0:0.1:0.8]
// Alignment pin bore diameter for split mode (1.75 mm filament + 0.15 mm clearance = 1.90 mm)
pin_hole_diameter = 1.9; // [1.75:0.05:3.5]
// Alignment pin socket depth per half (mm)
pin_hole_depth = 6; // [3:0.5:12]
// Spacing between split halves on print plate (mm)
plate_spacing = 10; // [5:1:25]

/* [Hidden] */
$fn = 48;

module mounting_holes(length, count, dia, thick, teardrop_angle_deg=undef) {
    usable = bracket_width - 2 * (add_gussets ? gusset_thickness + 5 : 5);
    for (i = [0 : count - 1]) {
        x_pos = count == 1 ? 0 : -usable / 2 + i * (usable / (count - 1));
        translate([x_pos, length * 0.62, 0]) {
            if (!is_undef(teardrop_angle_deg)) {
                rotate([0, 0, teardrop_angle_deg])
                linear_extrude(height=thick + 2, center=true)
                    teardrop2d(d=dia, ang=45);
            } else {
                cyl(d=dia, h=thick + 2, anchor=CENTER);
            }
        }
    }
}

module flange_plate(w, l, t, r, ch_top, ch_bot, corner_45=false) {
    path = corner_45
        ? rect([w, l], chamfer=[r, r, 0, 0])
        : rect([w, l], rounding=[r, r, 0, 0]);
    if (ch_top > 0 || ch_bot > 0) {
        offset_sweep(
            path,
            height=t,
            bottom=ch_bot > 0 ? os_chamfer(width=ch_bot) : undef,
            top=ch_top > 0 ? os_chamfer(width=ch_top) : undef
        );
    } else {
        linear_extrude(height=t) polygon(path);
    }
}

module bracket_core(use_teardrop_vertical_flange=false, use_bed_chamfer=false, split_teardrop_dir=0) {
    bot_ch = use_bed_chamfer ? bed_chamfer : 0;
    is_split = split_teardrop_dir != 0;
    base_td = is_split ? (split_teardrop_dir < 0 ? -90 : 90) : undef;
    vert_td = is_split ? (split_teardrop_dir < 0 ? -90 : 90) : (use_teardrop_vertical_flange ? 0 : undef);

    difference() {
        union() {
            // Horizontal base flange (45-deg corner bevel when side-laid so bottom corner has 0 overhang)
            translate([0, base_length / 2, 0])
                flange_plate(bracket_width, base_length, wall_thickness, corner_radius, edge_chamfer, bot_ch, is_split);

            // Vertical flange (flush back spine, chamfered front face only)
            translate([0, wall_thickness, wall_height / 2])
                rotate([90, 0, 0])
                flange_plate(bracket_width, wall_height, wall_thickness, corner_radius, 0, edge_chamfer, is_split);

            // Solid outer 90-deg heel fill (cleanly inset from outer X & Z faces to stay 100% manifold)
            translate([0, wall_thickness / 2, wall_thickness / 2])
                cuboid([bracket_width - 2 * bot_ch, wall_thickness, wall_thickness], anchor=CENTER);

            // Inner 90-deg stress-relief fillet rib along the bend root
            translate([0, wall_thickness - 0.5, wall_thickness - 0.5])
                rotate([0, 90, 0])
                linear_extrude(height=bracket_width - 2 * edge_chamfer - 0.4, center=true)
                    polygon([[0, 0], [0, 3.5], [-3.5, 0]]);

            // Side gusset ribs — rooted solidly at Z=0 (or stepped with 45-deg bed_chamfer) with zero undercut
            if (add_gussets) {
                gusset_len = base_length - wall_thickness - corner_radius - (bot_ch > 0 ? 0.5 : 0);
                gusset_h = wall_height - wall_thickness - corner_radius - (bot_ch > 0 ? 0.5 : 0);
                for (side = [-1, 1]) {
                    x_off = side * (bracket_width / 2 - gusset_thickness / 2);
                    // Inset slightly from outer chamfer when upright so edges never pinch on the chamfer seam
                    g_inset = bot_ch > 0 ? max(bot_ch, edge_chamfer) : 0;
                    g_thick = gusset_thickness;
                    g_x = side * (bracket_width / 2 - g_inset - g_thick / 2);
                    translate([bot_ch > 0 ? g_x : x_off, 0, 0])
                        rotate([90, 0, 90])
                        linear_extrude(height=g_thick, center=true)
                            polygon([
                                [wall_thickness - 0.8, bot_ch > 0 ? bot_ch + 0.1 : 0],
                                [wall_thickness + gusset_len, bot_ch > 0 ? bot_ch + 0.1 : 0],
                                [wall_thickness + gusset_len, wall_thickness],
                                [wall_thickness, wall_thickness + gusset_h],
                                [wall_thickness - 0.8, wall_thickness + gusset_h]
                            ]);
                }
            }
        }

        // Base mounting holes
        translate([0, 0, wall_thickness / 2])
            mounting_holes(base_length, holes_per_flange, hole_diameter, wall_thickness, base_td);

        // Upright flange mounting holes
        translate([0, wall_thickness / 2, 0])
            rotate([90, 0, 0])
            mounting_holes(wall_height, holes_per_flange, hole_diameter, wall_thickness, vert_td);
    }
}

// Alignment pin holes crossing the X=0 split plane (sized for 1.75 mm filament dowels)
module split_alignment_pins() {
    pin_pts = [
        [wall_thickness / 2, wall_thickness / 2],
        [base_length * 0.36, wall_thickness / 2],
        [wall_thickness / 2, wall_height * 0.38],
        [base_length * 0.84, wall_thickness / 2],
        [wall_thickness / 2, wall_height * 0.84]
    ];
    for (pt = pin_pts) {
        translate([0, pt[0], pt[1]])
            rotate([0, 90, 0])
            cyl(d=pin_hole_diameter, h=pin_hole_depth * 2, anchor=CENTER);
    }
}

// Extract left (-1) or right (+1) half with filament alignment sockets, laid flat on its outer gusset face (Z=0)
module split_half(side_sign) {
    if (side_sign < 0) {
        rotate([0, -90, 0])
        translate([bracket_width / 2, 0, 0])
        difference() {
            intersection() {
                bracket_core(use_teardrop_vertical_flange=false, use_bed_chamfer=false, split_teardrop_dir=-1);
                translate([-bracket_width - 1, -5, -5])
                    cube([bracket_width + 1, base_length + 10, wall_height + 10]);
            }
            split_alignment_pins();
        }
    } else {
        rotate([0, 90, 0])
        translate([-bracket_width / 2, 0, 0])
        difference() {
            intersection() {
                bracket_core(use_teardrop_vertical_flange=false, use_bed_chamfer=false, split_teardrop_dir=1);
                translate([0, -5, -5])
                    cube([bracket_width + 1, base_length + 10, wall_height + 10]);
            }
            split_alignment_pins();
        }
    }
}

// ---------------------------------------------------------------------------
// Render Dispatch
// ---------------------------------------------------------------------------

if (render_mode == "assembled") {
    bracket_core(use_teardrop_vertical_flange=false, use_bed_chamfer=false);
} else if (render_mode == "print_plate") {
    bracket_core(use_teardrop_vertical_flange=true, use_bed_chamfer=true);
} else if (render_mode == "part_left") {
    translate([wall_height / 2, -base_length / 2, 0])
        split_half(-1);
} else if (render_mode == "part_right") {
    translate([-wall_height / 2, -base_length / 2, 0])
        split_half(1);
} else if (render_mode == "print_plate_strong") {
    translate([-plate_spacing / 2, -base_length / 2, 0])
        split_half(-1);
    translate([plate_spacing / 2, -base_length / 2, 0])
        split_half(1);
}
