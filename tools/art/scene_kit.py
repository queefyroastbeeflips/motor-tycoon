"""Scene helpers for Motor Tycoon promo art (planner, own work). Builds on car_kit; needs the `bpy` pip package."""
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import car_kit as ck  # noqa: E402


def mat(name, rgb, rough=0.6, metal=0.0, emit=0.0):
    return ck.material(name, rgb, rough, metal, 1.0, emit)


def move(objs, loc, yaw=0.0, scale=(1, 1, 1)):
    """Place parts built in game frame: loc is in Blender coordinates (x, y, z up), yaw about up in degrees."""
    for obj in objs:
        obj.scale = scale
        obj.rotation_euler = (0, 0, math.radians(yaw))
        obj.location = loc


def wheels(loc, yaw, zs=(-4.0, 4.0), track=3.9, scale=(1, 1, 1)):
    """Four detailed wheels (tyre with tread, five-spoke rim, brake disc from part_kit), baked in the car's frame."""
    import part_kit as pk

    base = [o for o in pk.wheel()]  # axis X, spokes on the -x face
    out = []
    for sx in (-1, 1):
        for zc in zs:
            for src in base:
                o = src.copy()
                o.data = src.data.copy()
                bpy.context.scene.collection.objects.link(o)
                o.rotation_euler = (0, 0, math.radians(0 if sx < 0 else 180))
                o.location = ck.B(sx * track, -1.0, zc)
                bpy.ops.object.select_all(action="DESELECT")
                o.select_set(True)
                bpy.context.view_layer.objects.active = o
                bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
                out.append(o)
    for o in base:
        mesh = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if mesh and mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    move(out, loc, yaw, scale)
    return out


def car(name, loc, yaw, color=None, crushed=False):
    spec = dict(ck.CARS[name])
    if color:
        spec["color"] = color
    objs = ck.build_car(name, spec, clear=False)
    parts = list(objs.values())
    if crushed:
        move(parts, (loc[0], loc[1], loc[2] - 0.4), yaw, (1.06, 0.82, 0.55))
        return parts
    move(parts, (loc[0], loc[1], loc[2] + 2.5), yaw)
    return parts + wheels((loc[0], loc[1], loc[2] + 2.5), yaw)


def sky(top=(0.16, 0.14, 0.32), mid=(0.85, 0.38, 0.3), horizon=(1.0, 0.62, 0.22), strength=1.0, **_):
    """A painted dusk gradient (controlled, unlike a physical sky): horizon glow, dusty middle, deep top."""
    scene = bpy.context.scene
    world = bpy.data.worlds.new("sky")
    scene.world = world
    if getattr(world, "node_tree", None) is None:
        world.use_nodes = True
    nt = world.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    rng = nt.nodes.new("ShaderNodeMapRange")
    rng.inputs[1].default_value = -0.05
    rng.inputs[2].default_value = 0.75
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (*horizon, 1)
    ramp.color_ramp.elements[1].position = 1.0
    ramp.color_ramp.elements[1].color = (*top, 1)
    e = ramp.color_ramp.elements.new(0.35)
    e.color = (*mid, 1)
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs[1].default_value = strength
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(coord.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], rng.inputs[0])
    nt.links.new(rng.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], bg.inputs[0])
    nt.links.new(bg.outputs[0], out.inputs[0])


def ground(color=(0.32, 0.2, 0.14), size=6000):
    bpy.ops.mesh.primitive_plane_add(size=size, location=(0, 0, 0))
    bpy.context.object.data.materials.append(mat("dirt", color, 0.95))


def render(path, w, h, cam_loc, look_at, lens=40, samples=96, exposure=0.0):
    scene = bpy.context.scene
    cam = bpy.data.cameras.new("cam")
    cam.lens = lens
    cam.dof.use_dof = False
    cam_obj = bpy.data.objects.new("cam", cam)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    cam_obj.location = cam_loc
    cam_obj.rotation_euler = (Vector(look_at) - Vector(cam_loc)).to_track_quat("-Z", "Y").to_euler()
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.device = "CPU"
    scene.render.resolution_x, scene.render.resolution_y = w, h
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    scene.render.filepath = path
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = exposure
    try:
        scene.cycles.use_denoising = True
        scene.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        scene.cycles.use_denoising = False
    bpy.ops.render.render(write_still=True)
