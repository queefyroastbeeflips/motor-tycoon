--!strict
-- Truck parts (truck-as-the-game idea): five slots, each with a stock option and upgrades you buy once and swap freely. Parts belong to the player, not to one truck, and apply to whichever truck you drive. Saved in data.unlocks: "part_<id>" = owned, "fit_<slot>_<id>" = true (exactly one per slot, like paint). Numbers are test values.

-- Default slowdowns for stock parts
Parts.STOCK_CARGO_SLOWDOWN = 0.35 -- stock tire slows at 35% at full load
Parts.STOCK_TOW_SLOWDOWN = 0.45 -- stock bumper slowest at 45% when max weight towed

export type Part = {
    id: string,
    slot: string,
    name: string,
    blurb: string,
    price: number, -- 0 = the stock part
    unlockTier: number,
    speedMult: number?, -- multiplies top speed
    mudBonus: number?, -- added to the truck's off-road rating inside mud (0..1 after the cap)
    cargoSlowdown: number?, -- top speed lost at a full hold (stock 0.35)
    towSlowdown: number?, -- top speed lost at the heaviest towed wreck (stock 0.45)
}

export type Effects = {
    speedMult: number,
    mudBonus: number,
    cargoSlowdown: number,
    towSlowdown: number,
}

local Parts = {}
Parts.LIST = {} -- Build incrementally
Parts.SLOTS = { "tires", "engine", "bed", "bumper", "rack", "paint", "namePlate" }
Parts.SLOT_NAMES = {
    tires = "Tires",
    engine = "Engine",
    bed = "Bed",
    bumper = "Front bumper",
    rack = "Roof",
    paint = "Paint",
    namePlate = "Name Plate",
} :: { [string]: string }

-- Paint colors and name plates (visual customizations, tier 0)
table.insert(Parts.LIST, {
    id = "RustPaint",
    slot = "paint",
    name = "Rust Red",
    blurb = "Worn rust finish.",
    price = 0,
    unlockTier = 0,
})
table.insert(Parts.LIST, {
    id = "OxidizedGray",
    slot = "paint",
    name = "Oxidized Gray",
    blurb = "Dull metallic gray.",
    price = 0,
    unlockTier = 0,
})
table.insert(Parts.LIST, {
    id = "MatteBlack",
    slot = "paint",
    name = "Matte Black",
    blurb = "Glowing matte in neon.",
    price = 0,
    unlockTier = 0,
})
table.insert(Parts.LIST, {
    id = "PearlWhite",
    slot = "paint",
    name = "Pearl White",
    blurb = "Shiny white paint.",
    price = 0,
    unlockTier = 0,
})

