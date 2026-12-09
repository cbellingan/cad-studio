include <BOSL2/std.scad>

/* [View & Export] */
// Select assembled preview, ready-to-print flat plates, or individual parts
render_mode = "assembled"; // [assembled:Assembled (Preview), plate_1_fuselage:Plate 1 — Fuselage & Gear, plate_2_wings_tail:Plate 2 — Wings & Tail, part_fuselage_left:Part — Fuselage Left, part_fuselage_right:Part — Fuselage Right, part_wing_left:Part — Wing Left, part_wing_right:Part — Wing Right, part_control_surfaces:Part — Flaps & Ailerons, part_tail_group:Part — H-Stab / Elevator / Rudder, part_gear_prop:Part — Gear / Struts / Prop]

/* [Control Surface Test (Assembled View)] */
// Aileron differential deflection (deg, + rolls right: L down, R up)
aileron_deflection = 0; // [-25:5:25]
// Flap deflection downward (deg)
flap_deflection = 0; // [0:5:40]
// Elevator pitch deflection (deg, + pitches nose up)
elevator_deflection = 0; // [-25:5:25]
// Rudder yaw deflection (deg, + yaws right)
rudder_deflection = 0; // [-30:5:30]
// Propeller rotation angle (deg)
prop_angle = 25; // [0:15:180]

/* [Aircraft Scale & Proportions] */
// Overall model scale multiplier (1.0 = ~304 mm wingspan, ~228 mm length)
model_scale = 1.0; // [0.75:0.05:1.10]
// Wing dihedral angle (deg)
wing_dihedral = 1.5; // [0:0.5:3]

/* [3D Printing Tolerances] */
// Raw filament diameter used for hinge pins, axles & alignment dowels (mm)
pin_filament_dia = 1.75; // [1.65:0.05:1.85]
// Radial clearance for free-pivoting hinge & wheel bores (mm)
hinge_clearance = 0.22; // [0.15:0.02:0.35]
// Clearance per side for snug press/glue joints (wing spar, gear, stab, dowels) (mm)
fit_clearance = 0.20; // [0.10:0.05:0.35]
// Axial gap between adjacent hinge knuckles (mm)
knuckle_gap = 0.35; // [0.25:0.05:0.50]

/* [Hidden] */
$fn = 36;
eps = 0.05;

// Derived bore diameters (unscaled — always match physical 1.75 mm filament!)
hinge_bore_d = pin_filament_dia + 2 * hinge_clearance; // ~2.19 mm free pivot
snug_pin_d   = pin_filament_dia + 0.18;                // ~1.93 mm snug dowel/press fit

// Master Cessna 152 baseline dimensions at model_scale = 1.0 (~1:33.4 scale)
S = model_scale;

// Aircraft station coordinates (X = aft from cowling nose, Y = starboard/right, Z = up from ground)
L_fuse       = 200 * S;   // Cowling nose (x=0) to rudder hinge line (x=200)
cabin_w      = 31  * S;   // Cabin full width (half-width = 15.5)
cabin_half_w = cabin_w / 2;
ground_z     = 0;         // Bottom of tires rests at Z = 0

// Wheel & gear geometry
main_wheel_d = 15 * S;
main_wheel_w = 4.6;
nose_wheel_d = 13 * S;
nose_wheel_w = 4.2;
main_gear_x  = 96 * S;
main_gear_track = 74 * S; // Center-to-center main wheels
nose_gear_x  = 31 * S;
nose_axle_x  = 24 * S;

// Wing geometry
wingspan     = 304 * S;
half_span    = wingspan / 2;   // 152 mm
wing_root_y  = cabin_half_w;   // Wing starts at cabin side (15.5 mm)
wing_kink_y  = 82 * S;         // End of constant-chord inboard / strut station
wing_le_x    = 68 * S;         // Wing leading edge station
wing_hinge_x = 101.5 * S;      // Straight flap & aileron hinge line!
wing_te_root = 114 * S;        // Root trailing edge (chord = 46 mm)
wing_le_tip  = 78.5 * S;       // Tapered tip LE
wing_te_tip  = 112.0 * S;      // Tapered tip TE (tip chord = 33.5 mm)
wing_z_bot   = 51.0 * S;       // Underside of wing at cabin root
wing_t_root  = 7.6;            // Keep absolute thickness robust for 5 mm hinges
wing_t_tip   = 5.8;
hinge_h      = 5.0;            // Uniform hinge knuckle diameter across all control surfaces
knuckle_r    = hinge_h / 2;    // 2.5 mm
hinge_wall_gap = 0.55;         // Radial gap from hinge axis to opposing wall (> 2.71 mm chamfer radius)

// Wing spar socket & tongue
spar_x0      = 73 * S;
spar_len_x   = 23 * S;
spar_t       = 4.6;
spar_depth   = 9.0 * S;

// Flap & Aileron spanwise stations (positive Y, mirrored for left wing)
flap_y0      = wing_root_y + 4.5 * S;
flap_y1      = wing_kink_y - 3.5 * S;
ail_y0       = wing_kink_y + 2.5 * S;
ail_y1       = half_span - 7.5 * S;

// Horizontal stabilizer & Elevator geometry
hstab_span   = 96 * S;
hstab_half   = hstab_span / 2;
hstab_z_bot  = 35.5 * S;   // Centered cleanly in tailcone with solid ~3.5 mm keel underneath
hstab_le_root = 171 * S;
hstab_le_tip  = 179 * S;
hstab_hinge_x = 194 * S;
hstab_te_root = 207.5 * S;
hstab_te_tip  = 205.5 * S;

// Vertical fin & Rudder geometry
fin_hinge_x  = 200.0 * S;
fin_z_bot    = 42.5 * S;   // Clear above elevator hinge (38.0) and up-deflected elevator
fin_z_top    = 83.5 * S;
rudder_te_bot = 219 * S;
rudder_te_top = 212 * S;

// Nose prop shaft height
prop_z       = 30.5 * S;
prop_dia     = 53 * S;
spinner_len  = 11 * S;
spinner_dia  = 13.5 * S;

// Wing strut endpoints
strut_fuse_x = 81 * S;
strut_fuse_y = cabin_half_w - 0.5;
strut_fuse_z = 19.5 * S;
strut_wing_x = 81 * S;
strut_wing_y = wing_kink_y;
strut_wing_z = wing_z_bot + (strut_wing_y - wing_root_y) * tan(wing_dihedral);


// =====================================================================
// HELPER 2D PROFILES & HINGE PRIMITIVES (Zero-overhang 3DP geometry)
// =====================================================================

// 45-degree printable knuckle cross-section centered at (0, knuckle_r) on Z >= 0.
// Bottom sides chamfer at 45 deg down to Z=0 so max overhang is 45 deg and
// max corner radius is 2.71 mm < (knuckle_r + hinge_wall_gap = 3.05 mm).
function knuckle_profile_2d(r = knuckle_r) =
    let(
        ang_start = -45,
        ang_end   = 225,
        steps     = 20,
        arc_pts   = [
            for (i = [0 : steps])
                let(a = ang_start + (ang_end - ang_start) * i / steps)
                [r * cos(a), r + r * sin(a)]
        ],
        // 45-deg tangent points to Z=0
        x_bot = r * (sqrt(2) - 1) // ~1.036 mm for r=2.5
    )
    concat([[x_bot, 0]], arc_pts, [[-x_bot, 0]]);

// Airfoil upper-surface Z at normalized chord u in [0..1], guaranteed to pass
// cleanly through hinge_h at u_h so knuckles sit flush with the airfoil skin.
function airfoil_top_z(u, t_max, u_h, te_t = 1.4) =
    u <= 0 ? 1.2 :
    u < u_h ? (
        // Smooth cambered top from LE (1.2) peaking at u=0.28 (t_max) down to hinge_h at u_h
        let(
            u_pk = 0.28,
            z_val = u <= u_pk
                ? 1.2 + (t_max - 1.2) * sin(90 * (u / u_pk))
                : hinge_h + (t_max - hinge_h) * pow(cos(90 * (u - u_pk) / (u_h - u_pk)), 1.35)
        )
        z_val
    ) : (
        // Clean linear taper from hinge_h at u_h to te_t at trailing edge u=1
        let(v = min(1, (u - u_h) / max(0.001, 1 - u_h)))
        hinge_h + (te_t - hinge_h) * v
    );

