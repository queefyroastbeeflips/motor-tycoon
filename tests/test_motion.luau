-- Offline reduced-motion tests (G39):
-- 1. Scans ALL_CLIENT_SOURCES so every TweenService / :Emit call in src/client routes through Motion.luau.
-- 2. Verifies Motion.isReduced, Motion.tween, Motion.emit, and Motion.burst behavior under normal vs reduced motion.

local ALL_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES

check(typeof(ALL_SOURCES) == "table", "ALL_CLIENT_SOURCES injected by run_tests")

-- 1. Source enforcement: NO client file outside Motion.luau may touch TweenService or :Emit directly.
local checkedFiles = 0
local directViolations: { string } = {}

for filename, source in ALL_SOURCES do
	checkedFiles += 1
	if filename ~= "Motion.luau" then
		if string.find(source, "TweenService", 1, true) ~= nil then
			table.insert(directViolations, filename .. " directly references TweenService")
		end
		if string.find(source, ":Emit(", 1, true) ~= nil then
			table.insert(directViolations, filename .. " directly calls :Emit(")
		end
	end
end

check(checkedFiles >= 20, "scanned all src/client/*.luau modules and scripts")
check(ALL_SOURCES["Motion.luau"] ~= nil, "Motion.luau exists in ALL_CLIENT_SOURCES")
check(
	#directViolations == 0,
	"all client tweens and emits route through Motion.luau: "
		.. table.concat(directViolations, "; ")
)

-- Verify key client scripts explicitly wire Motion (including celebrate burst).
local celebrateSrc = ALL_SOURCES["Celebrate.client.luau"] or ""
check(
	string.find(celebrateSrc, "Motion.burst", 1, true) ~= nil
		and string.find(celebrateSrc, "Motion.tween", 1, true) ~= nil,
	"Celebrate.client.luau routes banner tweens and confetti burst through Motion"
)
local fxPlayerSrc = ALL_SOURCES["FxPlayer.luau"] or ""
check(
	string.find(fxPlayerSrc, "Motion.emit", 1, true) ~= nil
		and string.find(fxPlayerSrc, "Motion.tween", 1, true) ~= nil,
	"FxPlayer.luau routes emit and popup tweens through Motion"
)
local initSrc = ALL_SOURCES["init.client.luau"] or ""
check(
	string.find(initSrc, "Motion.emit", 1, true) ~= nil
		and string.find(initSrc, "Motion.tween", 1, true) ~= nil,
	"init.client.luau routes toasts and spark burst through Motion"
)

-- 2. Runtime tests with mocked TweenService, GuiService, and Player attribute.
local createdTweens = 0
local playedTweens = 0
local completeCallbacks: { () -> () } = {}

local mockTweenService = {
	Create = function(_self: any, instance: any, _info: any, props: { [string]: any })
		createdTweens += 1
		local doneCbs: { () -> () } = {}
		local tweenObj: any = {}
		tweenObj.Completed = {
			Once = function(_s: any, cb: () -> ())
				table.insert(doneCbs, cb)
				table.insert(completeCallbacks, cb)
			end,
		}
		tweenObj.Play = function()
			playedTweens += 1
			for prop, val in props do
				instance[prop] = val
			end
		end
		tweenObj.Cancel = function() end
		return tweenObj
	end,
}

local mockGuiService: { [string]: any } = {
	ReducedMotionEnabled = false,
}

local attrs: { [string]: any } = {}
local mockPlayer: any = {
	GetAttribute = function(_self: any, key: string)
		return attrs[key]
	end,
}

local load = newServer({}, {
	TweenService = mockTweenService,
	GuiService = mockGuiService,
})
local Motion = load("Motion")
local Settings = load("Settings")

local reducedKey = Settings.ATTR .. "reducedMotion"
local MOCK_INFO = ({ Time = 0.2 } :: any) :: TweenInfo

-- Default off
attrs[reducedKey] = false
mockGuiService.ReducedMotionEnabled = false
check(
	Motion.isReduced(mockPlayer) == false,
	"isReduced false when user setting and OS flag are off"
)