-- Define all stock parts with type annotation BEFORE functions are defined
PARTS.LIST = {
    -- Stock options
    { id = "StreetTires", slot = "tires", name = "Street Tires", blurb = "Stock rubber.", price = 0, unlockTier = 0 },
    { id = "AllTerrainTires", slot = "tires", name = "All-Terrain Tires", blurb = "Grip in mud: +0.2 off-road.", price = 600, unlockTier = 0, mudBonus = 0.2 },
    { id = "MudTires", slot = "tires", name = "Mud Tires", blurb = "Deep tread: +0.4 off-road in mud.", price = 1800, unlockTier = 1, mudBonus = 0.4 },
    { id = "StockEngine", slot = "engine", name = "Stock Engine", blurb = "Does the job.", price = 0, unlockTier = 0 },
    { id = "TunedEngine", slot = "engine", name = "Tuned Engine", blurb = "+8 percent top speed.", price = 900, unlockTier = 0, speedMult = 1.08 },
    { id = "TurboEngine", slot = "engine", name = "Turbo Engine", blurb = "+16 percent top speed.", price = 2800, unlockTier = 1, speedMult = 1.16 },
    { id = "StockBed", slot = "bed", name = "Stock Bed", blurb = "A plain bed.", price = 0, unlockTier = 0 },
    { id = "HaulerBed", slot = "bed", name = "Hauler Bed", blurb = "Full loads slow you less (20 percent, not 35).", price = 700, unlockTier = 0, cargoSlowdown = 0.2 },
    { id = "HeavyBed", slot = "bed", name = "Heavy Bed", blurb = "Full loads barely slow you (10 percent).", price = 2200, unlockTier = 1, cargoSlowdown = 0.1 },
    { id = "StockBumper", slot = "bumper", name = "Stock Bumper", blurb = "Plain steel.", price = 0, unlockTier = 0 },
    { id = "BullBar", slot = "bumper", name = "Bull Bar", blurb = "Looks tough.", price = 500, unlockTier = 0 },
    { id = "WinchBumper", slot = "bumper", name = "Winch Bumper", blurb = "Towing a wreck slows you less (30 percent, not 45).", price = 1500, unlockTier = 1, towSlowdown = 0.3 },
    { id = "NoRack", slot = "rack", name = "Bare Roof", blurb = "Nothing up there.", price = 0, unlockTier = 0 },
    { id = "RoofRack", slot = "rack", name = "Roof Rack", blurb = "A rack with a spare tire.", price = 400, unlockTier = 0 },
    { id = "LightBar", slot = "rack", name = "Light Bar", blurb = "Amber lights on the roof.", price = 800, unlockTier = 0 },

    -- Late game (tier 2 and 3)
    { id = "ApexEngine", slot = "engine", name = "Apex Engine", blurb = "+30 percent top speed.", price = 12000, unlockTier = 2, speedMult = 1.3 },
    { id = "V8MonsterEngine", slot = "engine", name = "V8 Monster", blurb = "The fastest engine there is: +35 percent top speed.", price = 90000, unlockTier = 4, speedMult = 1.35 },
    { id = "MonsterTires", slot = "tires", name = "Monster Tires", blurb = "Big, loud, and nearly unstoppable in mud.", price = 16000, unlockTier = 3, mudBonus = 0.7 },
} :: { Part }

-- Rebuild PARTS.LIST by appending the explicit list to empty base
local PARTS_LIST_EMPTY = {}
-- Paint colors added above via table.insert on existing PARTS.LIST
-- Now merge with explicit STOCK options
for _, stock in ipairs(PARTS_LIST_EMPTY) do
    table.insert(PARTS.LIST, stock)
end

function Parts.byId(id: string): Part?
    for _, part in Parts.LIST do
        if part.id == id then
            return part
        end
    end
    return nil
end

function Parts.inSlot(slot: string): { Part }
    local out: { Part } = {}
    for _, part in Parts.LIST do
        if part.slot == slot then
            table.insert(out, part)
        end
    end
    return out
end

function Parts.stockFor(slot: string): Part
    return Parts.inSlot(slot)[1]
end

function Parts.ownedKey(id: string): string
    return "part_" .. id
end

function Parts.fitKey(slot: string, id: string): string
    return "fit_" .. slot .. "_" .. id
end

-- Is this part usable by the owner of this unlocks table? Stock parts always are.
function Parts.owns(unlocks: { [string]: boolean }, part: Part): boolean
    return part.price == 0 or unlocks[Parts.ownedKey(part.id)] == true
end

-- The fitted part in each slot (the stock part when nothing valid is saved, or the saved part is not owned).
function Parts.fitted(unlocks: { [string]: boolean }): { [string]: Part }
    local out: { [string]: Part } = {}
    for _, slot in Parts.SLOTS do
        local chosen = Parts.stockFor(slot)
        for _, part in Parts.inSlot(slot) do
            if unlocks[Parts.fitKey(slot, part.id)] == true and Parts.owns(unlocks, part) then
                chosen = part
            end
        end
        out[slot] = chosen
    end
    return out
end

-- Combined effect of the fitted parts.
function Parts.effects(fitted: { [string]: Part }): Effects
    local e: Effects = {
        speedMult = 1,
        mudBonus = 0,
        cargoSlowdown = Parts.STOCK_CARGO_SLOWDOWN,
        towSlowdown = Parts.STOCK_TOW_SLOWDOWN,
    }
    for _, part in fitted do
        e.speedMult *= part.speedMult or 1
        e.mudBonus += part.mudBonus or 0
        e.cargoSlowdown = math.min(e.cargoSlowdown, part.cargoSlowdown or e.cargoSlowdown)
        e.towSlowdown = math.min(e.towSlowdown, part.towSlowdown or e.towSlowdown)
    end
    return e
end

return Parts