// Full 2D airfoil section in (X, Z) sitting flat on Z = 0, with 45-deg LE lower chamfer.
function airfoil_2d(x_le, x_te, x_h, t_max, te_t = 1.4) =
    let(
        c   = x_te - x_le,
        u_h = (x_h - x_le) / c,
        // Sample upper surface from LE to TE
        us  = [0, 0.03, 0.07, 0.13, 0.20, 0.28, 0.38, 0.50, 0.62, u_h, 0.86, 1.0],
        top_pts = [for (u = us) [x_le + u * c, airfoil_top_z(u, t_max, u_h, te_t)]],
        // Flat bottom with 45-deg LE lower relief (1.2 mm up -> 1.2 mm back)
        bot_pts = [
            [x_te, 0],
            [x_le + 1.2, 0]
        ]
    )
    concat(top_pts, bot_pts);

// Fixed-wing portion of airfoil (from LE up to x_cut) — fixed vertex count for clean skin() lofting!
function fixed_airfoil_2d(x_le, x_te, x_h, x_cut, t_max) =
    let(
        c     = x_te - x_le,
        u_h   = (x_h - x_le) / c,
        u_cut = (x_cut - x_le) / c,
        ts    = [0, 0.04, 0.10, 0.19, 0.30, 0.44, 0.60, 0.78, 1.0],
        top_pts = [for (t = ts) let(u = t * u_cut) [x_le + u * c, airfoil_top_z(u, t_max, u_h)]],
        bot_pts = [[x_cut, 0], [x_le + 1.2, 0]]
    )
    concat(top_pts, bot_pts);

// Symmetric rounded cross-section ring in 3D at longitudinal station X.
// Guarantees vertices on Y=0 (top & bottom) for razor-clean Left/Right splitting!
function fuse_station_ring(x, y_half, z_bot, z_top, r_bot, r_top, n_quad = 8) =
    let(
        h   = z_top - z_bot,
        rb  = min(r_bot, y_half - 0.2, h * 0.45),
        rt  = min(r_top, y_half - 0.2, h * 0.45),
        // Right side (Y >= 0), from top centerline down to bottom centerline
        // Top flat + top-right arc (0 to 90 deg from +Z toward +Y)
        q_tr = [
            for (i = [0 : n_quad])
                let(a = 90 * i / n_quad)
                [x, (y_half - rt) * (i == 0 ? 0 : 1) + rt * sin(a), (z_top - rt) + rt * cos(a)]
        ],
        // Fix i=0 to exact top centerline [x, 0, z_top], then smooth corner from y_half-rt
        tr_pts = concat(
            [[x, 0, z_top]],
            [for (i = [0 : n_quad])
                let(a = 90 * i / n_quad)
                [x, (y_half - rt) + rt * sin(a), (z_top - rt) + rt * cos(a)]]
        ),
        br_pts = concat(
            [for (i = [0 : n_quad])
                let(a = 90 * i / n_quad)
                [x, (y_half - rb) + rb * cos(a), (z_bot + rb) - rb * sin(a)]],
            [[x, 0, z_bot]]
        ),
        right_side = concat(tr_pts, br_pts),
        // Mirror right side (excluding endpoints at Y=0) in reverse for left side (Y < 0)
        left_side = [
            for (i = [len(right_side) - 2 : -1 : 1])
                [x, -right_side[i][1], right_side[i][2]]
        ]
    )
    concat(right_side, left_side);

// Teardrop bore oriented along an axis, with pointed peak pointing +Z (for flat printing)
module teardrop_bore_along_y(x_pos, z_pos, y0, y1, d = hinge_bore_d) {
    translate([x_pos, y0, z_pos])
    rotate([-90, 0, 0])
    linear_extrude(height = y1 - y0)
    // After rotate([-90,0,0]): local +X -> +X, local +Y -> -Z, so rotate 180 puts teardrop peak at +Z!
    rotate(180)
    teardrop2d(d = d, ang = 45, $fn = 24);
}


// =====================================================================
// 1. FUSELAGE (Full solid + Left/Right split with joinery & sockets)
// =====================================================================

module fuselage_outer_body() {
    // 14 Cessna 152 fuselage stations: [x, y_half, z_bot, z_top, r_bot, r_top]
    // Authentic C152 profile: full Lycoming cowling, crisp hood-to-windshield crease,
    // steep swept windshield, boxy high-wing cabin, Omni-Vision rear step-down, solid tailcone!
    stations = [
        [0.0   * S,  7.5 * S, 22.5 * S, 36.5 * S, 3.0 * S, 3.5 * S], // Blunt nose cowl face
        [5.0   * S, 11.2 * S, 19.0 * S, 38.5 * S, 4.0 * S, 4.2 * S], // Cowl nose cheek
        [20.0  * S, 14.0 * S, 16.5 * S, 39.8 * S, 4.2 * S, 4.0 * S], // Mid cowling (flat-ish top hood)
        [45.0  * S, 15.2 * S, 15.5 * S, 40.8 * S, 3.8 * S, 3.2 * S], // Firewall / crisp windshield base!
        [54.0  * S, 15.5 * S, 15.5 * S, 47.0 * S, 3.6 * S, 2.8 * S], // Steep C152 windshield
        [67.5  * S, 15.5 * S, 15.5 * S, 55.0 * S, 3.5 * S, 2.4 * S], // Windshield top / Wing LE
        [86.0  * S, 15.5 * S, 15.5 * S, 56.5 * S, 3.5 * S, 2.2 * S], // Mid cabin under wing
        [108.5 * S, 15.2 * S, 16.0 * S, 54.5 * S, 3.5 * S, 2.5 * S], // Rear cabin top
        [114.5 * S, 14.0 * S, 17.0 * S, 50.0 * S, 3.5 * S, 2.8 * S], // Rear Omni-Vision window slope
        [124.5 * S, 11.8 * S, 19.5 * S, 42.5 * S, 3.5 * S, 3.0 * S], // Iconic C152 rear deck step-down!
        [156.0 * S,  7.6 * S, 25.0 * S, 42.5 * S, 2.8 * S, 2.6 * S], // Mid tailcone
        [184.0 * S,  4.8 * S, 30.0 * S, 43.2 * S, 1.8 * S, 1.8 * S], // Aft tailcone (solid meat under H-stab!)
        [197.5 * S,  2.5 * S, 32.0 * S, 43.2 * S, 1.0 * S, 1.0 * S], // Tailpost (ahead of rudder knuckles)
    ];

    rings = [
        for (st = stations)
            fuse_station_ring(st[0], st[1], st[2], st[3], st[4], st[5], n_quad = 8)
    ];

    union() {
        skin(rings, slices = 0);

        // Cabin center wing-box roof (flush with wing airfoil across |Y| <= cabin_half_w)
        // Gives a seamless, authentic Cessna high-wing roof transition!
        translate([0, -cabin_half_w, wing_z_bot])
        rotate([-90, 0, 0])
        linear_extrude(height = cabin_w)
        scale([1, -1])
        polygon(airfoil_2d(wing_le_x, wing_te_root, wing_hinge_x, wing_t_root));

        // Vertical Stabilizer (Swept Cessna 152 fin with dorsal fillet)
        vertical_fin_solid();
    }
}

module vertical_fin_solid() {
    // Classic Cessna 152 dorsal fillet + 37-deg swept vertical stabilizer!
    // Built as a clean symmetric tapered loft in Y (widest at Y=0 -> zero overhang when printed flat!)
    // Rear edge stops at fin_hinge_x - knuckle_r - hinge_wall_gap so rudder knuckles clear cleanly.
    x_fin_rear = fin_hinge_x - knuckle_r - hinge_wall_gap;
    fin_half_t = hinge_h / 2; // 2.5 mm per side (5.0 mm total thickness)

    // Side silhouette polygon at centerline Y=0 (X, Z)
    fin_poly_center = [
        [146 * S, 40.0 * S], // Dorsal fillet start on tailcone
        [163 * S, 45.5 * S], // Dorsal fillet knee
        [190 * S, fin_z_top],// Fin tip LE (swept back)
        [x_fin_rear, fin_z_top],
        [x_fin_rear, fin_z_bot - 2 * S],
        [182 * S, 36.0 * S],
        [146 * S, 37.0 * S]
    ];

    // Slightly inset outer face polygon at |Y| = fin_half_t for crisp aerodynamic LE taper
    // (Every point strictly inside fin_poly_center -> zero overhang on print bed!)
    fin_poly_outer = [
        [152 * S, 40.5 * S],
        [167 * S, 45.8 * S],
        [192.5 * S, fin_z_top - 1.2],
        [x_fin_rear, fin_z_top - 0.8],
        [x_fin_rear, fin_z_bot - 1.5 * S],
        [182 * S, 37.5 * S],
        [152 * S, 38.0 * S]
    ];

