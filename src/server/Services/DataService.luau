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

local Flags = require(script.Parent.Parent.Flags)
local PlotBackups = require(game.ReplicatedStorage.Shared.Config.PlotBackups)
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
	plotBackups: { PlotBackups.Snapshot }?, -- P-1: last good copies of the plot, newest last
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
-- Release saves that failed every retry (planner Q23). The profile stays here and is retried while the server lives, so
-- a store outage at the moment a player leaves does not drop their progress.
local unsaved: { [string]: Session } = {}

local DataService = {}

DataService.STORE_NAME = STORE_NAME
DataService.UNSAVED_RETRY = 30 -- seconds between tries for a profile whose release save failed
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
	-- v6: yard permission lists.
	data.permissions.allow = data.permissions.allow or {}
	data.permissions.deny = data.permissions.deny or {}
	-- v7: building pieces on the yard.
	data.plot.pieces = data.plot.pieces or {}
	-- v8: car parts held inside building pieces.
	data.plot.pieceParts = data.plot.pieceParts or {}
	-- v17: vehicle wear. Keep only numbers, clamped 0..1; anything else is dropped (never trust a stored value).
	if type(data.wear) ~= "table" then
		data.wear = {}
	end
	for id, w in data.wear do
		if type(id) ~= "string" or type(w) ~= "number" or w ~= w then
			data.wear[id] = nil
		else
			data.wear[id] = math.clamp(w, 0, 1)
		end
	end
	-- C119: Season 1 counters live in the free stats dict (no schema bump). Keep only sane numbers: finite, never
	-- negative (quest_<id> may be -1 = done), and the save-size key count is bounded by the sweep below.
	if type(data.stats) ~= "table" then
		data.stats = defaults.stats
	end
	for k, v in data.stats do
		if type(k) ~= "string" then
			data.stats[k] = nil
		elseif
			string.sub(k, 1, 4) == "pass"
			or string.sub(k, 1, 4) == "crew"
			or string.sub(k, 1, 10) == "skillrank_"
			or string.sub(k, 1, 6) == "quest_"
		then
			if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
				data.stats[k] = nil
			elseif v < 0 and string.sub(k, 1, 6) ~= "quest_" then
				data.stats[k] = 0
			end
		end
	end
	data.schemaVersion = Types.SCHEMA_VERSION
	return data
end

-- Exposed so Studio dev hooks can test the schema migration on a fake old save.
DataService.migrate = migrate

local saveProfile: (player: Player, session: Session, release: boolean) -> boolean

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

	-- Studio only, for playing as a brand new player: set ServerStorage attribute FreshProfile = true before Play.
	-- The profile is in memory, so the real test save is neither read nor written.
	if
		RunService:IsStudio()
		and game:GetService("ServerStorage"):GetAttribute("FreshProfile") == true
	then
		warn("[DataService] FreshProfile: new in-memory profile, nothing will be saved")
		return {
			data = Types.defaultPlayerData(),
			dirty = false,
			released = false,
			ephemeral = true,
		}
	end

	-- Our own release save for this key has not landed yet: report "busy" so loadWithRetry waits.
	if releasing[key(player)] then
		return nil
	end

	-- Rejoin to the server that still holds this player's unsaved profile: that copy is newer than the store.
	local held = unsaved[key(player)]
	if held then
		local k = key(player)
		unsaved[k] = nil
		releasing[k] = true
		local session: Session = { data = held.data, dirty = true, released = false }
		local saved = saveProfile(player, session, false)
		releasing[k] = nil
		if saved or not session.released then
			return session -- written, or the store is still down and we still hold the lock
		end
		-- Another server owns the profile now; its data wins, so load normally below.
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

-- Materials held outside the inventory (truck cargo, bundle crates) live only in memory. Providers report them so an
-- autosave can include them: after a server crash they come back as inventory, the same as on a normal leave. The live
-- profile is never changed, and release saves skip this because the before-release hooks already moved everything back.
local heldProviders: { (Player) -> { [string]: number } } = {}

