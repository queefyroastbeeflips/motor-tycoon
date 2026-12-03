# Physical parts: technical design (v2)
Goal: parts are real things you can see, carry, load and sell, without lag or exploits. The numeric loop stays as a fallback behind Flags (new flag "physicalParts").

## 1. Entity model
- Server owns every PartInstance (uid, defId, rarity, condition). A physical part is a Model/MeshPart with attributes PartUid and Weight; the server table is the truth, the Model is a view.
- States: world (loose), carried (by one player), bed (in a vehicle slot), pad (on a sell/crusher pad, transient), stash (saved record, no Model), consumed.
- Network ownership: loose and carried parts are server-owned (SetNetworkOwner(nil)); the carried part is attached with a server-side weld to a CarryAttachment at the player's torso (no client physics trust). Heavy parts (weight over 40) cannot be carried on foot, they need a bed, cart or the crane.

## 2. Carry rules
- On foot: pick up one part (hold E, tap on phone), carry limit uses CargoService.carryLimit (60, 100 with Hand Cart). Speed drops by weight share; heavy items slow you more.
- Range checks on every action: pickup within 10 studs, load within 14 studs of a bed slot, sell zone by volume check on the server. A carried part further than 25 studs from its carrier, or a carrier who dies or leaves, drops (loose) or returns to Stash.
- Drop, throw (small impulse capped), and "auto load" to the nearest bed with space (one tap on phone).

## 3. Beds and trailers
- Each vehicle gets bed slots from Config/Vehicles (pickup 6 slots, trailer 10, flatbed 14). A slot holds one part (large parts take 2). Total weight uses the existing TowLoad and cargo weight slowdown.
- Loaded parts are welded (server) to a slot attachment and ride physically. On vehicle despawn or server shutdown they become Stash records (never deleted without an entry, same idea as today's cargo return).
- Rollover or hard crash (existing crash thud): up to 20 percent of loose-loaded Common parts can fall off (Rare and above never), so the risk is fun, not punishing.

## 4. Pads and machines
- SellPad, Shredder, Crusher, Workshop, Bench: all are Part volumes tagged for ZonePlus-style checks done with GetPartsInPart or a simple AABB test on the server, once per request, never per frame.
- A sell request: server collects PartInstances whose Model is inside the pad AND owned by the requester or whitelisted for the owner (PP), validates each uid exists once, pays, deletes the Model, logs Ledger("sell", uid, value). Dedupe by uid to stop double-spend.

## 5. Budgets (performance)
- Per part: 1 MeshPart or Part, 300 triangles or less, simple box collision, CanQuery false, no scripts inside parts, one shared PartCatalog for looks.
- Caps: 12 loose-or-carried parts per player, 150 loose parts per server, 40 in bed per vehicle, 400 build pieces per plot. Loose parts despawn after 300 seconds unless in a bed, pad or stash (the Stash is the safe place).
- Idle parts: anchored when stationary for 3 seconds (unanchor on interaction), to cut physics cost. Target: 20 parts visible at once holds 60 fps on a mid phone and 30 on the lowest supported device.
- Streaming: parts live inside the existing region chunks; far parts are removed on a timer, not network-replicated individually.

## 6. Exploit list and defenses
| Exploit | Defense |
|---|---|
| Duplicate a part (drop and sell at once) | single owner table, uid consumed on sell, request mutex per uid |
| Carry through walls to reach a pad | server-side distance and line-of-sight sanity (raycast from carrier to pad, if blocked and far, refuse) |
| Throw parts to launch yourself | parts are non-collidable with characters (collision group), thrown impulse capped |
| Spam pickup prompts | RateLimit.connectPrompt on every prompt (tools/audit_remotes.ps1 enforces) |
| Fill the server with parts | caps above plus per-source spawn budgets and timers |
| Steal parts from another player's bed or plot | PP permissions: only owner and whitelisted can touch |
| Sell a part twice from stash and bed | stash entries are removed when a Model is made and vice versa |
| Client claims rarity | rarity only ever rolled and stored on the server |
All remotes validate types and ranges (Util/Validate), and Ledger flags quiet in a 30 minute session is a gate.

## 7. Save schema
- PlayerData.stash: array of { d = defId, r = rarity, c = condition }, max 60 (client shows the list, the server adds on pickup to stash, e.g. drop at yard stash).
- PlayerData.plot.pieces: array of { t = pieceId, x, z, y, r } up to 400.
- PlayerData.perms: { white = {userIds}, black = {userIds} } max 50 each.
- PlayerData.pity: { strips = n } and codex additions.
- New fields are all optional; DataService migration fills defaults. DataService version bump with a test: old save loads, no loss of money, vehicles, tools, paint, codex, yard, titles, daily, hp (Gate 1 list).
- Parts in a truck bed at logout: become stash records if space, else a "Lost and found" box at the yard office for 24 hours, then sold at 50 percent (never silently deleted).

## 8. Feel details (fun)
- Strip: torch sparks, each part pops off with a short arc, sound tied to the Impact audio set, camera nudge off on ReducedMotion.
- Pickup: a hum and a nameplate; Rare+ glows and plays its tier sting.
- Load: parts snap into the bed with a thunk and a small bounce.
- Sell pad: parts shrink into the pad with a coin burst and a tick per part, a combo counter for a full bed, a short chime at 10 parts.
- Crusher: warning bell, a squash with dust, a cube pops out, heavy thud.

## 9. Tests (QA entries to add to docs/QA_CHECKLIST.md)
Strip 30 sedans, no part duplicates; spam the pickup prompt, only one pickup; carry a part 60 studs away, it drops or returns; load a full bed, drive 5 minutes, sell, total matches the server tally; kill the server mid-job, the parts come back as Stash; 20 parts on screen holds target fps on a phone emulator; flag off returns the numeric loop unchanged.