    // Build symmetric left & right fin halves via skin across Y
    r_left  = [for (p = fin_poly_outer)  [p[0], -fin_half_t, p[1]]];
    r_mid   = [for (p = fin_poly_center) [p[0],  0,          p[1]]];
    r_right = [for (p = fin_poly_outer)  [p[0],  fin_half_t, p[1]]];

    union() {
        skin([r_left, r_mid, r_right], slices = 0);

        // Alternating rudder hinge knuckles on the vertical fin trailing edge!
        // Rudder spans fin_z_bot .. fin_z_top (~41.5 mm). Divide into 5 segments:
        // Fin owns segments 0, 2, 4 (bottom, middle, top); Rudder owns segments 1, 3!
        fin_rudder_knuckles(is_fin = true);
    }
}

// Shared rudder hinge knuckle layout along Z from fin_z_bot to fin_z_top
function rudder_seg_z(i) =
    fin_z_bot + (fin_z_top - fin_z_bot) * i / 5;

module fin_rudder_knuckles(is_fin = true) {
    // 5 vertical hinge segments: Fin = [0, 2, 4], Rudder = [1, 3]
    segs = is_fin ? [0, 2, 4] : [1, 3];
    for (idx = segs) {
        z0 = rudder_seg_z(idx) + (idx == 0 ? 0 : knuckle_gap / 2);
        z1 = rudder_seg_z(idx + 1) - (idx == 4 ? 0 : knuckle_gap / 2);
        // Cylindrical knuckle centered on fin_hinge_x, Y=0, with bridge web back into fin/rudder
        translate([fin_hinge_x, 0, z0])
        linear_extrude(height = z1 - z0)
        hull() {
            circle(r = knuckle_r, $fn = 24);
            if (is_fin) {
                translate([-(knuckle_r + hinge_wall_gap + 1.5), 0])
                square([2.0, hinge_h - 0.6], center = true);
            } else {
                translate([(knuckle_r + hinge_wall_gap + 1.5), 0])
                square([2.0, hinge_h - 0.6], center = true);
            }
        }
    }
}

// Recessed cabin windows & nose intakes (subtle 0.9 mm recessed features, zero overhangs!)
module fuselage_recessed_details() {
    // Side cabin windows (left & right, crisp 1.3 mm recess into cabin walls)
    for (side = [-1, 1]) {
        mirror([0, side < 0 ? 1 : 0, 0]) {
            // Front door window
            translate([0, cabin_half_w - 1.3, 0])
            rotate([-90, 0, 0])
            linear_extrude(height = 4.0)
            scale([1, -1])
            polygon([
                [61 * S, 39.5 * S],
                [68 * S, 48.8 * S],
                [91 * S, 48.8 * S],
                [91 * S, 39.5 * S]
            ]);

            // Rear cabin window (aft of door pillar)
            translate([0, cabin_half_w - 1.3, 0])
            rotate([-90, 0, 0])
            linear_extrude(height = 4.0)
            scale([1, -1])
            polygon([
                [94.5 * S, 39.5 * S],
                [94.5 * S, 48.8 * S],
                [108.5 * S, 48.2 * S],
                [116.5 * S, 41.5 * S]
            ]);
        }
    }

    // Windshield recess with 45-deg self-supporting beveled edges (zero downward ceiling on print bed!)
    for (side = [-1, 1]) {
        mirror([0, side < 0 ? 1 : 0, 0])
        translate([56.5 * S, -0.5, 48.0 * S])
        rotate([0, 32, 0])
        rotate([-90, 0, 0])
        // Local +Z points outward along +Y (+Z_bed on print bed).
        // Taper the outer 1.6 mm of the cutout depth down to 0 thickness at 45 deg!
        union() {
            prismoid(size1 = [19.5 * S, 2.4], size2 = [19.5 * S, 2.4], h = (cabin_w - 8.4 * S) / 2 + 0.5, anchor = BOTTOM);
            translate([0, 0, (cabin_w - 8.4 * S) / 2 + 0.5])
            prismoid(size1 = [19.5 * S, 2.4], size2 = [16.5 * S, 0.02], h = 1.6 * S, anchor = BOTTOM);
        }
    }

    // Rear Omni-Vision wrap-around window recess with 45-deg self-supporting bezel!
    for (side = [-1, 1]) {
        mirror([0, side < 0 ? 1 : 0, 0])
        translate([117.5 * S, -0.5, 47.0 * S])
        rotate([0, -37, 0])
        rotate([-90, 0, 0])
        union() {
            prismoid(size1 = [14.5 * S, 2.2], size2 = [14.5 * S, 2.2], h = (cabin_w - 11.4 * S) / 2 + 0.5, anchor = BOTTOM);
            translate([0, 0, (cabin_w - 11.4 * S) / 2 + 0.5])
            prismoid(size1 = [14.5 * S, 2.2], size2 = [12.0 * S, 0.02], h = 1.5 * S, anchor = BOTTOM);
        }
    }

    // Twin Cessna nose cowling cooling air intakes flanking the spinner
    for (side = [-1, 1]) {
        translate([-1.0, side * 4.2 * S, 31.0 * S])
        rotate([0, 90, 0])
        linear_extrude(height = 2.6)
        scale([1.0, 0.75])
        circle(d = 4.0 * S, $fn = 20);
    }
}

// All internal pockets, through-slots, and alignment pin holes subtracted from the fuselage
module fuselage_sockets_and_bores(side = 1) {
    // side = +1 (Right / Starboard half, Y >= 0), side = -1 (Left / Port half, Y <= 0)
    // Remember: when printed flat on Y=0, +Y (right half) or -Y (left half) points +Z on the bed!

    // 1. Wing spar socket on outer cabin roof (opens straight UP on print bed -> ZERO overhang!)
    mirror([0, side < 0 ? 1 : 0, 0])
    translate([0, cabin_half_w, wing_z_bot])
    rotate([wing_dihedral, 0, 0])
    translate([spar_x0 - fit_clearance, -spar_depth, -fit_clearance])
    cube([spar_len_x + 2 * fit_clearance, spar_depth + 4.0, spar_t + 2 * fit_clearance]);

    // 2. Wing strut lower socket on cabin lower side (opens straight UP on print bed -> ZERO overhang!)
    mirror([0, side < 0 ? 1 : 0, 0])
    translate([strut_fuse_x, cabin_half_w - 1.5, strut_fuse_z])
    cuboid([3.6 + 2 * fit_clearance, 6.0, 3.0 + 2 * fit_clearance]);

    // 3. Horizontal stabilizer through-slot in tailcone (vertical through-hole on print bed -> ZERO overhang!)
    translate([
        hstab_le_root - 0.5 - fit_clearance,
        -20,
        hstab_z_bot - fit_clearance
    ])
    cube([
        (hstab_hinge_x - knuckle_r - hinge_wall_gap) - hstab_le_root + 1.0 + 2 * fit_clearance,
        40,
        hinge_h + 2 * fit_clearance
    ]);

    // 4. Main landing gear belly slot (open transverse slot through belly -> ZERO overhang!)
    translate([
        main_gear_x - (4.2 / 2 + fit_clearance),
        -20,
        10.0 * S
    ])
    cube([4.2 + 2 * fit_clearance, 40, 11.5 * S]);

    // 5. Nose gear strut pocket on Y=0 split plane (small 5.2 x 6.5 mm pocket, bridges easily!)
    translate([
        nose_gear_x - (4.4 / 2 + fit_clearance),
        -(3.6 / 2 + fit_clearance),
        12.0 * S
    ])
    cube([4.4 + 2 * fit_clearance, 3.6 + 2 * fit_clearance, 9.5 * S]);

    // 6. Propeller shaft bore along Y=0 at nose (45-deg teardrop peak pointing outward into +Z_bed!)
    // After rotate([0, 90, 0]): local +Y stays +Y! So rotate(0) for side=+1 and rotate(180) for side=-1!
    translate([-2.0, 0, prop_z])
    rotate([0, 90, 0])
    linear_extrude(height = 16.0)
    rotate(side > 0 ? 0 : 180)
    teardrop2d(d = hinge_bore_d, ang = 45, $fn = 24);

    // 7. Rudder hinge bore along vertical fin trailing edge at Y=0 (45-deg teardrop peak pointing into +Z_bed!)
    translate([fin_hinge_x, 0, fin_z_bot - 3])
    linear_extrude(height = fin_z_top - fin_z_bot + 6)
    rotate(side > 0 ? 0 : 180)
    teardrop2d(d = hinge_bore_d, ang = 45, $fn = 24);

