#!/usr/bin/env python3
"""Render transparent 256x256 flat-shaded low-poly isometric 3/4 UI icons from our actual Blender 5.3 assets."""

import math
import os
import sys
import bpy
from mathutils import Vector

REPO = r"C:\Users\Parker\motor-tycoon"
OUT_DIR = os.path.join(REPO, "MT_Gemini_UI_Icons")

TARGETS = [
    (os.path.join(REPO, "MT_Gemini_Props", "MT_Gemini_Props.blend"), [
        "MT_Gemini_CuttingTorch",
        "MT_Gemini_ScrapSortingBin",
        "MT_Gemini_MillersSupplyCrate",
    ]),
    (os.path.join(REPO, "MT_Gemini_Equipment", "MT_Gemini_Tools_Batch6.blend"), [
        "MT_Gemini_PlasmaCutter",
        "MT_Gemini_HydraulicShear",
        "MT_Gemini_HandCart",
        "MT_Gemini_MetalDetector",
        "MT_Gemini_HeavyWinch",
    ]),
    (os.path.join(REPO, "MT_Gemini_Equipment", "MT_Gemini_Machines_Batch7.blend"), [
        "MT_Gemini_Crusher",
        "MT_Gemini_DismantleBay",
        "MT_Gemini_Shredder",
        "MT_Gemini_MetalPress",
        "MT_Gemini_SortingConveyor",
        "MT_Gemini_RestorationBench",
    ]),
    (os.path.join(REPO, "MT_Gemini_SalvageParts", "MT_Gemini_SalvageParts_Batch11.blend"), [
        "MT_Gemini_V8EngineBlock",
        "MT_Gemini_TransmissionBox",
        "MT_Gemini_SalvageCarDoor",
        "MT_Gemini_CarHoodPanel",
        "MT_Gemini_ExhaustMuffler",
        "MT_Gemini_CopperWireSpool",
    ]),
    (os.path.join(REPO, "MT_Gemini_VehicleUpgrades", "MT_Gemini_VehicleUpgrades_Batch19.blend"), [
        "MT_Gemini_HeavyBullBar",
        "MT_Gemini_RoofLightBar",
        "MT_Gemini_WinchBumper",
        "MT_Gemini_ChromeExhaustStacks",
        "MT_Gemini_HeadacheTowRack",
        "MT_Gemini_SpareTireCarrier",
    ]),
    (os.path.join(REPO, "MT_Gemini_ScrapyardCore", "MT_Gemini_ScrapyardCore_Batch21.blend"), [
        "MT_Gemini_WeighbridgeScale",
        "MT_Gemini_SalvageSortTable",
        "MT_Gemini_PartsWashTank",
        "MT_Gemini_EngineHoistCherryPicker",
        "MT_Gemini_BatteryChargingStation",
    ]),
    (os.path.join(REPO, "MT_Gemini_GarageMachinery", "MT_Gemini_GarageMachinery_Batch23.blend"), [
        "MT_Gemini_YardForklift",
        "MT_Gemini_TireChangerMachine",
        "MT_Gemini_EngineDynoStand",
        "MT_Gemini_HydraulicFloorJack",
        "MT_Gemini_TowDollyTrailer",
        "MT_Gemini_WheelBalancerMachine",
    ]),
    (os.path.join(REPO, "MT_Gemini_WreckageYard", "MT_Gemini_WreckageYard_Batch26.blend"), [
        "MT_Gemini_CrushedCarCubeStack",
        "MT_Gemini_SalvageEngineRack",
        "MT_Gemini_IndustrialDumpsterBin",
        "MT_Gemini_PropaneTankCage",
    ]),
    (os.path.join(REPO, "MT_Gemini_ShowroomAuction", "MT_Gemini_ShowroomAuction_Batch27.blend"), [
        "MT_Gemini_CarShowroomTurntable",
        "MT_Gemini_AuctioneerPodium",
    ]),
    (os.path.join(REPO, "MT_Gemini_FrontierOutpost", "MT_Gemini_FrontierOutpost_Batch28.blend"), [
        "MT_Gemini_PortableGeneratorSkid",
        "MT_Gemini_FuelBowserTrailer",
    ]),
    (os.path.join(REPO, "MT_Gemini_YardUtilities", "MT_Gemini_YardUtilities_Batch29.blend"), [
        "MT_Gemini_ScrapBalerMachine",
        "MT_Gemini_OilWasteTank",
        "MT_Gemini_AirWaterTower",
        "MT_Gemini_SecurityFloodlightPole",
    ]),
    (os.path.join(REPO, "MT_Gemini_CoastalMarina", "MT_Gemini_CoastalMarina_Batch30.blend"), [
        "MT_Gemini_SunkenBoatHull",
        "MT_Gemini_DocksideWinchHoist",
    ]),
    (os.path.join(REPO, "MT_Gemini_PineLogging", "MT_Gemini_PineLogging_Batch31.blend"), [
        "MT_Gemini_SawmillBandSaw",
        "MT_Gemini_WoodChipperTrailer",
        "MT_Gemini_FireLookoutCabin",
    ]),
    (os.path.join(REPO, "MT_Gemini_DesertMining", "MT_Gemini_DesertMining_Batch32.blend"), [
        "MT_Gemini_QuarryConveyorBelt",
        "MT_Gemini_OreCartOnRails",
        "MT_Gemini_OilPumpjackRig",
    ]),
]


