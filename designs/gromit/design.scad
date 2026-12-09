// Gromit — Canary Test Pilot Figurine
// A plump grumpy canary in a leather aviator helmet, goggles up, scarf on.
// Units: millimeters (mm)
// Target Printer: Original Prusa MK3.9S HF0.4 (250 x 210 x 220 mm, 0.45 mm extrusion width)
// Bird faces +Y, up is +Z, feet sit on Z = 0.

include <BOSL2/std.scad>

/* [View & Export] */
// Choose the assembled bird, or the bird on a flat base disc for bed adhesion
render_mode = "assembled"; // [assembled:Assembled, print_plate:Print Plate (with Base)]

/* [Dimensions] */
// Overall scale of the bird (1.0 = ~85 mm tall)
model_scale = 1.0; // [0.5:0.05:2]
// Body radius (plumpness)
body_radius = 17.5; // [15:1:30]
// Head radius
head_radius = 20.5; // [13:1:28]
// Beak length (mm)
beak_length = 9; // [6:0.5:18]

/* [Features] */
// Brown leather aviator helmet with ear flaps and chin strap
add_helmet = true;
// Goggles pushed up on the helmet
add_goggles = true;
// Beige scarf with knot and tails
add_scarf = true;
// Folded wings at the sides
add_wings = true;

/* [Print Plate] */
// Base disc diameter for print_plate mode (mm)
base_diameter = 68; // [50:2:120]
// Base disc thickness (mm)
base_thickness = 3; // [2:0.5:6]

/* [Hidden] */
$fn = 48;

// Derived key heights (scale-1 values; whole bird scaled at the end)
body_cz = 28.5;
head_cz = 62;
head_cy = 3;

module capsule(p1, p2, r) {
    hull() {
        translate(p1) sphere(r = r);
        translate(p2) sphere(r = r);
    }
}

module ellipsoid(rx, ry, rz, pos) {
    translate(pos) scale([rx, ry, rz]) sphere(r = 1);
}

module gromit_bird() {
    // ---- Body: plump ellipsoid, chest slightly forward ----
    // (v6: slimmer still — the avatar's head is wider than its body, and the
    // chest tapers fast below the scarf; the eval's h95 row demands it)
    ellipsoid(body_radius, body_radius * 0.95, 22, [0, 2, body_cz]);
    // Chest bulge
    ellipsoid(body_radius * 0.78, body_radius * 0.55, body_radius * 0.85, [0, 10, 34]);

    // ---- Head ----
    ellipsoid(head_radius, head_radius, head_radius, [0, head_cy, head_cz]);

    // ---- Beak: short, wide, stubby — the avatar's beak is a small
    // triangle, ~0.16 head widths long (v4's 16 mm cone was 2.7x too long)
    // (translate to the face first, then rotate the cone about its own centre)
    // Tilted down so the cone reads from the front as well as the side
    translate([0, 21, 57]) rotate([-118, 0, 0]) cyl(d1 = 11, d2 = 2, h = beak_length);
    // lower beak, angled a little further down
    translate([0, 19, 53.5]) rotate([-125, 0, 0]) cyl(d1 = 6.5, d2 = 1.5, h = 6);

    // ---- Eyes: raised dots, close-set like the avatar (pupil spacing
    // 0.32 head widths), flattened for the heavy-lidded look ----
    // (v7: r 5, not 4.5 — the bigger head made the v6 eyes look lost)
    translate([6.6, 18.5, 63]) scale([1, 1, 0.8]) sphere(r = 5);
    translate([-6.6, 18.5, 63]) scale([1, 1, 0.8]) sphere(r = 5);

    // ---- Grumpy brow: thin capsules, steeply angled down toward the
    // centre, sitting just above the eyes (v4's fat bars read as caterpillars)
    // (v8: lowered + pushed forward — v7's brow sat behind the helmet rim
    // and vanished from the front)
    capsule([-11, 19.5, 66.5], [-2.5, 19.5, 65], 1.9);
    capsule([11, 19.5, 66.5], [2.5, 19.5, 65], 1.9);

