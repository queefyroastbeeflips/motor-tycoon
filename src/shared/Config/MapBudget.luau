--!strict
-- MapBudget: hard limits for the world (map lane, docs/MAP_LANE.md). MapAudit checks the live Workspace.Map
-- against these numbers and prints them with the PASS/FAIL list.

local MapBudget = {}

-- First pass: whole map under 12,000 BaseParts, and no 128-stud chunk with more than 1,500.
MapBudget.MAX_PARTS_TOTAL = 30000 -- raised from 12,000 for the six frontier areas (streaming keeps what loads small)
MapBudget.MAX_PARTS_PER_CHUNK = 1500
MapBudget.CHUNK_SIZE = 128

-- Lamp posts glow only at night; the cheap PointLights are capped (M2).
MapBudget.MAX_POINT_LIGHTS = 40

-- Streaming (set in default.project.json Workspace properties, noted in docs/MAP_STATUS.md).
MapBudget.STREAMING_MIN_RADIUS = 256
MapBudget.STREAMING_TARGET_RADIUS = 1024

-- One road segment is one Part; a long road is a few long Parts, not hundreds of small ones.
MapBudget.MAX_ROAD_SEGMENT_PARTS = 1500 -- raised from 500 for the frontier roads (the loop alone is about 234)

-- Driving test target (DevMapDrive): the whole loop in under three minutes at starter pickup speed.
MapBudget.MAX_LOOP_SECONDS = 180

return MapBudget