    // 8. Five 1.75 mm filament alignment dowel holes perpendicular to Y=0 split plane!
    // Vertical on print bed -> 100% round, zero overhang!
    dowel_pts = [
        [24 * S, 33.5 * S],
        [24 * S, 23.0 * S],
        [86 * S, 46.5 * S],
        [110 * S, 24.0 * S],
        [162 * S, 36.0 * S]
    ];
    for (pt = dowel_pts) {
        translate([pt[0], side > 0 ? -0.5 : -6.5, pt[1]])
        rotate([-90, 0, 0])
        cylinder(d = snug_pin_d, h = 7.0, $fn = 20);
    }
}

module fuselage_half(side = 1) {
    // side = +1 -> Right (Starboard, Y >= 0)
    // side = -1 -> Left  (Port,      Y <= 0)
    difference() {
        intersection() {
            fuselage_outer_body();
            // Keep strictly half-space on requested side of Y = 0
            translate([-20, side > 0 ? 0 : -100, -10])
            cube([260 * S, 100, 120 * S]);
        }
        fuselage_recessed_details();
        fuselage_sockets_and_bores(side = side);
    }
}


// =====================================================================
// 2. HIGH WING, WORKING FLAPS & WORKING AILERONS
// =====================================================================

// Compute wing leading edge & trailing edge X at spanwise station y >= wing_root_y
function wing_le_at(y) =
    y <= wing_kink_y ? wing_le_x
    : wing_le_x + (wing_le_tip - wing_le_x) * (y - wing_kink_y) / (half_span - wing_kink_y);

function wing_te_at(y) =
    y <= wing_kink_y ? wing_te_root
    : wing_te_root + (wing_te_tip - wing_te_root) * (y - wing_kink_y) / (half_span - wing_kink_y);

function wing_t_at(y) =
    y <= wing_kink_y ? wing_t_root
    : wing_t_root + (wing_t_tip - wing_t_root) * (y - wing_kink_y) / (half_span - wing_kink_y);

// Helper to build a lofted airfoil span segment between y0 and y1 (in local wing frame: Z=0 flat bottom!)
module wing_loft_segment(y0, y1, full_chord = true) {
    x_cut = wing_hinge_x - knuckle_r - hinge_wall_gap;
    p0_2d = full_chord
        ? airfoil_2d(wing_le_at(y0), wing_te_at(y0), wing_hinge_x, wing_t_at(y0))
        : fixed_airfoil_2d(wing_le_at(y0), wing_te_at(y0), wing_hinge_x, x_cut, wing_t_at(y0));
    p1_2d = full_chord
        ? airfoil_2d(wing_le_at(y1), wing_te_at(y1), wing_hinge_x, wing_t_at(y1))
        : fixed_airfoil_2d(wing_le_at(y1), wing_te_at(y1), wing_hinge_x, x_cut, wing_t_at(y1));

    r0 = [for (p = p0_2d) [p[0], y0, p[1]]];
    r1 = [for (p = p1_2d) [p[0], y1, p[1]]];
    skin([r0, r1], slices = 0);
}

// Alternating knuckle segment along Y at x = wing_hinge_x (flat-bottom printable knuckle!)
module wing_knuckle_bar(y0, y1, bridge_x) {
    translate([wing_hinge_x, y0, 0])
    rotate([-90, 0, 0])
    linear_extrude(height = y1 - y0)
    scale([1, -1])
    hull() {
        polygon(knuckle_profile_2d(knuckle_r));
        translate([bridge_x - wing_hinge_x, 0])
        polygon([[0, 0], [0, hinge_h], [bridge_x > wing_hinge_x ? 1.5 : -1.5, hinge_h], [bridge_x > wing_hinge_x ? 1.5 : -1.5, 0]]);
    }
}

// Shared knuckle division helper for any span [y_start, y_end] into N equal segments
function span_seg_y(y_start, y_end, n_segs, i) =
    y_start + (y_end - y_start) * i / n_segs;

// Right Wing (built in local wing coordinates: Y from wing_root_y to half_span, Z=0 flat bottom!)
// Mirror across Y for Left Wing!
module right_wing_local() {
    x_fixed_end = wing_hinge_x - knuckle_r - hinge_wall_gap;

    difference() {
        union() {
            // A. Root full-chord rib (wing_root_y .. flap_y0 - knuckle_gap/2)
            wing_loft_segment(wing_root_y, flap_y0 - knuckle_gap / 2, full_chord = true);

            // B. Fixed wing ahead of flap (flap_y0 .. flap_y1)
            wing_loft_segment(flap_y0 - knuckle_gap / 2 - 0.2, flap_y1 + knuckle_gap / 2 + 0.2, full_chord = false);

            // C. Mid-wing full-chord rib separating flap and aileron (flap_y1 .. ail_y0)
            wing_loft_segment(flap_y1 + knuckle_gap / 2, wing_kink_y, full_chord = true);
            wing_loft_segment(wing_kink_y, ail_y0 - knuckle_gap / 2, full_chord = true);

            // D. Fixed wing ahead of aileron (ail_y0 .. ail_y1)
            wing_loft_segment(ail_y0 - knuckle_gap / 2 - 0.2, ail_y1 + knuckle_gap / 2 + 0.2, full_chord = false);

            // E. Wingtip full-chord cap with smooth rounded tip taper (ail_y1 .. half_span)
            wing_loft_segment(ail_y1 + knuckle_gap / 2, half_span - 3.5 * S, full_chord = true);
            // Rounded wingtip cap (lofting down to slightly narrower tip profile, flat on Z=0)
            let(
                y_a = half_span - 3.5 * S,
                y_b = half_span,
                p_a = airfoil_2d(wing_le_at(y_a), wing_te_at(y_a), wing_hinge_x, wing_t_at(y_a)),
                p_b = airfoil_2d(wing_le_at(y_b) + 3.0 * S, wing_te_at(y_b) - 2.5 * S, wing_hinge_x, 3.4, te_t = 1.2)
            )
            skin(
                [[for (p = p_a) [p[0], y_a, p[1]]], [for (p = p_b) [p[0], y_b, p[1]]]],
                slices = 0
            );

            // F. Wing hinge knuckles inside flap bay (5 segments: wing owns 1, 3; flap owns 0, 2, 4)
            for (i = [1, 3]) {
                ya = span_seg_y(flap_y0, flap_y1, 5, i) + knuckle_gap / 2;
                yb = span_seg_y(flap_y0, flap_y1, 5, i + 1) - knuckle_gap / 2;
                wing_knuckle_bar(ya, yb, x_fixed_end - 0.5);
            }

            // G. Wing hinge knuckles inside aileron bay (5 segments: wing owns 1, 3; aileron owns 0, 2, 4)
            for (i = [1, 3]) {
                ya = span_seg_y(ail_y0, ail_y1, 5, i) + knuckle_gap / 2;
                yb = span_seg_y(ail_y0, ail_y1, 5, i + 1) - knuckle_gap / 2;
                wing_knuckle_bar(ya, yb, x_fixed_end - 0.5);
            }

            // H. Integral Wing Root Spar Tongue (rests flat on Z=0 -> ZERO overhang!)
            // Slides cleanly into the fuselage cabin roof socket!
            translate([spar_x0, wing_root_y - spar_depth + 0.4, 0])
            linear_extrude(height = spar_t)
            polygon([
                [0.6, 0],
                [spar_len_x - 0.6, 0],
                [spar_len_x, 1.0],
                [spar_len_x, spar_depth + 1.0],
                [0, spar_depth + 1.0],
                [0, 1.0]
            ]);
        }

        // 1. Continuous 45-deg teardrop hinge bore from wing root all the way into wingtip cap!
        // One single 1.75 mm filament pin inserted from the root captures BOTH flap and aileron!
        teardrop_bore_along_y(wing_hinge_x, knuckle_r, wing_root_y - 1.0, half_span - 3.5 * S, d = hinge_bore_d);

        // 2. Small wing-strut mounting socket on underside at wing_kink_y (3.8 x 3.2 mm -> bridges effortlessly!)
        translate([strut_wing_x, wing_kink_y, 1.1])
        cuboid([3.6 + 2 * fit_clearance, 3.0 + 2 * fit_clearance, 2.6]);
    }
}

// Right Flap (in local wing coordinates, Z=0 flat bottom!)
module right_flap_local() {
    x_cs_start = wing_hinge_x + knuckle_r + hinge_wall_gap;
    y0 = flap_y0 + knuckle_gap / 2;
    y1 = flap_y1 - knuckle_gap / 2;