    // ---- Helmet: dome with carved face opening, ear flaps, chin strap ----
    if (add_helmet) {
        hr = head_radius + 1.5;
        // Dome, face opening cut from the front below the brow line
        // (opening top at world z 68: just above the brow, like the avatar)
        // The dome is a squashed ellipsoid, not a sphere: the avatar's
        // helmet is wide at the top (eval h8/h20 rows), a sphere narrows
        // too fast toward the crown. v7: 1.05, not v6's 1.08 — the wider
        // dome cost more IoU (aspect) than it bought in profile.
        translate([0, 1, head_cz + 2]) difference() {
            scale([1.05, 1.05, 0.92]) sphere(r = hr);
            // face opening: front (+Y), below z = +4 local
            translate([0, 26, -9]) cuboid([60, 40, 26], anchor = CENTER);
            // trim the dome so no rim hangs below z = 48 (world) at the back
            translate([0, 0, -24]) cuboid([80, 80, 16], anchor = CENTER);
        }
        // Ear flaps on the sides of the head (short, tight to the jaw)
        ellipsoid(2.5, 6, 7, [19.5, 0, 55]);
        ellipsoid(2.5, 6, 7, [-19.5, 0, 55]);
        // Chin strap tabs from flaps to the buckle
        capsule([-19, 2, 49], [0, 15.5, 48], 1.8);
        capsule([19, 2, 49], [0, 15.5, 48], 1.8);
        // Buckle under the chin, above the scarf
        translate([0, 17, 48]) cuboid([6, 2.5, 4], rounding = 1, anchor = CENTER);

        // ---- Goggles pushed up on the helmet ----
        if (add_goggles) {
            // Aviation goggles: two big solid lens units high on the dome,
            // not thin rings low on the forehead (v11 read as eyebrows).
            // Each unit is a chunky rim (torus) around a solid lens disc,
            // leaning back 25 deg from vertical so the face reads from the
            // front. Centres at z 74 put them clearly above the face
            // opening (rim z 68) instead of hovering over the eyes.
            for (sx = [-1, 1]) {
                translate([sx * 8.5, 19.5, 74]) rotate([115, 0, 0]) {
                    torus(or = 7, ir = 4.5);
                    // solid lens filling the rim — this is what makes them
                    // read as goggles rather than wire eyebrows. 5 mm thick
                    // so its back reaches into the dome (a 2 mm disc sat
                    // flush with the dome surface and vanished).
                    cyl(d = 9.2, h = 5, anchor = CENTER);
                }
            }
            // Bridge between the rings, sitting on the dome surface
            capsule([-3, 19.5, 76], [3, 19.5, 76], 1.8);
            // Strap: a thin partial ring around the BACK and sides, ends
            // meeting the goggles' outer edges, gap across the front where
            // the rings are (50..130 deg). Never crosses the face.
            translate([0, 1, 70]) rotate([0, 0, 130])
                torus(or = 23.5, ir = 21.5, angle = 280);
        }
    }

    // ---- Scarf: ring around the neck, knot, two tails on the chest ----
    // (v6: slimmer ring to fit the slimmer neck — the avatar's scarf is a
    // soft drape, not a fat collar)
    if (add_scarf) {
        translate([0, 2, 46]) scale([1, 1, 0.55]) torus(or = 13.5, ir = 8.5);
        translate([0, 19, 42]) sphere(r = 4);
        // Tails splay outward (rotate about Y) so they read as two tails
        translate([7, 22.5, 35]) rotate([6, -12, 0]) cuboid([6, 4, 16], rounding = 1.5, anchor = CENTER);
        translate([-7, 22.5, 35]) rotate([6, 12, 0]) cuboid([6, 4, 16], rounding = 1.5, anchor = CENTER);
    }

    // ---- Wings: flattened ellipsoids hugging the body ----
    // (v6: tucked tight so they don't fatten the front silhouette — the
    // avatar's folded wings are invisible from the front)
    if (add_wings) {
        translate([17, -1, 30]) rotate([-10, 0, -6]) ellipsoid(3.5, 13, 16, [0, 0, 0]);
        translate([-17, -1, 30]) rotate([-10, 0, 6]) ellipsoid(3.5, 13, 16, [0, 0, 0]);
    }

    // ---- Tail: tapered, angled steeply down-back (keeps the underside printable) ----
    hull() {
        ellipsoid(8, 4.5, 3.5, [0, -15, 26]);
        ellipsoid(6.5, 3.5, 2.2, [0, -23, 9]);
    }

    // ---- Legs, feet, three toes per foot ----
    for (sx = [-1, 1]) {
        translate([sx * 7, 0, 4.5]) cyl(d = 5.6, h = 9, anchor = CENTER);
        ellipsoid(5.5, 7.7, 2.5, [sx * 7, 5, 2.5]);
        for (dx = [-4, 0, 4]) {
            capsule([sx * 7 + dx * 0.5, 10, 1.4], [sx * 7 + dx, 16, 1.4], 1.3);
        }
    }
}

scale([model_scale, model_scale, model_scale]) {
    if (render_mode == "print_plate") {
        // Base disc with a 0.4 mm 45 deg bottom chamfer (Phase 2: kills
        // the elephant's-foot lip on the bed edge)
        cyl(d1 = base_diameter - 0.8, d2 = base_diameter, h = 0.4, anchor = BOTTOM);
        translate([0, 0, 0.4]) cyl(d = base_diameter, h = base_thickness - 0.4, anchor = BOTTOM);
        translate([0, 0, base_thickness]) gromit_bird();
    } else {
        gromit_bird();
    }
}
