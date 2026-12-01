--!strict
-- DataService: session-locked persistence using UpdateAsync.
-- Rules (docs/MASTER_PLAN.md section 15):
--   * Never overwrite a valid save with default data after a failed read.
--   * One server owns a profile at a time (session lock with timeout).
--   * Periodic autosave + save on leave + BindToClose.
--
-- STATUS: first draft, UNTESTED. Needs Studio + live DataStore testing before trusting.
-- Consider replacing with the well-tested ProfileStore library once the schema settles.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Types = require(game.ReplicatedStorage.Shared.Types)

local STORE_NAME = "PlayerData_v1"
local LOCK_TIMEOUT = 600 -- seconds before a stale lock may be stolen
local AUTOSAVE_INTERVAL = 60
local MAX_RETRIES = 5

type Record = {
	data: Types.PlayerData,
	lockJobId: string?,
	lockTime: number,
}

type Session = {
	data: Types.PlayerData,
	dirty: boolean,
	released: boolean,
	ephemeral: boolean?, -- true when running in an unpublished place: nothing is saved
}

-- Created lazily: GetDataStore throws in an unpublished place, so never call it at require time.
local function getStore(): DataStore
	return DataStoreService:GetDataStore(STORE_NAME)
end
local sessions: { [Player]: Session } = {}

local DataService = {}

local function key(player: Player): string
	return "Player_" .. tostring(player.UserId)
end

local function retry<T>(fn: () -> T): (boolean, T | string)
	local lastErr = ""
	for attempt = 1, MAX_RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = tostring(result)
		task.wait(math.min(2 ^ attempt, 10))
	end
	return false, lastErr
end

local function migrate(data: any): Types.PlayerData
	local defaults = Types.defaultPlayerData()
	for k, v in defaults do
		if data[k] == nil then
			data[k] = v
		end
	end
	-- v4: every placed machine gets a stable uid (old saves have none).
	for _, placed in data.plot.placed do
		if placed.uid == nil then
			placed.uid = Types.nextUid(data.plot.placed)
		end
	end
	data.schemaVersion = Types.SCHEMA_VERSION
	return data
end

-- Exposed so Studio dev hooks can test the schema migration on a fake old save.
DataService.migrate = migrate

local function loadProfile(player: Player): Session?
	-- Unpublished place (GameId 0): DataStores are unavailable. Use a throwaway in-memory profile
	-- so Studio testing works. This path never touches the DataStore, so it cannot overwrite saves.
	if game.GameId == 0 then
		warn("[DataService] Unpublished place: using in-memory profile, nothing will be saved")
		local testData = Types.defaultPlayerData()
		testData.money = 5000 -- Studio-only test money so every shop item can be tried
		return {
			data = testData,
			dirty = false,
			released = false,
			ephemeral = true,
		}
	end

	local acquired: Types.PlayerData? = nil
	local locked = false

	local ok = retry(function()
		getStore():UpdateAsync(key(player), function(old: Record?)
			local now = os.time()
			if
				old
				and old.lockJobId
				and old.lockJobId ~= game.JobId
				and now - old.lockTime < LOCK_TIMEOUT
			then
				locked = true
				return nil -- cancel write; someone else owns it
			end
			locked = false
			local record: Record = old
				or { data = Types.defaultPlayerData(), lockJobId = nil, lockTime = 0 }
			record.lockJobId = game.JobId
			record.lockTime = now
			acquired = migrate(record.data)
			record.data = acquired
			return record
		end)
		return true
	end)

	-- Failed read or locked elsewhere: do NOT hand out default data that could later overwrite a real save.
	if not ok or locked or acquired == nil then
		return nil
	end
	return { data = acquired, dirty = false, released = false }
end

local function saveProfile(player: Player, session: Session, release: boolean): boolean
	if session.ephemeral then
		return true
	end
	local ok = retry(function()
		getStore():UpdateAsync(key(player), function(old: Record?)
			if old and old.lockJobId ~= game.JobId then
				return nil -- lost the lock; never write
			end
			return {
				data = session.data,
				lockJobId = if release then nil else game.JobId,
				lockTime = os.time(),
			}
		end)
		return true
	end)
	if ok then
		session.dirty = false
	end
	return ok
end

function DataService.get(player: Player): Types.PlayerData?
	local s = sessions[player]
	return s and s.data or nil
end

function DataService.markDirty(player: Player)
	local s = sessions[player]
	if s then
		s.dirty = true
	end
end

local function onPlayerAdded(player: Player)
	local session = loadProfile(player)
	if not session then
		player:Kick("Could not load your save safely. Please rejoin in a moment.")
		return
	end
	if not player:IsDescendantOf(Players) then
		saveProfile(player, session, true)
		return
	end
	sessions[player] = session
end

-- Hooks that must run BEFORE a player's profile is saved on leave (for example, returning vehicle
-- cargo to the inventory so it is part of the saved data). Each hook gets the player.
local beforeRelease: { (Player) -> () } = {}

function DataService.onBeforeRelease(hook: (Player) -> ())
	table.insert(beforeRelease, hook)
end

function DataService.runBeforeRelease(player: Player)
	for _, hook in beforeRelease do
		local ok, err = pcall(hook, player)
		if not ok then
			warn("[DataService] before-release hook failed:", err)
		end
	end
end

local function onPlayerRemoving(player: Player)
	local session = sessions[player]
	if not session or session.released then
		return
	end
	DataService.runBeforeRelease(player)
	session.released = true
	saveProfile(player, session, true)
	sessions[player] = nil
end

function DataService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for player, session in sessions do
				if session.dirty and not session.released then
					task.spawn(saveProfile, player, session, false)
				end
			end
		end
	end)

	game:BindToClose(function()
		if RunService:IsStudio() then
			return
		end
		for player in sessions do
			task.spawn(onPlayerRemoving, player)
		end
		task.wait(5)
	end)
end

return DataService