local frame: any = { TextTransparency = 0, Position = UDim2.new(0, 0, 0, 0) }
local ranComplete = false
local tw = Motion.tween(frame, MOCK_INFO, { TextTransparency = 1 }, {
	player = mockPlayer,
	onComplete = function()
		ranComplete = true
	end,
})
check(
	tw ~= nil and createdTweens == 1 and playedTweens == 1,
	"Motion.tween creates and plays when motion on"
)
check(not ranComplete, "onComplete waits for Completed:Once while tweening")
completeCallbacks[1]()
check(ranComplete and frame.TextTransparency == 1, "onComplete runs cleanly when tween completes")

-- User setting ON
attrs[reducedKey] = true
check(Motion.isReduced(mockPlayer) == true, "isReduced true when Settings.reducedMotion enabled")

local snapTarget: any = { TextTransparency = 0, Scale = 0.9 }
local snapDone = false
local snapTween = Motion.tween(snapTarget, MOCK_INFO, { TextTransparency = 1, Scale = 1 }, {
	player = mockPlayer,
	onComplete = function()
		snapDone = true
	end,
})
check(snapTween == nil, "Motion.tween returns nil under reducedMotion")
check(createdTweens == 1, "Motion.tween skips TweenService:Create under reducedMotion")
check(
	snapTarget.TextTransparency == 1 and snapTarget.Scale == 1 and snapDone,
	"Motion.tween snaps final properties and invokes onComplete under reducedMotion"
)

-- snapOnReduced = false keeps current properties unchanged while still skipping tween
local keepTarget: any = { TextTransparency = 0 }
Motion.tween(keepTarget, MOCK_INFO, { TextTransparency = 1 }, {
	player = mockPlayer,
	snapOnReduced = false,
})
check(
	keepTarget.TextTransparency == 0,
	"snapOnReduced=false preserves cosmetic visual under reducedMotion"
)

-- Engine GuiService.ReducedMotionEnabled fallback
attrs[reducedKey] = false
mockGuiService.ReducedMotionEnabled = true
check(Motion.isReduced(mockPlayer) == true, "isReduced honors GuiService.ReducedMotionEnabled")

-- Motion.emit behavior
local emitted = {}
local emitter: any = {
	Emit = function(_self: any, count: number)
		table.insert(emitted, count)
	end,
}

mockGuiService.ReducedMotionEnabled = false
attrs[reducedKey] = false
check(
	Motion.emit(emitter, 14, { player = mockPlayer }) == 14 and #emitted == 1 and emitted[1] == 14,
	"Motion.emit passes full count when motion on"
)
check(
	Motion.emit(emitter, 0, { player = mockPlayer }) == 0 and #emitted == 1,
	"Motion.emit ignores zero count"
)
check(
	Motion.emit(emitter, 0 / 0, { player = mockPlayer }) == 0 and #emitted == 1,
	"Motion.emit ignores NaN count"
)

attrs[reducedKey] = true
check(
	Motion.emit(emitter, 40, { player = mockPlayer }) == 0 and #emitted == 1,
	"Motion.emit suppresses unscaled bursts under reducedMotion"
)
check(
	Motion.emit(emitter, 4, { player = mockPlayer, alreadyScaled = true }) == 4 and #emitted == 2,
	"Motion.emit honors alreadyScaled counts from FxConfig"
)

-- Motion.burst behavior
local burstCalls = 0
local fallbackCalls = 0
attrs[reducedKey] = false
check(
	Motion.burst(function()
		burstCalls += 1
	end, function()
		fallbackCalls += 1
	end, mockPlayer)
			== true
		and burstCalls == 1
		and fallbackCalls == 0,
	"Motion.burst executes callback when motion on"
)

attrs[reducedKey] = true
check(
	Motion.burst(function()
		burstCalls += 1
	end, function()
		fallbackCalls += 1
	end, mockPlayer)
			== false
		and burstCalls == 1
		and fallbackCalls == 1,
	"Motion.burst skips burst and invokes onReduced under reducedMotion"
)