def setup_render(scene):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 256
    scene.render.resolution_y = 256
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"

    # Clean studio world lighting
    if not scene.world:
        scene.world = bpy.data.worlds.new("IconWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.78, 0.80, 0.85, 1.0)
        bg.inputs[1].default_value = 0.75

    # Key + Rim lights for crisp flat-shaded low-poly facets
    for name, energy, rot, color in (
        ("IconKey", 3.2, (math.radians(48), math.radians(15), math.radians(38)), (1.0, 0.97, 0.92)),
        ("IconRim", 1.4, (math.radians(65), math.radians(0), math.radians(215)), (0.78, 0.88, 1.0)),
    ):
        ldata = bpy.data.lights.new(name, type="SUN")
        ldata.energy = energy
        ldata.color = color
        lobj = bpy.data.objects.new(name, ldata)
        lobj.rotation_euler = rot
        scene.collection.objects.link(lobj)


def frame_and_render(scene, cam_obj, target_obj, out_path):
    # Compute world-space bounding box of target_obj
    corners = [target_obj.matrix_world @ Vector(c) for c in target_obj.bound_box]
    mn = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
    mx = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
    center = (mn + mx) * 0.5
    size = mx - mn
    radius = max(size.x, size.y, size.z)

    # Isometric 3/4 view direction looking at front (-Y in Blender after -Z forward) and right (+X)
    view_dir = Vector((0.72, -0.78, 0.56)).normalized()
    dist = radius * 3.0 + 2.0
    cam_obj.location = center + view_dir * dist
    direction = (center - cam_obj.location).normalized()
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    cam_obj.data.type = "ORTHO"
    # Project bounding box onto camera X/Y to fit snugly with ~12% padding
    rot_inv = cam_obj.matrix_world.to_3x3().inverted()
    proj = [rot_inv @ (c - center) for c in corners]
    span_x = max(p.x for p in proj) - min(p.x for p in proj)
    span_y = max(p.y for p in proj) - min(p.y for p in proj)
    cam_obj.data.ortho_scale = max(span_x, span_y) * 1.18
    cam_obj.data.clip_start = 0.05
    cam_obj.data.clip_end = dist * 4.0

    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    rendered = []
    for blend_path, names in TARGETS:
        bpy.ops.wm.open_mainfile(filepath=blend_path)
        scene = bpy.context.scene
        setup_render(scene)

        cam_data = bpy.data.cameras.new("IconCam")
        cam_obj = bpy.data.objects.new("IconCam", cam_data)
        scene.collection.objects.link(cam_obj)
        scene.camera = cam_obj

        # Hide all mesh objects first
        meshes = [o for o in bpy.data.objects if o.type == "MESH"]
        for m in meshes:
            m.hide_render = True

        for name in names:
            obj = bpy.data.objects.get(name)
            if not obj:
                print(f"MISSING: {name} in {blend_path}")
                continue
            obj.hide_render = False
            short = name[len("MT_Gemini_"):]
            out_path = os.path.join(OUT_DIR, f"Icon_{short}.png")
            frame_and_render(scene, cam_obj, obj, out_path)
            obj.hide_render = True
            rendered.append(out_path)
            print(f"Rendered {out_path}")

    print(f"DONE: Rendered {len(rendered)} transparent 256x256 low-poly 3D icons to {OUT_DIR}")


if __name__ == "__main__":
    main()