    difference() {
        union() {
            // Trailing wedge body of flap (flat on Z=0, tapering from hinge_h to 1.4 mm at TE)
            translate([0, y0, 0])
            rotate([-90, 0, 0])
            linear_extrude(height = y1 - y0)
            scale([1, -1])
            polygon([
                [x_cs_start, 0],
                [wing_te_root, 0],
                [wing_te_root, 1.4],
                [x_cs_start, airfoil_top_z((x_cs_start - wing_le_x)/(wing_te_root - wing_le_x), wing_t_root, (wing_hinge_x - wing_le_x)/(wing_te_root - wing_le_x))]
            ]);

            // Flap hinge knuckles (segments 0, 2, 4)
            for (i = [0, 2, 4]) {
                ya = span_seg_y(flap_y0, flap_y1, 5, i) + knuckle_gap / 2;
                yb = span_seg_y(flap_y0, flap_y1, 5, i + 1) - knuckle_gap / 2;
                wing_knuckle_bar(ya, yb, x_cs_start + 0.5);
            }
        }
        teardrop_bore_along_y(wing_hinge_x, knuckle_r, flap_y0 - 2, flap_y1 + 2, d = hinge_bore_d);
    }
}

// Right Aileron (in local wing coordinates, Z=0 flat bottom!)
module right_aileron_local() {
    x_cs_start = wing_hinge_x + knuckle_r + hinge_wall_gap;
    y0 = ail_y0 + knuckle_gap / 2;
    y1 = ail_y1 - knuckle_gap / 2;

    // Lofted trailing wedge matching the slight outboard wing taper!
    z_top_0 = airfoil_top_z((x_cs_start - wing_le_at(y0))/(wing_te_at(y0) - wing_le_at(y0)), wing_t_at(y0), (wing_hinge_x - wing_le_at(y0))/(wing_te_at(y0) - wing_le_at(y0)));
    z_top_1 = airfoil_top_z((x_cs_start - wing_le_at(y1))/(wing_te_at(y1) - wing_le_at(y1)), wing_t_at(y1), (wing_hinge_x - wing_le_at(y1))/(wing_te_at(y1) - wing_le_at(y1)));

    r0 = [[x_cs_start, y0, 0], [wing_te_at(y0), y0, 0], [wing_te_at(y0), y0, 1.4], [x_cs_start, y0, z_top_0]];
    r1 = [[x_cs_start, y1, 0], [wing_te_at(y1), y1, 0], [wing_te_at(y1), y1, 1.4], [x_cs_start, y1, z_top_1]];

    difference() {
        union() {
            skin([r0, r1], slices = 0);
            // Aileron hinge knuckles (segments 0, 2, 4)
            for (i = [0, 2, 4]) {
                ya = span_seg_y(ail_y0, ail_y1, 5, i) + knuckle_gap / 2;
                yb = span_seg_y(ail_y0, ail_y1, 5, i + 1) - knuckle_gap / 2;
                wing_knuckle_bar(ya, yb, x_cs_start + 0.5);
            }
        }
        teardrop_bore_along_y(wing_hinge_x, knuckle_r, ail_y0 - 2, ail_y1 + 2, d = hinge_bore_d);
    }
}


// =====================================================================
// 3. HORIZONTAL STABILIZER, WORKING ELEVATOR & WORKING RUDDER
// =====================================================================

function hstab_le_at(ay) =
    hstab_le_root + (hstab_le_tip - hstab_le_root) * (ay / hstab_half);

function hstab_te_at(ay) =
    hstab_te_root + (hstab_te_tip - hstab_te_root) * (ay / hstab_half);

module hstab_knuckle_bar(y0, y1, bridge_x) {
    translate([hstab_hinge_x, y0, 0])
    rotate([-90, 0, 0])
    linear_extrude(height = y1 - y0)
    scale([1, -1])
    hull() {
        polygon(knuckle_profile_2d(knuckle_r));
        translate([bridge_x - hstab_hinge_x, 0])
        polygon([[0, 0], [0, hinge_h], [bridge_x > hstab_hinge_x ? 1.5 : -1.5, hinge_h], [bridge_x > hstab_hinge_x ? 1.5 : -1.5, 0]]);
    }
}

// One-piece Horizontal Stabilizer (Z=0 flat bottom! Slides through fuselage tailcone!)
module horizontal_stabilizer_local() {
    x_fixed_end = hstab_hinge_x - knuckle_r - hinge_wall_gap;
    // Left half (-hstab_half .. 0) + Right half (0 .. +hstab_half)
    p_tip_l  = fixed_airfoil_2d(hstab_le_tip, hstab_te_tip, hstab_hinge_x, x_fixed_end, hinge_h + 0.2);
    p_root   = fixed_airfoil_2d(hstab_le_root, hstab_te_root, hstab_hinge_x, x_fixed_end, hinge_h + 0.2);
    p_tip_r  = p_tip_l;

    // Rounded tips at ±hstab_half
    p_cap_end = fixed_airfoil_2d(hstab_le_tip + 2.5, hstab_te_tip, hstab_hinge_x, x_fixed_end, 3.6);

    difference() {
        union() {
            skin([
                [for (p = p_cap_end) [p[0], -hstab_half, p[1]]],
                [for (p = p_tip_l)   [p[0], -(hstab_half - 2.5), p[1]]],
                [for (p = p_root)    [p[0],  0, p[1]]],
                [for (p = p_tip_r)   [p[0],  (hstab_half - 2.5), p[1]]],
                [for (p = p_cap_end) [p[0],  hstab_half, p[1]]]
            ], slices = 0);

            // H-Stab knuckles: outer tips + mid knuckles (leaves center & inner-mid for Elevator!)
            // Symmetric layout on each side of Y=0:
            // Center fuselage zone: [-4.5, +4.5] (clear inside tailcone)
            // Elevator owns: [-18, -6], [-41, -29], [6, 18], [29, 41] + center torque bridge?
            // Actually: H-Stab owns outer tip knuckles [41.5..46.5], mid knuckles [18.5..28.5], and center tailcone zone [-5.5..+5.5]
            // WAIT: to tie Left and Right Elevators together as ONE piece, Elevator owns the CENTER knuckle [-5.5..+5.5]!!
            // Let's verify: tailcone bottom at hstab_hinge_x (194 mm) is ~33 mm, fin starts at 40.5 mm —
            // the tailcone is only 5.0 mm wide at x=194, so Elevator center bridge sits cleanly right behind the tailcone!
            for (s = [-1, 1]) {
                // Inner stab knuckle: [6.5 .. 16.5]
                hstab_knuckle_bar(min(s * 6.5 * S, s * 16.5 * S), max(s * 6.5 * S, s * 16.5 * S), x_fixed_end - 0.4);
                // Outer stab knuckle: [34.5 .. 45.5]
                hstab_knuckle_bar(min(s * 34.5 * S, s * 45.5 * S), max(s * 34.5 * S, s * 45.5 * S), x_fixed_end - 0.4);
            }
        }
        teardrop_bore_along_y(hstab_hinge_x, knuckle_r, -hstab_half - 2, hstab_half + 2, d = hinge_bore_d);
    }
}

// One-piece Working Elevator with iconic Cessna 152 center V-cutout for rudder swing! (Z=0 flat bottom!)
module elevator_local() {
    x_cs_start = hstab_hinge_x + knuckle_r + hinge_wall_gap;
    y_notch_in  = 5.5 * S;   // Inner cutout width near hinge
    y_notch_out = 10.5 * S;  // Wide V-cutout at trailing edge for ±35 deg rudder clearance!
    y_outer     = hstab_half - 2.5;

    difference() {
        union() {
            // Left and Right elevator blades
            for (s = [-1, 1]) {
                // Build blade on +Y then mirror if s < 0
                mirror([0, s < 0 ? 1 : 0, 0]) {
                    // Skin from inner V-notch edge to outer tip
                    // Inner edge tapers diagonally from (x_cs_start, y_notch_in) to (hstab_te_root, y_notch_out)
                    r_in  = [
                        [x_cs_start,    y_notch_in,  0],
                        [hstab_te_root, y_notch_out, 0],
                        [hstab_te_root, y_notch_out, 1.4],
                        [x_cs_start,    y_notch_in,  hinge_h - 0.4]
                    ];
                    r_out = [
                        [x_cs_start,   y_outer, 0],
                        [hstab_te_tip, y_outer, 0],
                        [hstab_te_tip, y_outer, 1.4],
                        [x_cs_start,   y_outer, hinge_h - 0.4]
                    ];
                    skin([r_in, r_out], slices = 0);

                    // Main elevator knuckle on each side: [16.5 + gap .. 34.5 - gap]
                    hstab_knuckle_bar(16.5 * S + knuckle_gap / 2, 34.5 * S - knuckle_gap / 2, x_cs_start + 0.5);
                }
            }

            // Center connecting torque knuckle spanning [-6.5+gap .. +6.5-gap], tying Left & Right
            // elevator blades into ONE rigid piece while clearing the rudder completely!
            translate([hstab_hinge_x, -(6.5 * S - knuckle_gap / 2), 0])
            rotate([-90, 0, 0])
            linear_extrude(height = 2 * (6.5 * S - knuckle_gap / 2))
            scale([1, -1])
            polygon(knuckle_profile_2d(knuckle_r));

            // Small rear gussets connecting center knuckle into left & right elevator blades
            for (s = [-1, 1]) {
                mirror([0, s < 0 ? 1 : 0, 0])
                translate([x_cs_start - 0.8, 4.2 * S, 0])
                cube([3.2, 3.0 * S, hinge_h - 0.5]);
            }
        }
        teardrop_bore_along_y(hstab_hinge_x, knuckle_r, -hstab_half - 2, hstab_half + 2, d = hinge_bore_d);
    }
}

