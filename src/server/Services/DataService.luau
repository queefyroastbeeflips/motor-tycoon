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

-- Studio (even a published place with API access) uses a separate _TEST store so tests never touch live saves.
local STORE_NAME = if RunService:IsStudio() then "PlayerData_v1_TEST" else "PlayerData_v1"
local LOCK_TIMEOUT = 600 -- seconds before a stale lock may be stolen
local AUTOSAVE_INTERVAL = 60
local BIND_TO_CLOSE_BUDGET = 25 -- seconds; Roblox gives BindToClose 30 s in total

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

local sessions: { [Player]: Session } = {}
-- Keys whose release save is still running. A rejoin to the SAME server passes the lock check (same JobId), so without this
-- it could read the old record and then lose its lock when the release write lands.
local releasing: { [string]: boolean } = {}

local DataService = {}

DataService.STORE_NAME = STORE_NAME
-- Waits between attempts (planner P: 1, 2, 4, 8 s, then give up and keep the profile in memory).
DataService.BACKOFF = { 1, 2, 4, 8 }
-- Studio tests can swap in a fake store with the same UpdateAsync(key, fn) shape.
DataService.storeOverride = nil :: any

-- Created lazily: GetDataStore throws in an unpublished place, so never call it at require time.
local function getStore(): any
	if DataService.storeOverride then
		return DataService.storeOverride
	end
	return DataStoreService:GetDataStore(STORE_NAME)
end

local function key(player: Player): string
	return "Player_" .. tostring(player.UserId)
end

-- Runs fn, retrying with DataService.BACKOFF waits. Returns ok, result-or-error, attempts used.
local function retry<T>(fn: () -> T): (boolean, T | string, number)
	local lastErr = ""
	local attempts = 0
	for i = 0, #DataService.BACKOFF do
		attempts += 1
		local ok, result = pcall(fn)
		if ok then
			return true, result, attempts
		end
		lastErr = tostring(result)
		local waitFor = DataService.BACKOFF[i + 1]
		if waitFor then
			task.wait(waitFor)
		end
	end
	warn("[DataService] gave up after " .. attempts .. " attempts: " .. lastErr)
	return false, lastErr, attempts
