# Roblox research notes (map lane, 2026-12-04)

Only things that change what we build or how we test. Sources at the bottom.

## 1. Truck grip and hills (Old Smokey summit, Widowmaker Pass)

- Default wheel friction is 0.3, which people repeatedly report is too low to climb ramps. Setting wheel CustomPhysicalProperties friction to about 1 or higher is the common fix. Some builders go to 2 with FrictionWeight 100.
- The ground matters too. Roblox combines the wheel's friction with the floor's by weight, so a low-friction ground part can undo a good wheel. Our road and spiral parts (Kit.solid / Props.part) use default material friction.
- Roblox friction is a "box" model on rigid bodies: no contact patch, and it behaves differently by direction. Do not expect real tyre behaviour.
- Making every non-chassis part Massless and keeping the wheels dense is a known trick for more traction and stability.
- Torque and total mass decide hill climbing more than tyre compound. For very steep sections, a small force along the surface normal (downforce) stops slipping.

What to try first, in order (all in VehicleService / road surface, so some of it is build lane's file):
1. Read the wheel CustomPhysicalProperties and FrictionWeight we currently set.
2. Give road and spiral parts an explicit high-friction PhysicalProperties (map lane can do this in Kit/Props).
3. Only then touch torque or the road grade.

## 2. Streaming and mobile

- Our project already has StreamingEnabled with min radius 256 and target radius 1024 (default.project.json). Good, no change needed.
- The main mobile risk is memory (out-of-memory crashes), and physics parts and instance count are a big part of it. Our budget audit counts parts (5359 total, busiest chunk 81), so keep using it.
- Reducing the streaming radius is the standard lever if the phone check shows memory trouble.
- Any client code that looks up map parts by path must expect them to be missing until they stream in. The map screen uses only the shared config, so it is safe. Plate pickup code (build lane, later) must handle plates that are not streamed yet.

## 3. Testing tool that could replace our clicking

- Studio has a built-in MCP server. It can run Luau in server or client context, start and stop playtests, read console output and take screenshots, plus a playtest-agent beta.
- That would replace my current loop (click the command bar, type, zoom on the output), which is slow and breaks when computer-use access drops.
- It needs to be switched on in Studio and added to the Claude desktop app by Parker. Setup page: https://create.roblox.com/docs/studio/mcp

## Sources

- Vehicle hills and friction: https://devforum.roblox.com/t/vehicle-uphill-support/1647038 , https://devforum.roblox.com/t/the-car-fails-to-make-the-climbs/1130705 , https://devforum.roblox.com/t/more-advanced-friction/958572 , https://devforum.roblox.com/t/inconsistent-part-friction-simulation-for-spheres/3262134 , https://devforum.roblox.com/t/is-it-possible-to-set-the-property-friction-higher-than-2/1274915
- Streaming and memory: https://create.roblox.com/docs/performance-optimization/design , https://create.roblox.com/docs/projects/performance-optimization/memory
- Studio MCP: https://create.roblox.com/docs/studio/mcp , https://devforum.roblox.com/t/studio-mcp-server-updates-and-external-llm-support-for-assistant/4415631