// Working Rudder (classic Cessna 152 swept trailing edge! Printed flat on its side!)
// Defined in aircraft coordinates (centered on Y=0, Z from fin_z_bot to fin_z_top)
module rudder_aircraft() {
    x_r_start = fin_hinge_x + knuckle_r + hinge_wall_gap;
    half_t = hinge_h / 2;

    // Rudder trailing fin body: flat side on Y=-half_t (becomes Z=0 on print bed!),
    // slightly tapered toward trailing edge (from 5.0 mm at leading edge to 1.6 mm at TE)
    // Wait: to keep ZERO overhangs when laid flat on Y = -half_t, make the Y = -half_t side
    // flush/flat and taper the upper (+Y) side, OR symmetric taper with 45-deg max slope!
    // Check slope of symmetric taper over 14 mm chord from 2.5 mm to 0.8 mm:
    // drop = 1.7 mm over 14 mm -> angle = atan(1.7/14) = 6.9 deg from horizontal (83 deg overhang if facing down!!).
    // CATCH! Good thing we checked that!
    // If laid flat on one side, keeping that side FLAT on Z=0 and tapering ONLY the top face gives
    // ZERO overhangs! Wait — OR keeping uniform 4.6 mm thickness with chamfered trailing edge?
    // Even better: taper symmetrically ONLY along the last 2.0 mm at 45 deg (so bottom bevel is 45 deg,
    // zero >45 deg overhang, and rudder stays symmetrical left-to-right!).
    rud_pts_full = [
        [x_r_start,     fin_z_bot],
        [rudder_te_bot, fin_z_bot + 1.5],
        [rudder_te_top, fin_z_top - 1.5],
        [x_r_start,     fin_z_top]
    ];
    rud_pts_inset = [
        [x_r_start,           fin_z_bot + 1.2],
        [rudder_te_bot - 1.6, fin_z_bot + 2.5],
        [rudder_te_top - 1.6, fin_z_top - 2.5],
        [x_r_start,           fin_z_top - 1.2]
    ];

    difference() {
        union() {
            // Symmetric chamfered rudder blade (max edge bevel 45 deg -> ZERO >45 deg overhangs!)
            skin([
                [for (p = rud_pts_inset) [p[0], -half_t,       p[1]]],
                [for (p = rud_pts_full)  [p[0], -half_t + 1.2, p[1]]],
                [for (p = rud_pts_full)  [p[0],  half_t - 1.2, p[1]]],
                [for (p = rud_pts_inset) [p[0],  half_t,       p[1]]]
            ], slices = 0);

            // Rudder hinge knuckles (segments 1, 3) with 45-deg printable flat side on Y=-half_t
            for (idx = [1, 3]) {
                z0 = rudder_seg_z(idx) + knuckle_gap / 2;
                z1 = rudder_seg_z(idx + 1) - knuckle_gap / 2;
                translate([fin_hinge_x, -half_t, z0])
                linear_extrude(height = z1 - z0)
                hull() {
                    // Use 45-deg printable knuckle profile with flat base at Y = -half_t!
                    polygon([for (p = knuckle_profile_2d(knuckle_r)) [p[0], p[1]]]);
                    translate([knuckle_r + hinge_wall_gap + 0.5, 0.4])
                    square([2.0, hinge_h - 0.8]);
                }
            }
        }
        // Teardrop hinge bore oriented with peak pointing +Y (which becomes +Z on the print bed!)
        translate([fin_hinge_x, 0, fin_z_bot - 2])
        linear_extrude(height = fin_z_top - fin_z_bot + 4)
        teardrop2d(d = hinge_bore_d, ang = 45, $fn = 24);
    }
}


// =====================================================================
// 4. TRICYCLE LANDING GEAR, ROLLING WHEELS, WING STRUTS & PROPELLER
// =====================================================================

// 1-piece Swept Main Landing Gear Arch (lies in Y-Z plane, prints flat on X face -> Z=0!)
module main_landing_gear_local() {
    // Local frame: X = width across track (becomes aircraft Y), Y = height (becomes aircraft Z), Z = thickness (4.2 mm)
    gear_t = 4.2;
    half_tr = main_gear_track / 2 - main_wheel_w / 2 - 0.6; // Hugs inner face of main wheels cleanly!
    axle_z  = main_wheel_d / 2;                            // 7.5 mm above ground
    top_z   = 20.5 * S;                                    // Sits inside fuselage belly slot!

    // Outer & inner polygon of swept spring-steel Cessna main gear arch
    leg_w = 4.6;
    outer_pts = [
        [-half_tr, axle_z - 2.3],
        [-half_tr - 1.2, axle_z + 2.5],
        [-13 * S, top_z],
        [ 13 * S, top_z],
        [ half_tr + 1.2, axle_z + 2.5],
        [ half_tr, axle_z - 2.3],
        [ half_tr - leg_w, axle_z - 2.3],
        [ 10.5 * S, top_z - leg_w],
        [-10.5 * S, top_z - leg_w],
        [-half_tr + leg_w, axle_z - 2.3]
    ];

    difference() {
        linear_extrude(height = gear_t)
        polygon(outer_pts);

        // Teardrop axle bores through both bottom leg tips for 1.75 mm filament wheel axles!
        // Runs along local X (aircraft Y), peak pointing +Z (up on print bed -> ZERO overhang!)
        for (s = [-1, 1]) {
            translate([s * (half_tr - leg_w - 1.0), axle_z, gear_t / 2])
            rotate([0, s * 90, 0])
            linear_extrude(height = leg_w + 4.0)
            rotate(s > 0 ? 90 : -90)
            teardrop2d(d = snug_pin_d, ang = 45, $fn = 20);
        }
    }
}

// Single-sided Cessna 152 Nose Gear Strut (lies in X-Z plane, prints flat on Y face -> Z=0!)
module nose_landing_gear_local() {
    // Local frame: X = aircraft X, Y = aircraft Z, Z = thickness (3.6 mm)
    strut_t = 3.6;
    axle_z  = nose_wheel_d / 2; // 6.5 mm above ground

    difference() {
        linear_extrude(height = strut_t)
        polygon([
            [nose_gear_x - 2.2, 20.5 * S],  // Upper mounting tab inside fuselage pocket
            [nose_gear_x + 2.2, 20.5 * S],
            [nose_gear_x + 2.5, 14.0 * S],
            [nose_axle_x + 2.6, axle_z - 2.2],
            [nose_axle_x - 2.6, axle_z - 2.2],
            [nose_axle_x - 2.6, axle_z + 2.4],
            [nose_gear_x - 2.5, 14.5 * S]
        ]);

        // Vertical axle bore (prints straight along Z -> perfectly round, zero overhang!)
        translate([nose_axle_x, axle_z, -1])
        cylinder(d = snug_pin_d, h = strut_t + 2, $fn = 20);
    }
}

// Rolling Tire/Wheel (prints flat on one side at Z=0, chamfered edges for realistic tire profile!)
module wheel_part(dia = main_wheel_d, width = main_wheel_w) {
    difference() {
        union() {
            // Chamfered tire body (45-deg bottom & top chamfers -> zero overhang!)
            cyl(d = dia, h = width, chamfer = 1.0, anchor = BOTTOM, $fn = 32);
        }
        // Recessed hubcap rings on top face (aesthetic rim detail!)
        translate([0, 0, width - 0.6])
        difference() {
            cylinder(d = dia * 0.56, h = 1.2, $fn = 24);
            cylinder(d = dia * 0.36, h = 1.4, $fn = 24);
        }
        // Free-rolling axle bore for 1.75 mm filament!
        translate([0, 0, -1])
        cylinder(d = hinge_bore_d, h = width + 2, $fn = 24);
    }
}

