"""Work vehicles that are not road cars: the Forklift and the Utility Trailer (Motor Tycoon launch roster).
Same frame as car_kit (game frame, front is -Z, up is +Y). The Forklift sits on the normal 4-wheel chassis (wheels at x +-3.9,
z +-4, radius 1.5, game builds them); the Trailer is in its deck frame (deck 6 x 0.6 x 8, wheels at x +-3.5, y -1.1, radius 1.2).
Usage: python3 tools/art/work_kit.py OUTDIR [Forklift UtilityTrailer]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import car_kit as ck  # noqa: E402
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector  # noqa: E402

B, box, beam, cyl_z = ck.B, ck.box, ck.beam, ck.cyl_z


def forklift():
    body, trim = bmesh.new(), bmesh.new()
    box(body, -3.0, 3.0, -1.0, 0.4, -5.0, 5.6)  # frame
    box(body, -3.0, 3.0, 0.4, 2.3, 2.6, 5.9)  # counterweight
    box(body, -2.4, 2.4, 2.3, 2.5, 3.0, 5.6)  # top plate of the counterweight
    box(body, -2.9, 2.9, 4.1, 4.35, -2.6, 1.9)  # cage roof
    box(body, -2.6, 2.6, 0.4, 1.0, -4.4, -3.0)  # nose cowl over the front axle
    for sx in (-1, 1):  # mudguards
        box(body, sx * 3.0 - (0.0 if sx > 0 else 0.7), sx * 3.0 + (0.7 if sx > 0 else 0.0), 0.5, 0.75, -5.6, -2.4)
        box(body, sx * 3.0 - (0.0 if sx > 0 else 0.7), sx * 3.0 + (0.7 if sx > 0 else 0.0), 0.5, 0.75, 2.4, 5.6)
    for sx in (-1, 1):  # cage posts
        for z in (-2.4, 1.6):
            beam(trim, (sx * 2.6, 0.4, z), (sx * 2.6, 4.15, z), 0.14)
    box(trim, -0.8, 0.8, 0.4, 1.0, 0.4, 1.8)  # seat base
    box(trim, -0.8, 0.8, 1.0, 2.2, 1.5, 1.8)  # seat back
    beam(trim, (0.0, 0.4, -1.3), (0.0, 1.9, -0.7), 0.12)  # steering column
    box(trim, -0.5, 0.5, 1.9, 2.0, -1.2, -0.3)  # wheel
    for sx in (-1.5, 1.5):  # mast uprights
        beam(trim, (sx, -1.0, -6.2), (sx, 6.5, -6.2), 0.2)
    for y in (0.6, 3.4, 6.3):
        box(trim, -1.5, 1.5, y, y + 0.3, -6.4, -6.0)
    box(trim, -2.0, 2.0, 0.0, 1.4, -6.7, -6.4)  # carriage
    for sx in (-1.3, 1.3):  # forks cleanly in front of carriage (-6.7..-6.4) so faces never coincide
        box(trim, sx - 0.3, sx + 0.3, -0.95, -0.5, -11.6, -7.02)
        box(trim, sx - 0.3, sx + 0.3, -0.95, 1.2, -7.02, -6.70)
    box(trim, -1.6, 1.6, 0.9, 1.5, -5.15, -4.95)  # grille
    return {"Body": (body, 0.2), "Trim": (trim, 0.0)}


def trailer():
    body, trim, lamp = bmesh.new(), bmesh.new(), bmesh.new()
    box(body, -3.0, 3.0, -0.3, 0.3, -4.0, 4.0)  # deck
    for sx in (-1, 1):  # side rails start behind headboard (-3.70) so corners do not z-fight
        box(body, sx * 2.8 - 0.25, sx * 2.8 + 0.25, 0.3, 1.5, -3.70, 4.0)
        box(body, sx * 3.6 - 0.55, sx * 3.6 + 0.55, 1.0, 1.3, -1.8, 1.8)  # flat mudguard over the wheel
        box(body, sx * 3.6 - 0.55, sx * 3.6 + 0.55, 0.3, 1.3, -1.8, -1.6)
        box(body, sx * 3.6 - 0.55, sx * 3.6 + 0.55, 0.3, 1.3, 1.6, 1.8)
    box(body, -3.0, 3.0, 0.3, 2.2, -4.0, -3.7)  # headboard
    box(body, -2.55, 2.55, 0.3, 1.2, 3.75, 4.0)  # tailgate tucked cleanly between side rails
    for sx in (-1, 1):  # A-frame drawbar
        beam(trim, (sx * 2.2, -0.2, -4.0), (0.0, -0.2, -7.0), 0.18)
    box(trim, -0.4, 0.4, -0.5, 0.2, -7.4, -6.6)  # coupler
    beam(trim, (0.0, -0.2, -5.6), (0.0, -2.3, -5.6), 0.15)  # jack stand
    box(trim, -0.5, 0.5, -2.4, -2.25, -5.9, -5.3)
    beam(trim, (-3.5, -1.1, 0.0), (3.5, -1.1, 0.0), 0.15)  # axle
    for sx in (-1, 1):  # leaf spring
        box(trim, sx * 3.0 - 0.15, sx * 3.0 + 0.15, -0.6, -0.4, -1.5, 1.5)
        box(lamp, sx * 2.6 - 0.3, sx * 2.6 + 0.3, 0.5, 0.9, 3.95, 4.1)  # tail lights
    return {"Body": (body, 0.15), "Trim": (trim, 0.0), "LampR": (lamp, 0.0)}


BUILDERS = {"Forklift": forklift, "UtilityTrailer": trailer}
COLORS = {"Forklift": (0.95, 0.62, 0.05), "UtilityTrailer": (0.45, 0.47, 0.52)}


def build(name):
    ck.reset()
    ck.set_track(3.9)
    mats = {"Body": ck.material("paint", COLORS[name], 0.4, 0.2), "Trim": ck.material("trim", (0.08, 0.08, 0.09), 0.8),
            "LampR": ck.material("lamp", (0.9, 0.05, 0.05), 0.4, 0, 1.0, 2.0)}
    objs = {}
    for key, (bm, bevel) in BUILDERS[name]().items():
        obj = ck.new_obj(key, bm)
        obj.data.materials.append(mats[key])
        if bevel:
            mod = obj.modifiers.new("b", "BEVEL")
            mod.width, mod.segments = bevel, 1
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.modifier_apply(modifier="b")
        ck.clean_mesh(obj, smooth=(key == "Body"))
        ck.ensure_uv_and_materials(obj, mats[key])
        objs[key] = obj
    return objs


def preview(name, outdir, angle, objs=None):
    scene = bpy.context.scene
    tyre = ck.material("tyre", (0.03, 0.03, 0.035), 0.9)
    wheels = [(sx * 3.9, -1.0, z, 1.5) for sx in (-1, 1) for z in (-4, 4)] if name == "Forklift" else [(sx * 3.5, -1.1, 0, 1.2) for sx in (-1, 1)]
    for x, y, z, r in wheels:
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=r, depth=1.0, location=B(x, y, z), rotation=(0, math.radians(90), 0))
        bpy.context.object.data.materials.append(tyre)
    bpy.ops.mesh.primitive_plane_add(size=80, location=B(0, -2.5, 0))
    bpy.context.object.data.materials.append(ck.material("ground", (0.25, 0.22, 0.2), 0.95))
    world = bpy.data.worlds.new("w")
    scene.world = world
    if getattr(world, "node_tree", None) is None:
        world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.95, 0.72, 0.5, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 4.5
    so = bpy.data.objects.new("sun", sun)
    so.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
    scene.collection.objects.link(so)
    cam = bpy.data.cameras.new("c")
    cam.lens = 38
    co = bpy.data.objects.new("c", cam)
    scene.collection.objects.link(co)
    scene.camera = co
    mesh_objs = list(objs.values()) if objs else [o for o in scene.objects if o.type == "MESH"]
    pts = [o.matrix_world @ Vector(corner) for o in mesh_objs for corner in o.bound_box]
    bb_min = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    bb_max = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    center = (bb_min + bb_max) * 0.5
    radius = max((bb_max - bb_min).length * 0.5, 4.0)
    vfov = 2.0 * math.atan((cam.sensor_width * 0.5 * 9.0 / 16.0) / cam.lens)
    dist = radius / math.tan(vfov * 0.5) * 0.85
    dirs = {
        "front": Vector((0.72, 0.60, 0.36)).normalized(),
        "rear": Vector((-0.72, -0.60, 0.34)).normalized(),
        "side": Vector((1.0, 0.0, 0.14)).normalized(),
    }
    co.location = center + dirs[angle] * dist
    co.rotation_euler = (center - co.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.device = "CPU"
    scene.render.resolution_x, scene.render.resolution_y = 960, 540
    scene.render.filepath = os.path.join(outdir, f"{name}_{angle}.png")
    bpy.ops.render.render(write_still=True)


def main(argv=None):
    args = argv if argv is not None else (sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:])
    out = args[0] if args else "work_out"
    os.makedirs(out, exist_ok=True)
    for name in args[1:] or list(BUILDERS):
        tris = ck.export(build(name), out, name)
        print(name, "triangles", tris)
        if os.environ.get("NOPREVIEW") == "1":
            continue
        for angle in ("front", "side"):
            objs = build(name)  # fresh scene per view
            preview(name, out, angle, objs)


if __name__ == "__main__":
    main()