end
DataService.retry = retry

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
	if game.GameId == 0 and not DataService.storeOverride then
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

	-- Our own release save for this key has not landed yet: report "busy" so loadWithRetry waits.
	if releasing[key(player)] then
		return nil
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
	local lostLock = false
	local ok = retry(function()
		getStore():UpdateAsync(key(player), function(old: Record?)
			if old and old.lockJobId ~= game.JobId then
				lostLock = true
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
	if lostLock then
		-- Another server owns this profile now; stop saving from here so we never fight over it.
		warn(
			"[DataService] lost the session lock for "
				.. key(player)
				.. "; not saving from this server"
		)
		session.released = true
		return false
	end
	if ok then
		session.dirty = false
	end
	-- On failure the profile stays in memory and dirty, so the next autosave tries again.
	return ok
end

-- Exposed for the Studio DevData hook only.
DataService._loadProfile = loadProfile
DataService._saveProfile = saveProfile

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

-- A fast rejoin or server hop meets the old server's session lock until it finishes saving (a few seconds). Wait and try
-- again instead of kicking at once; only a lock or outage that lasts the whole wait ends in a kick.
DataService.LOAD_ATTEMPTS = 6
DataService.LOAD_WAIT = 5 -- seconds between attempts (6 attempts is about 25 s of waiting)

local function loadWithRetry(player: Player, present: () -> boolean): Session?
	local session = loadProfile(player)
	local attempt = 1
	while not session and attempt < DataService.LOAD_ATTEMPTS and present() do
		attempt += 1
		warn(
			string.format(
				"[DataService] save for %s is locked or unreachable, retry %d of %d",
				tostring(player.Name),
				attempt,
				DataService.LOAD_ATTEMPTS
			)
		)
		task.wait(DataService.LOAD_WAIT)
		if present() then
			session = loadProfile(player)
		end
	end
	return session
end

local function onPlayerAdded(player: Player)
	local session = loadWithRetry(player, function()
		return player:IsDescendantOf(Players)
	end)
	if not session then
		if player:IsDescendantOf(Players) then
			player:Kick("Could not load your save safely. Please rejoin in a moment.")
		end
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
	local k = key(player)
	releasing[k] = true
	saveProfile(player, session, true) -- never throws: every store call is inside retry's pcall
	releasing[k] = nil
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
		-- An unpublished place has nothing to save. A published place opened in Studio does save (to the _TEST store),
		-- so pressing Stop goes through the same path as a real server shutdown.
		if game.GameId == 0 then
			return
		end
		for player in sessions do
			task.spawn(onPlayerRemoving, player)
		end
		-- Wait until every save finished (sessions empties) or the time budget runs out.
		local started = os.clock()
		while next(sessions) ~= nil and os.clock() - started < BIND_TO_CLOSE_BUDGET do
			task.wait(0.5)
		end
	end)

	if RunService:IsStudio() then
		-- DevData(action): runs the real load/save code against a fake store.
		--   "loadfail": every UpdateAsync throws -> load must return nil (player kicked) and write nothing.
		--   "savefail": every UpdateAsync throws -> save retries with backoff then gives up, profile kept.
		--   "roundtrip": in-memory store: load (lock), save, release, load again.
		--   "locked": a record locked by another JobId -> load returns nil and does not write.
		--   "oldsave": a pre-v4 record (no tutorial, placed machines without uid) loads and migrates.
		--   "rejoinrace": rejoin while our own release save is still running must wait and read the new data.
		--   "dump": prints every live profile as JSON (also proves it is serialisable) and the real store name.
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevData"
		dev.Parent = game:GetService("ServerStorage")
		dev.Event:Connect(function(action: string)
			if action == "dump" then
				local HttpService = game:GetService("HttpService")
				for player, session in sessions do
					print(
						"[DevData] dump",
						STORE_NAME,
						player.Name,
						"ephemeral",
						session.ephemeral == true,
						HttpService:JSONEncode(session.data)
					)
				end
				return
			end
			local fakePlayer = { UserId = 999000111 } :: any
			local writes, calls = 0, 0
			local mem: { [string]: any } = {}
			local throwing = action == "loadfail" or action == "savefail"
			DataService.storeOverride = {
				UpdateAsync = function(_self, k: string, fn: (any) -> any)
					calls += 1
					if throwing then
						error("simulated DataStore outage")
					end
					local out = fn(mem[k])
					if out ~= nil then
						writes += 1
						mem[k] = out
					end
					return out
				end,
			}
			local t0 = os.clock()
			if action == "loadfail" then
				local s = loadProfile(fakePlayer)
				print("[DevData] loadfail session", s, "calls", calls, "writes", writes)
			elseif action == "savefail" then
				local session = { data = Types.defaultPlayerData(), dirty = true, released = false }
				local ok = saveProfile(fakePlayer, session :: any, false)
				print(
					string.format(
						"[DevData] savefail ok %s calls %d writes %d dirty %s took %.1fs",
						tostring(ok),
						calls,
						writes,
						tostring(session.dirty),
						os.clock() - t0
					)
				)
			elseif action == "roundtrip" then
				local s = loadProfile(fakePlayer)
				local rec = mem[key(fakePlayer)]
				print("[DevData] load ok", s ~= nil, "lock", rec and rec.lockJobId == game.JobId)
				if s then
					s.data.money = 4242
					s.dirty = true
					saveProfile(fakePlayer, s, true)
					rec = mem[key(fakePlayer)]
					print(
						"[DevData] saved money",
						rec.data.money,
						"released lock",
						rec.lockJobId == nil
					)
					local again = loadProfile(fakePlayer)
					print("[DevData] reload money", again and again.data.money, "writes", writes)
				end
			elseif action == "lockedretry" then
				-- The other server frees the profile after 3 s; a rejoin must wait and then load instead of being kicked.
				mem[key(fakePlayer)] = {
					data = Types.defaultPlayerData(),
					lockJobId = "OTHER-SERVER",
					lockTime = os.time(),
				}
				task.delay(3, function()
					mem[key(fakePlayer)].lockJobId = nil
				end)
				local oldWait = DataService.LOAD_WAIT
				DataService.LOAD_WAIT = 1
				local s = loadWithRetry(fakePlayer :: any, function()
					return true
				end)
				DataService.LOAD_WAIT = oldWait
				print(
					string.format(
						"[DevData] lockedretry session %s took %.1fs",
						tostring(s ~= nil),
						os.clock() - t0
					)
				)
			elseif action == "oldsave" then
				mem[key(fakePlayer)] = {
					data = {
						schemaVersion = 2,
						money = 777,
						inventory = { SteelScrap = 3 },
						unlocks = { tier_1 = true },
						discoveries = {},
						stats = { salvageDismantled = 9, totalEarned = 1600 },
						pendingJobs = {},
						plot = {
							placed = {
								{ machineId = "SortingConveyor", cx = 0, cz = 0, rot = 0 },
								{ machineId = "MetalPress", cx = 4, cz = 0, rot = 0 },
							},
						},
					},
					lockJobId = nil,
					lockTime = 0,
				}
				local s = loadProfile(fakePlayer)
				local d = s and s.data
				if d then
					print(
						string.format(
							"[DevData] oldsave version %d money %d uids %s,%s tutorial %s stats %d",
							d.schemaVersion,
							d.money,
							tostring(d.plot.placed[1].uid),
							tostring(d.plot.placed[2].uid),
							tostring(d.tutorial ~= nil and d.tutorial.done ~= nil),
							d.stats.salvageDismantled
						)
					)
				else
					print("[DevData] oldsave FAILED to load")
				end
			elseif action == "rejoinrace" then
				local first = loadProfile(fakePlayer)
				if first then
					first.data.money = 999
					local slow = DataService.storeOverride.UpdateAsync
					local delayNext = true
					DataService.storeOverride.UpdateAsync = function(
						self,
						k: string,
						fn: (any) -> any
					)
						if delayNext then
							delayNext = false
							task.wait(3)
						end
						return slow(self, k, fn)
					end
					sessions[fakePlayer] = first
					task.spawn(onPlayerRemoving, fakePlayer)
					local oldWait = DataService.LOAD_WAIT
					DataService.LOAD_WAIT = 1
					local again = loadWithRetry(fakePlayer, function()
						return true
					end)
					DataService.LOAD_WAIT = oldWait
					local rec = mem[key(fakePlayer)]
					print(
						string.format(
							"[DevData] rejoinrace reload money %s lock held %s took %.1fs",
							tostring(again and again.data.money),
							tostring(rec.lockJobId == game.JobId),
							os.clock() - t0
						)
					)
				end
			elseif action == "locked" then
				mem[key(fakePlayer)] = {
					data = Types.defaultPlayerData(),
					lockJobId = "OTHER-SERVER",
					lockTime = os.time(),
				}
				local s = loadProfile(fakePlayer)
				print("[DevData] locked session", s, "writes", writes)
			end
			DataService.storeOverride = nil
		end)
	end
end

return DataService