// Wing Strut (flat streamlined bar, prints flat on Z=0!)
// Computed automatically from strut_fuse and strut_wing coordinates so it ALWAYS fits!
module wing_strut_local() {
    dy = strut_wing_y - strut_fuse_y;
    dz = strut_wing_z - strut_fuse_z;
    L  = sqrt(dy * dy + dz * dz);
    ang = atan2(dz, dy);

    // Local frame: X along strut (0..L), Y = chordwise width (3.4 mm), Z = thickness (2.7 mm)
    w_bar = 3.4;
    t_bar = 2.7;
    linear_extrude(height = t_bar)
    polygon([
        [-3.0, -w_bar / 2 + 0.3], // Fuselage socket tab
        [ 0.0, -w_bar / 2],
        [ L,   -w_bar / 2],
        [ L + 2.8, -w_bar / 2 + 0.3], // Wing socket tab
        [ L + 2.8,  w_bar / 2 - 0.3],
        [ L,    w_bar / 2],
        [ 0.0,  w_bar / 2],
        [-3.0,  w_bar / 2 - 0.3]
    ]);
}

// 2-Blade McCauley-style Cessna Propeller (prints flat on Z=0!)
module propeller_local() {
    hub_d = 9.0;
    hub_h = 4.2;
    r_tip = prop_dia / 2;

    difference() {
        union() {
            // Central hub
            cyl(d = hub_d, h = hub_h, chamfer2 = 0.6, anchor = BOTTOM, $fn = 28);

            // Two sculpted symmetric blades with slight aerodynamic upper bevel
            for (a = [0, 180]) {
                rotate([0, 0, a])
                hull() {
                    translate([3.5, 0, 0])
                    linear_extrude(height = 2.6)
                    scale([1, 0.7]) circle(d = 5.5, $fn = 16);

                    translate([r_tip * 0.65, 0, 0])
                    linear_extrude(height = 2.0)
                    scale([1, 0.55]) circle(d = 9.2, $fn = 20);

                    translate([r_tip - 2.2, 0, 0])
                    linear_extrude(height = 1.6)
                    scale([1, 0.65]) circle(d = 4.4, $fn = 16);
                }
            }
        }
        // Snug shaft hole for 1.75 mm filament
        translate([0, 0, -1])
        cylinder(d = snug_pin_d, h = hub_h + 2, $fn = 20);
    }
}

// Nose Spinner Cone (prints flat on its circular base at Z=0!)
module spinner_local() {
    r_base = spinner_dia / 2;
    steps = 14;
    pts = concat(
        [[0, 0], [r_base, 0]],
        [for (i = [1 : steps])
            let(t = i / steps)
            [r_base * pow(1 - t, 0.62), spinner_len * t]
        ],
        [[0, spinner_len]]
    );

    difference() {
        rotate_extrude($fn = 32)
        polygon(pts);

        // Snug shaft socket for 1.75 mm filament
        translate([0, 0, -0.5])
        cylinder(d = snug_pin_d, h = spinner_len * 0.65, $fn = 20);
    }
}


// =====================================================================
// 5. ASSEMBLED AIRCRAFT (With Live Deflecting Control Surfaces!)
// =====================================================================

module assembled_aircraft() {
    // Left & Right Fuselage Halves (tiny 0.02 mm split seam so L/R division is visible & mesh is manifold!)
    color("#e8ecf2") translate([0,  0.01, 0]) fuselage_half(side = 1);
    color("#dde4ee") translate([0, -0.01, 0]) fuselage_half(side = -1);

    // Right & Left Wings + Deflecting Flaps & Ailerons
    for (s = [-1, 1]) {
        // Right wing: s=+1; Left wing: s=-1 (mirrored across Y)
        // Aileron deflection: + rolls right -> Right aileron UP (-deg), Left aileron DOWN (+deg)
        ail_ang = (s > 0) ? -aileron_deflection : aileron_deflection;

        mirror([0, s < 0 ? 1 : 0, 0])
        translate([0, wing_root_y, wing_z_bot])
        rotate([wing_dihedral, 0, 0])
        translate([0, -wing_root_y, 0]) {
            color("#f4f6fa") right_wing_local();

            // Flap rotated around hinge axis (x = wing_hinge_x, z = knuckle_r)
            color("#d9483b")
            translate([wing_hinge_x, 0, knuckle_r])
            rotate([0, flap_deflection, 0])
            translate([-wing_hinge_x, 0, -knuckle_r])
            right_flap_local();

            // Aileron rotated around hinge axis (x = wing_hinge_x, z = knuckle_r)
            color("#d9483b")
            translate([wing_hinge_x, 0, knuckle_r])
            rotate([0, ail_ang, 0])
            translate([-wing_hinge_x, 0, -knuckle_r])
            right_aileron_local();
        }
    }

    // Horizontal Stabilizer & Deflecting Elevator
    translate([0, 0, hstab_z_bot]) {
        color("#f4f6fa") horizontal_stabilizer_local();

        // Elevator pitches UP (trailing edge UP = negative rotate around +Y) for +elevator_deflection!
        color("#d9483b")
        translate([hstab_hinge_x, 0, knuckle_r])
        rotate([0, -elevator_deflection, 0])
        translate([-hstab_hinge_x, 0, -knuckle_r])
        elevator_local();
    }

    // Working Rudder (rotates around vertical hinge axis at fin_hinge_x, Y=0)
    // +rudder_deflection yaws right -> trailing edge moves to +Y -> positive rotation around +Z!
    color("#d9483b")
    translate([fin_hinge_x, 0, 0])
    rotate([0, 0, rudder_deflection])
    translate([-fin_hinge_x, 0, 0])
    rudder_aircraft();

    // Main Landing Gear Arch + 2 Main Wheels
    color("#3b4454")
    translate([main_gear_x - 2.1, 0, 0])
    rotate([90, 0, 90])
    main_landing_gear_local();

    for (s = [-1, 1]) {
        color("#23272e")
        translate([main_gear_x, s * (main_gear_track / 2 - main_wheel_w / 2), main_wheel_d / 2])
        rotate([s > 0 ? -90 : 90, 0, 0])
        wheel_part(main_wheel_d, main_wheel_w);
    }

    // Nose Gear Strut + Nose Wheel (single-sided C152 fork: strut on -Y, wheel on +Y!)
    color("#3b4454")
    translate([0, -3.6, 0])
    rotate([90, 0, 0])
    nose_landing_gear_local();

    color("#23272e")
    translate([nose_axle_x, 0.3, nose_wheel_d / 2])
    rotate([-90, 0, 0])
    wheel_part(nose_wheel_d, nose_wheel_w);

    // Left & Right Wing Struts
    let(
        dy = strut_wing_y - strut_fuse_y,
        dz = strut_wing_z - strut_fuse_z,
        ang = atan2(dz, dy)
    )
    for (s = [-1, 1]) {
        color("#c8d0dc")
        mirror([0, s < 0 ? 1 : 0, 0])
        translate([strut_fuse_x, strut_fuse_y, strut_fuse_z])
        rotate([ang, 0, 0])
        rotate([0, 0, 90])
        translate([0, 0, -1.35])
        wing_strut_local();
    }

    // Spinning Propeller & Spinner
    translate([-4.6, 0, prop_z])
    rotate([prop_angle, 0, 0]) {
        color("#2b303a")
        rotate([0, 90, 0])
        propeller_local();

        color("#d9483b")
        translate([-0.2, 0, 0])
        rotate([0, -90, 0])
        spinner_local();
    }
}


// =====================================================================
// 6. FLAT PRINT PLATES FOR ORIGINAL PRUSA MK3.9S (250 × 210 mm BED)
// =====================================================================

// Lay Right Fuselage Half flat on its Y=0 split face (seated at Z=0, outer skin facing +Z!)
module flat_fuselage_right() {
    // rotate([90,0,0]) maps (x, y, z) -> (x, -z, y), so y=0 -> z_bed=0, y>=0 -> z_bed>=0!
    // Shift Y so belly/fin silhouette starts neatly at Y >= 0
    translate([0, fin_z_top, 0])
    rotate([90, 0, 0])
    fuselage_half(side = 1);
}

// Lay Left Fuselage Half flat on its Y=0 split face (seated at Z=0, outer skin facing +Z!)
module flat_fuselage_left() {
    // rotate([-90,0,0]) maps (x, y, z) -> (x, z, -y), so y=0 -> z_bed=0, y<=0 -> z_bed>=0!
    translate([0, -15.0 * S, 0])
    rotate([-90, 0, 0])
    fuselage_half(side = -1);
}

