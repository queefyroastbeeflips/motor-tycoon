"""Garage preview of vehicle skins (docs/DESIGN/VEHICLE_SKINS.md, Config/VehicleSkins.luau) on one car, ten at a time.
Usage: NARROW=1 LITE=1 python3 tools/art/skin_preview.py OUT.png [CarName]   (about 4 minutes on CPU)
The recipes here are a quick copy of the data for the picture; the game reads Config/VehicleSkins."""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import car_kit as ck  # noqa: E402
import scene_kit as sk  # noqa: E402
import bpy  # noqa: E402


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


# name, body colour, finish, stripe colour or None, effect colour or None
SKINS = [
    ("Sandstorm", c(196, 170, 120), "matte", None, None),
    ("Hazard Orange", c(240, 130, 20), "gloss", c(30, 30, 32), None),
    ("Racing Stripe", c(20, 60, 140), "gloss", c(235, 232, 220), None),
    ("Chrome", c(205, 212, 220), "chrome", None, None),
    ("Gold Hubcap", c(212, 175, 55), "metallic", None, None),
    ("Solid Gold", c(235, 190, 60), "chrome", None, None),
    ("Aurora", c(60, 200, 150), "shift", c(150, 90, 240), c(150, 90, 240)),
    ("Black Hole", c(10, 8, 14), "matte", c(150, 70, 230), c(150, 70, 230)),
    ("Lava Flow", c(48, 38, 36), "gloss", c(255, 110, 20), c(255, 110, 20)),
    ("Galaxy", c(18, 24, 70), "gloss", c(235, 232, 220), c(120, 150, 255)),
]


def style(body_mat, finish, shift_to):
    if getattr(body_mat, "node_tree", None) is None:
        body_mat.use_nodes = True
    nodes, links = body_mat.node_tree.nodes, body_mat.node_tree.links
    bsdf = nodes["Principled BSDF"]
    base = tuple(bsdf.inputs["Base Color"].default_value)[:3]
    rough, metal = {"gloss": (0.3, 0.1), "matte": (0.9, 0.0), "metallic": (0.3, 0.85), "chrome": (0.07, 1.0), "shift": (0.25, 0.6)}[finish]
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if finish == "shift" and shift_to:  # colour changes with the viewing angle
        lw = nodes.new("ShaderNodeLayerWeight")
        ramp = nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].color = (*base, 1)
        ramp.color_ramp.elements[1].color = (*shift_to, 1)
        links.new(lw.outputs["Facing"], ramp.inputs[0])
        links.new(ramp.outputs[0], bsdf.inputs["Base Color"])


def glow(obj, colour, strength):
    for mat in obj.data.materials:
        if mat is None:
            continue
        if getattr(mat, "node_tree", None) is None:
            mat.use_nodes = True
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*colour, 1)
        bsdf.inputs["Emission Color"].default_value = (*colour, 1)
        bsdf.inputs["Emission Strength"].default_value = strength


def main(out, name="Sedan", width=2000, height=1000, samples=40):
    ck.reset()
    sk.sky(top=(0.55, 0.65, 0.8), mid=(0.8, 0.8, 0.82), horizon=(0.95, 0.9, 0.82))
    bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, 0))
    bpy.context.object.data.materials.append(ck.material("floor", (0.45, 0.45, 0.47), 0.5))
    orig_stripe = ck.CARS[name].get("stripe")
    for i, (label, colour, finish, stripe, effect) in enumerate(SKINS):
        spec = ck.CARS[name]
        spec["stripe"] = stripe or (0.9, 0.9, 0.9)
        loc = (-30 + (i % 5) * 15, 8 - (i // 5) * 17, 0)
        parts = sk.car(name, loc, 235.0, color=colour)
        for p in parts:
            low = p.name.lower()
            if "body" in low and p.data.materials and "paint" in p.data.materials[0].name:
                style(p.data.materials[0], finish, effect if finish == "shift" else None)
            if "stripe" in low:
                if stripe:
                    glow(p, stripe, 3.0 if effect else 0.0)
                else:
                    p.hide_render = True
            if label == "Black Hole" and "lampf" in low:
                glow(p, c(170, 90, 240), 6.0)
        if orig_stripe is None:
            ck.CARS[name].pop("stripe", None)
        else:
            ck.CARS[name]["stripe"] = orig_stripe
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (0.9, 0.3, 0.6)
    bpy.context.scene.collection.objects.link(sun)
    sk.render(out, width, height, (0, -75, 36), (0, 0, 3), lens=34, samples=samples)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    positional = []
    width, height, samples = 2000, 1000, 40
    idx = 0
    while idx < len(args):
        a = args[idx]
        if a == "--samples" and idx + 1 < len(args):
            samples = int(args[idx + 1])
            idx += 2
        elif a == "--width" and idx + 1 < len(args):
            width = int(args[idx + 1])
            idx += 2
        elif a == "--height" and idx + 1 < len(args):
            height = int(args[idx + 1])
            idx += 2
        else:
            positional.append(a)
            idx += 1
    main(
        positional[0] if positional else "skin_preview.png",
        positional[1] if len(positional) > 1 else "Sedan",
        width=width,
        height=height,
        samples=samples,
    )