function DataService.onSnapshot(provider: (Player) -> { [string]: number })
	table.insert(heldProviders, provider)
end

local function withHeld(player: Player, data: Types.PlayerData): Types.PlayerData
	local copy: any = nil
	for _, provider in heldProviders do
		local ok, held = pcall(provider, player)
		if not ok then
			warn("[DataService] snapshot provider failed:", held)
			continue
		end
		for materialId, qty in held :: { [string]: number } do
			if qty > 0 then
				if not copy then
					copy = table.clone(data :: any)
					copy.inventory = table.clone(data.inventory)
				end
				copy.inventory[materialId] = (copy.inventory[materialId] or 0) + qty
			end
		end
	end
	return copy or data
end

function saveProfile(player: Player, session: Session, release: boolean): boolean
	if session.ephemeral then
		return true
	end
	local lostLock = false
	local ok = retry(function()
		getStore():UpdateAsync(key(player), function(old: Record?): Record?
			if not release and session.released then
				return nil -- late autosave after the player left: it must not overwrite the release or a rejoin
			end
			if old and old.lockJobId ~= game.JobId then
				lostLock = true
				return nil -- lost the lock; never write
			end
			local now = os.time()
			local data = if release then session.data else withHeld(player, session.data)
			local okBackup, backups = false, nil
			if Flags.enabled("plotBackups") then
				okBackup, backups = pcall(PlotBackups.take, old, data.plot, now)
			end
			local keep: any = if okBackup then backups else (if old then old.plotBackups else nil) -- flag off or a failure keeps what was there
			return {
				data = data,
				lockJobId = if release then nil else game.JobId,
				lockTime = now,
				plotBackups = keep,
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
		(session :: any).lostLock = true
		return false
	end
	if ok then
		session.dirty = false
	end
	-- On failure the profile stays in memory and dirty, so the next autosave tries again.
	return ok
end

-- Final save of a leaving player's profile. If every retry fails, keep it in `unsaved`.
local function releaseSession(player: Player, session: Session)
	local k = key(player)
	session.released = true
	releasing[k] = true
	local ok = saveProfile(player, session, true) -- never throws: every store call is inside retry's pcall
	releasing[k] = nil
	-- saveProfile returns false both for an outage and for a lost lock; only an outage leaves it dirty and ours.
	if not ok and not (session :: any).lostLock then
		warn("[DataService] release save failed for " .. k .. "; keeping it and retrying")
		pcall(function() -- C81
			require(script.Parent.TelemetryService).report(
				player,
				"saveFailed",
				{ attempts = 1, onRelease = true }
			)
		end)
		unsaved[k] = session
	end
end

-- Tries one held profile again. Does nothing while a load or another retry for the same key is running.
local function retryUnsaved(k: string)
	local session = unsaved[k]
	if not session or releasing[k] then
		return
	end
	releasing[k] = true
	local fakePlayer = { UserId = tonumber(string.match(k, "%d+$")) } :: any
	local ok = saveProfile(fakePlayer, session, true)
	releasing[k] = nil
	if ok or (session :: any).lostLock then
		unsaved[k] = nil
	end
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
		releaseSession(player, session)
		return
	end
	sessions[player] = session
	pcall(function() -- C81 log-only telemetry; never blocks a load
		local T = require(script.Parent.TelemetryService)
		T.joined(player, os.clock())
		local d = session.data :: any
		T.report(player, "sessionStart", {
			tier = tonumber(player:GetAttribute("Tier")) or 0,
			isNew = ((d.stats or {}).totalEarned or 0) == 0,
		})
	end)
end

-- Writes this player's profile now and says whether it landed (trades need to know before they go on).
function DataService.saveNow(player: Player): boolean
	local session = sessions[player]
	if not session or session.released then
		return false
	end
	return saveProfile(player, session, false)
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
	pcall(function() -- C148: log-only session end; never blocks the save
		local T = require(script.Parent.TelemetryService)
		T.report(player, "sessionEnd", {
			minutes = math.floor(T.secondsIn(player, os.clock()) / 60),
			tier = tonumber(player:GetAttribute("Tier")) or 0,
			reason = "left",
		})
		T.left(player)
	end)
	DataService.runBeforeRelease(player)
	releaseSession(player, session)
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

	task.spawn(function()
		while true do
			task.wait(DataService.UNSAVED_RETRY)
			for k in unsaved do
				task.spawn(retryUnsaved, k)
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
		-- Wait until every save finished or the time budget runs out, retrying held profiles as we go.
		local started = os.clock()
		while
			(next(sessions) ~= nil or next(releasing) ~= nil or next(unsaved) ~= nil)
			and os.clock() - started < BIND_TO_CLOSE_BUDGET
		do
			for k in unsaved do
				task.spawn(retryUnsaved, k)
			end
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
			-- A real store keeps copies. Without this, a change to a live profile would look "saved".
			local function copy(value: any): any
				if type(value) ~= "table" then
					return value
				end
				local out = {}
				for k, v in value do
					out[k] = copy(v)
				end
				return out
			end
			DataService.storeOverride = {
				UpdateAsync = function(_self, k: string, fn: (any) -> any)
					calls += 1
					if throwing then
						error("simulated DataStore outage")
					end
					local out = fn(copy(mem[k]))
					if out ~= nil then
						writes += 1
						mem[k] = copy(out)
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
							"[DevData] oldsave version %d money %d uids %s,%s tutorial %s stats %d inv %s plot %d parts %d/%d/%d",
							d.schemaVersion,
							d.money,
							tostring(d.plot.placed[1].uid),
							tostring(d.plot.placed[2].uid),
							tostring(d.tutorial ~= nil and d.tutorial.done ~= nil),
							d.stats.salvageDismantled,
							tostring(d.inventory.SteelScrap),
							#d.plot.placed,
							#d.stash,
							#d.lostFound,
							#d.worldParts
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
			elseif action == "releasefail" or action == "rejoinoutage" or action == "otherlock" then
				-- Q23: the release save fails every retry, then one of three things happens.
				local k = key(fakePlayer)
				local first = loadProfile(fakePlayer)
				if first then
					first.data.money = 31337
					throwing = true
					releaseSession(fakePlayer, first)
					local held = unsaved[k] ~= nil
					if action == "releasefail" then
						throwing = false
						retryUnsaved(k)
						print(
							"[DevData] releasefail held",
							held,
							"money",
							mem[k].data.money,
							"lock freed",
							mem[k].lockJobId == nil,
							"queue empty",
							unsaved[k] == nil
						)
					elseif action == "rejoinoutage" then
						local again = loadProfile(fakePlayer) -- the store is still down
						local during = again and again.data.money
						throwing = false
						if again then
							saveProfile(fakePlayer, again, true)
						end
						print(
							"[DevData] rejoinoutage held",
							held,
							"money on rejoin",
							during,
							"stored after recovery",
							mem[k].data.money
						)
					else
						mem[k] = {
							data = Types.defaultPlayerData(),
							lockJobId = "OTHER-SERVER",
							lockTime = os.time(),
						}
						local theirs = mem[k].data.money
						throwing = false
						retryUnsaved(k)
						print(
							"[DevData] otherlock held",
							held,
							"untouched",
							mem[k].data.money == theirs and mem[k].lockJobId == "OTHER-SERVER",
							"queue empty",
							unsaved[k] == nil
						)
					end
					unsaved[k] = nil
				end
			elseif action == "lateautosave" then
				local s = loadProfile(fakePlayer)
				if s then
					s.data.money = 100
					releaseSession(fakePlayer, s)
					local before = writes
					s.data.money = 1
					saveProfile(fakePlayer, s, false)
					local rec = mem[key(fakePlayer)]
					print(
						"[DevData] lateautosave extra writes",
						writes - before,
						"money",
						rec.data.money,
						"lock freed",
						rec.lockJobId == nil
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
