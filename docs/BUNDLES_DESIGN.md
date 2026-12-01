# Physical bundles: design note (planner item 11, v1)

Goal: pressed bundles are things you see, grab and haul, without breaking the inventory model.

## What v1 does
- Only output of PLACED machines (job has a machineUid) of materials in `Config/Bundles.MATERIALS`
  (SteelBundle, CopperBundle) becomes crates. Public stations and everything else still pay into the inventory.
- Crates are 2.4 stud server-owned Parts (network owner nil) dropped just north of the owner's yard pad.
  Attributes: BundleMaterial, BundleOwner (userId).
- Cap of 6 uncollected crates per player. Extra output waits in an in-memory queue and drops as space frees.
- Two prompts per crate, owner only, player within 12 studs:
  - E Carry: moves the bundle into the inventory if the carry limit (60) allows (a bundle weighs 20 / 14),
    otherwise tells the player to load it.
  - F Load into pickup: if the truck is within 20 studs of the crate and has room, adds it to the truck cargo.
- Nothing is ever lost: unclaimed crates return to the inventory after 10 minutes, on leave (runs in the
  DataService before-release hook, before the save), and if a crate falls below Y=-50.
- Sale pays the same as before, because the bundle ends up in inventory or truck cargo and uses the existing sell paths.

## Deliberately left out of v1
- Carrying a crate in hands (visual carry state), dropping crates by hand, a physical sell zone (SellZone tag).
- Teammate pickup (there are no teams yet).
- Saving crates on the ground (they return to inventory on leave instead).

## Why this shape
It keeps one source of truth for weight and money (inventory and truck cargo) and adds the tactile part
(crates you walk to, a cap that makes you haul) with a very small exploit surface: the server creates,
tracks, validates distance and ownership, and refunds.