// Lay Rudder flat on its side at Z=0 (y = -hinge_h/2 -> z_bed = 0!)
module flat_rudder() {
    translate([-fin_hinge_x + knuckle_r + 2, -fin_z_bot, hinge_h / 2])
    rotate([-90, 0, 0])
    rotate([0, 0, 0])
    // Wait: check mapping! We want y = -hinge_h/2 -> z_bed = 0, and +y -> +z_bed!
    // rotate([90,0,0]) maps (x, y, z) -> (x, -z, y): y = -2.5 -> z_bed = -2.5, so +2.5 puts it at Z=0!
    // Let's write flat_rudder cleanly with rotate([90,0,0])!
    children();
}

module flat_rudder_part() {
    translate([-(fin_hinge_x - knuckle_r), fin_z_top, hinge_h / 2])
    rotate([90, 0, 0])
    rudder_aircraft();
}

// Lay Right Wing flat on Z=0, span oriented along +X (0..146 mm), chord along +Y!
module flat_wing_right() {
    translate([-wing_root_y + spar_depth, -wing_le_x, 0])
    rotate([0, 0, -90])
    // After rotate([0,0,-90]): old (x,y) -> (y, -x)! Wait: rotate([0,0,90]) maps (x,y)->(-y, x).
    // Even cleaner: rotate([0,0,-90]) maps y -> +X, x -> -Y. Translate to put in first quadrant!
    right_wing_local();
}

module flat_wing_right_q1() {
    // Span along +X (0 .. ~145 mm), chord along +Y (LE at Y_max, TE at Y=0)
    translate([-(wing_root_y - spar_depth), wing_te_root, 0])
    rotate([0, 0, -90])
    right_wing_local();
}

module flat_wing_left_q1() {
    // Mirror of Right Wing across Y -> span along +X, chord along +Y, flat bottom STILL on Z=0!
    translate([-(wing_root_y - spar_depth), -wing_le_x, 0])
    rotate([0, 0, 90])
    mirror([0, 1, 0])
    right_wing_local();
}

module flat_flap_right_q1() {
    translate([-flap_y0, wing_te_root, 0])
    rotate([0, 0, -90])
    right_flap_local();
}

module flat_flap_left_q1() {
    translate([-flap_y0, -(wing_hinge_x - knuckle_r), 0])
    rotate([0, 0, 90])
    mirror([0, 1, 0])
    right_flap_local();
}

module flat_aileron_right_q1() {
    translate([-ail_y0, wing_te_root, 0])
    rotate([0, 0, -90])
    right_aileron_local();
}

module flat_aileron_left_q1() {
    translate([-ail_y0, -(wing_hinge_x - knuckle_r), 0])
    rotate([0, 0, 90])
    mirror([0, 1, 0])
    right_aileron_local();
}

module flat_hstab_q1() {
    // Span along +X (0..96 mm), chord along +Y (~26 mm)
    translate([hstab_half, hstab_hinge_x + knuckle_r, 0])
    rotate([0, 0, -90])
    horizontal_stabilizer_local();
}

module flat_elevator_q1() {
    // Span along +X (0..96 mm), chord along +Y (~17 mm)
    translate([hstab_half, hstab_te_root, 0])
    rotate([0, 0, -90])
    elevator_local();
}

// PLATE 1: Fuselage Left & Right + Tricycle Gear + Wheels + Propeller + Spinner
// Fits cleanly inside 250 × 210 mm Prusa MK3.9S bed with generous spacing between every part!
module plate_1_fuselage() {
    // Row 1 (Y = 0 .. ~68): Fuselage Left Half (nose at X=0, tail/fin at X=202)
    translate([0, 0, 0])
    flat_fuselage_left();

    // Row 2 (Y = ~76 .. ~144): Fuselage Right Half rotated 180 deg so its tall fin nests
    // cleanly opposite the nose of the Left Half with a ~10 mm air gap!
    translate([208 * S, 138 * S, 0])
    rotate([0, 0, 180])
    flat_fuselage_right();

    // Row 3 (Y = ~150 .. ~190): Landing Gear, Wheels, Propeller & Spinner
    y_row3 = 148 * S;

    // Main Landing Gear Arch (~74 x 16 mm)
    translate([40 * S, y_row3, 0])
    main_landing_gear_local();

    // Nose Gear Strut (~14 x 17 mm)
    translate([68 * S, y_row3 + 2, 0])
    nose_landing_gear_local();

    // 2 Main Wheels + 1 Nose Wheel
    translate([112 * S, y_row3 + 12, 0]) wheel_part(main_wheel_d, main_wheel_w);
    translate([133 * S, y_row3 + 12, 0]) wheel_part(main_wheel_d, main_wheel_w);
    translate([153 * S, y_row3 + 12, 0]) wheel_part(nose_wheel_d, nose_wheel_w);

    // Spinner Cone
    translate([174 * S, y_row3 + 12, 0]) spinner_local();

    // 2-Blade Propeller (~53 x 10 mm)
    translate([194 * S, y_row3 + 32, 0])
    propeller_local();
}

// PLATE 2: Left & Right Wings, Flaps, Ailerons, Horizontal Stabilizer, Elevator, Rudder & Wing Struts
// Fits cleanly inside 250 × 210 mm Prusa MK3.9S bed!
module plate_2_wings_tail() {
    // Left Column (X = 0 .. ~148): Wings, Flaps & Ailerons
    // Row 1: Right Wing (146 x 46 mm)
    translate([0, 0, 0])
    flat_wing_right_q1();

    // Row 2: Left Wing (146 x 46 mm)
    translate([0, 54 * S, 0])
    flat_wing_left_q1();

    // Row 3: Flaps & Ailerons (all 4 control surfaces neatly aligned!)
    translate([0, 108 * S, 0])       flat_flap_right_q1();
    translate([70 * S, 108 * S, 0])  flat_aileron_right_q1();
    translate([0, 130 * S, 0])       flat_flap_left_q1();
    translate([70 * S, 130 * S, 0])  flat_aileron_left_q1();

    // Row 4: Both Wing Struts (~78 x 5 mm each)
    translate([4, 154 * S, 0])       wing_strut_local();
    translate([88 * S, 154 * S, 0])  wing_strut_local();

    // Right Column (X = ~156 .. ~236): Tail Group (rotated 90 deg or stacked cleanly)
    // Horizontal Stabilizer (96 x 26 mm) -> rotated 90 deg becomes 26 x 96 mm!
    translate([186 * S, 0, 0])
    rotate([0, 0, 90])
    flat_hstab_q1();

    // Elevator (96 x 17 mm) -> rotated 90 deg becomes 17 x 96 mm!
    translate([214 * S, 0, 0])
    rotate([0, 0, 90])
    flat_elevator_q1();

    // Rudder (~22 x 42 mm)
    translate([166 * S, 106 * S, 0])
    flat_rudder_part();
}


// =====================================================================
// 7. TOP-LEVEL DISPATCHER
// =====================================================================

if (render_mode == "assembled") {
    assembled_aircraft();
} else if (render_mode == "plate_1_fuselage") {
    plate_1_fuselage();
} else if (render_mode == "plate_2_wings_tail") {
    plate_2_wings_tail();
} else if (render_mode == "part_fuselage_left") {
    flat_fuselage_left();
} else if (render_mode == "part_fuselage_right") {
    flat_fuselage_right();
} else if (render_mode == "part_wing_left") {
    flat_wing_left_q1();
} else if (render_mode == "part_wing_right") {
    flat_wing_right_q1();
} else if (render_mode == "part_control_surfaces") {
    translate([0, 0, 0])        flat_flap_right_q1();
    translate([70 * S, 0, 0])   flat_aileron_right_q1();
    translate([0, 22 * S, 0])   flat_flap_left_q1();
    translate([70 * S, 22 * S, 0]) flat_aileron_left_q1();
} else if (render_mode == "part_tail_group") {
    translate([0, 0, 0])        flat_hstab_q1();
    translate([0, 34 * S, 0])   flat_elevator_q1();
    translate([106 * S, 0, 0])  flat_rudder_part();
} else if (render_mode == "part_gear_prop") {
    translate([42 * S, 0, 0])   main_landing_gear_local();
    translate([68 * S, 2, 0])   nose_landing_gear_local();
    translate([112 * S, 12, 0]) wheel_part(main_wheel_d, main_wheel_w);
    translate([133 * S, 12, 0]) wheel_part(main_wheel_d, main_wheel_w);
    translate([153 * S, 12, 0]) wheel_part(nose_wheel_d, nose_wheel_w);
    translate([174 * S, 12, 0]) spinner_local();
    translate([194 * S, 32, 0]) propeller_local();
    translate([4, 34, 0])       wing_strut_local();
    translate([88 * S, 34, 0])  wing_strut_local();
}
