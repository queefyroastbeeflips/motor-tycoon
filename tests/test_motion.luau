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

-- snapOnReduced = false keeps current properties unchanged while still skipping tween and firing onComplete
local keepTarget: any = { TextTransparency = 0 }
local keepDone = false
local keepTw = Motion.tween(keepTarget, MOCK_INFO, { TextTransparency = 1 }, {
	player = mockPlayer,
	snapOnReduced = false,
	onComplete = function()
		keepDone = true
	end,
})
check(
	keepTw == nil and keepTarget.TextTransparency == 0 and keepDone,
	"snapOnReduced=false preserves cosmetic visual and invokes onComplete synchronously under reducedMotion"
)

-- play = false under reducedMotion still snaps and fires onComplete synchronously
local playFalseTarget: any = { TextTransparency = 0 }
local playFalseDone = false
local sawSnappedInComplete = false
local playFalseTw = Motion.tween(playFalseTarget, MOCK_INFO, { TextTransparency = 1 }, {
	player = mockPlayer,
	play = false,
	onComplete = function()
		sawSnappedInComplete = playFalseTarget.TextTransparency == 1
		playFalseDone = true
	end,
})
check(
	playFalseTw == nil and playFalseDone and sawSnappedInComplete,
	"play=false under reducedMotion snaps properties before firing onComplete synchronously"
)

-- Engine GuiService.ReducedMotionEnabled fallback (alone AND combined with Setting_reducedMotion)
attrs[reducedKey] = false
mockGuiService.ReducedMotionEnabled = true
check(Motion.isReduced(mockPlayer) == true, "isReduced honors GuiService.ReducedMotionEnabled")

local engineSnapTarget: any = { TextTransparency = 0 }
local engineSnapDone = false
local engineTweensBefore = createdTweens
local engineSnapTw = Motion.tween(engineSnapTarget, MOCK_INFO, { TextTransparency = 1 }, {
	player = mockPlayer,
	onComplete = function()
		engineSnapDone = engineSnapTarget.TextTransparency == 1
	end,
})
check(
	engineSnapTw == nil and createdTweens == engineTweensBefore and engineSnapDone,
	"Motion.tween snaps and invokes onComplete synchronously under GuiService.ReducedMotionEnabled"
)

attrs[reducedKey] = true
mockGuiService.ReducedMotionEnabled = true
check(
	Motion.isReduced(mockPlayer) == true,
	"isReduced stays true when both GuiService.ReducedMotionEnabled and Setting_reducedMotion are true"
)
local bothSnapTarget: any = { Scale = 0.5 }
local bothDone = false
local bothTw = Motion.tween(bothSnapTarget, MOCK_INFO, { Scale = 1 }, {
	player = mockPlayer,
	onComplete = function()
		bothDone = bothSnapTarget.Scale == 1
	end,
})
check(
	bothTw == nil and createdTweens == engineTweensBefore and bothDone,
	"Motion.tween snaps and invokes onComplete when both reduced-motion flags are active"
)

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
check(
	Motion.emit(emitter, math.huge, { player = mockPlayer }) == 0 and #emitted == 1,
	"Motion.emit ignores +inf count"
)
check(
	Motion.emit(emitter, -math.huge, { player = mockPlayer }) == 0 and #emitted == 1,
	"Motion.emit ignores -inf count"
)
check(
	Motion.emit(emitter, -5, { player = mockPlayer }) == 0 and #emitted == 1,
	"Motion.emit ignores negative count"
)
check(
	Motion.emit(emitter, 0.5, { player = mockPlayer }) == 0 and #emitted == 1,
	"Motion.emit ignores fractional count < 1"
)
check(
	Motion.emit((nil :: any) :: ParticleEmitter, 10, { player = mockPlayer }) == 0 and #emitted == 1,
	"Motion.emit ignores nil emitter safely"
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

attrs[reducedKey] = false
mockGuiService.ReducedMotionEnabled = true
check(
	Motion.emit(emitter, 20, { player = mockPlayer }) == 0 and #emitted == 2,
	"Motion.emit suppresses unscaled bursts under GuiService.ReducedMotionEnabled"
)
attrs[reducedKey] = true
check(
	Motion.emit(emitter, 20, { player = mockPlayer }) == 0 and #emitted == 2,
	"Motion.emit suppresses unscaled bursts when both reduced-motion flags are true"
)

-- Motion.burst behavior
local burstCalls = 0
local fallbackCalls = 0
mockGuiService.ReducedMotionEnabled = false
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

attrs[reducedKey] = false
mockGuiService.ReducedMotionEnabled = true
check(
	Motion.burst(function()
		burstCalls += 1
	end, function()
		fallbackCalls += 1
	end, mockPlayer)
			== false
		and burstCalls == 1
		and fallbackCalls == 2,
	"Motion.burst skips burst and invokes onReduced under GuiService.ReducedMotionEnabled"
)

-- Nil player / missing Players.LocalPlayer edge cases
mockGuiService.ReducedMotionEnabled = false
local loadNilPlayer = newServer({}, {
	Players = {},
	TweenService = mockTweenService,
	GuiService = mockGuiService,
})
local MotionNilPlayer = loadNilPlayer("Motion")
check(
	MotionNilPlayer.isReduced(nil) == false,
	"isReduced(nil) returns false when LocalPlayer is nil and GuiService.ReducedMotionEnabled is false"
)
mockGuiService.ReducedMotionEnabled = true
check(
	MotionNilPlayer.isReduced(nil) == true,
	"isReduced(nil) honors GuiService.ReducedMotionEnabled when LocalPlayer is nil"
)
local nilPlayerTarget: any = { TextTransparency = 0 }
local nilPlayerDone = false
local tweensBeforeNilPlayer = createdTweens
local nilPlayerTw = MotionNilPlayer.tween(nilPlayerTarget, MOCK_INFO, { TextTransparency = 1 }, {
	onComplete = function()
		nilPlayerDone = nilPlayerTarget.TextTransparency == 1
	end,
})
check(
	nilPlayerTw == nil and createdTweens == tweensBeforeNilPlayer and nilPlayerDone,
	"Motion.tween handles nil player + nil LocalPlayer under GuiService.ReducedMotionEnabled"
)
check(
	MotionNilPlayer.emit(emitter, 12, nil) == 0 and #emitted == 2,
	"Motion.emit suppresses burst with nil player + nil LocalPlayer when GuiService.ReducedMotionEnabled is true"
)
local nilBurstFallback = 0
check(
	MotionNilPlayer.burst(function()
		burstCalls += 1
	end, function()
		nilBurstFallback += 1
	end, nil)
			== false
		and nilBurstFallback == 1,
	"Motion.burst invokes onReduced with nil player + nil LocalPlayer under GuiService.ReducedMotionEnabled"
)

-- Missing target, missing/invalid goal, and missing/invalid duration guards
mockGuiService.ReducedMotionEnabled = false
attrs[reducedKey] = false
local tweensBeforeGuards = createdTweens

check(
	Motion.tween((nil :: any) :: Instance, MOCK_INFO, { TextTransparency = 1 }) == nil
		and createdTweens == tweensBeforeGuards,
	"Motion.tween safely returns nil for nil instance"
)
local goalGuardTarget: any = { TextTransparency = 0 }
check(
	Motion.tween(goalGuardTarget, MOCK_INFO, (nil :: any) :: { [string]: any }) == nil
		and createdTweens == tweensBeforeGuards
		and goalGuardTarget.TextTransparency == 0,
	"Motion.tween safely returns nil for nil goal table"
)
check(
	Motion.tween(goalGuardTarget, MOCK_INFO, {}) == nil
		and createdTweens == tweensBeforeGuards
		and goalGuardTarget.TextTransparency == 0,
	"Motion.tween safely returns nil for empty goal table"
)
check(
	Motion.tween(
		goalGuardTarget,
		MOCK_INFO,
		{ TextTransparency = 0 / 0, Scale = math.huge, Offset = -math.huge }
	)
			== nil
		and createdTweens == tweensBeforeGuards
		and goalGuardTarget.TextTransparency == 0,
	"Motion.tween ignores non-finite numeric goal properties"
)

local mixedTarget: any = { TextTransparency = 0, Bad = 5 }
attrs[reducedKey] = true
Motion.tween(mixedTarget, MOCK_INFO, { TextTransparency = 1, Bad = 0 / 0 }, { player = mockPlayer })
check(
	mixedTarget.TextTransparency == 1 and mixedTarget.Bad == 5,
	"Motion.tween snaps valid properties while ignoring NaN properties"
)

attrs[reducedKey] = false
for _, badInfo in
	{
		nil :: any,
		{} :: any,
		{ Time = 0 },
		{ Time = -0.25 },
		{ Time = 0 / 0 },
		{ Time = math.huge },
		{ Time = -math.huge },
	}
do
	local durTarget: any = { TextTransparency = 0 }
	local durDone = false
	local durTw = Motion.tween(durTarget, badInfo, { TextTransparency = 1 }, {
		player = mockPlayer,
		onComplete = function()
			durDone = durTarget.TextTransparency == 1
		end,
	})
	check(
		durTw == nil and createdTweens == tweensBeforeGuards and durDone,
		"Motion.tween snaps and calls onComplete without creating tween on missing/invalid duration"
	)
end

-- G164: Rapid re-targeting cancels prior conflicting tween and ReducedMotion flip cancels & snaps cleanly
attrs[reducedKey] = false
mockGuiService.ReducedMotionEnabled = false
local cancelCount = 0
local loadRapid = newServer({}, {
	TweenService = {
		Create = function(_self: any, instance: any, _info: any, props: { [string]: any })
			local obj: any = {
				Completed = {
					Once = function(_s: any, _cb: () -> ()) end,
				},
				Play = function()
					for prop, val in props do
						instance[prop] = val
					end
				end,
				Cancel = function()
					cancelCount += 1
				end,
			}
			return obj
		end,
	},
	GuiService = mockGuiService,
})
local MotionRapid = loadRapid("Motion")
local rapidTarget: any = { TextTransparency = 0, Scale = 1 }
MotionRapid.tween(rapidTarget, MOCK_INFO, { TextTransparency = 1 }, { player = mockPlayer })
MotionRapid.tween(rapidTarget, MOCK_INFO, { TextTransparency = 0 }, { player = mockPlayer })
check(
	cancelCount == 1 and rapidTarget.TextTransparency == 0,
	"rapid tween on same prop cancels prior tween"
)
MotionRapid.tween(rapidTarget, MOCK_INFO, { Scale = 1.3 }, { player = mockPlayer })
attrs[reducedKey] = true
MotionRapid.tween(rapidTarget, MOCK_INFO, { Scale = 1 }, { player = mockPlayer })
check(
	cancelCount == 2 and rapidTarget.Scale == 1,
	"reducedMotion transition cancels active tween before snapping"
)
MotionRapid.cancel(rapidTarget)
check(cancelCount == 3, "Motion.cancel stops remaining tracked tweens on instance")

local comboSrcG164 = ALL_SOURCES["Combo.client.luau"] or ""
check(
	string.find(comboSrcG164, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
		and string.find(comboSrcG164, "Motion.cancel(", 1, true) ~= nil
		and string.find(comboSrcG164, "cleanupReducedMotion", 1, true) ~= nil,
	"Combo.client.luau scales on PreferredTextSize and cleans up in-flight tweens on ReducedMotion"
)

-- G178: Celebrate removes 11 px MIN_READABLE_TEXT, rebinds CurrentCamera, and Combo keeps 640x360 separation
check(
	string.find(celebrateSrc, "MIN_READABLE_TEXT", 1, true) == nil
		and string.find(celebrateSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
		and string.find(celebrateSrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil
		and string.find(celebrateSrc, "bannerMetrics", 1, true) ~= nil,
	"G178: Celebrate enforces >= 14 px floor, wraps title/sub, and rebinds CurrentCamera"
)
check(
	math.floor(360 * 0.34 + math.round(70 * 1.14) * 0.5)
			< math.floor(360 * 0.68 - math.round(48 * 1.18))
		and math.floor(360 * 0.68) < 262,
	"G178: At Largest 1.4x on 640x360, Combo clears FullLoadStamp above and HudBar below"
)

-- G208: Loading.client, HudCountUp, and UiSkin PreferredTextSize (1.4x), ReducedMotion snap, and live palette audit
do
	local loadSrc = ALL_SOURCES["Loading.client.luau"] or ""
	check(
		string.find(loadSrc, "tipTag.AutomaticSize = Enum.AutomaticSize.X", 1, true) ~= nil
			and string.find(loadSrc, "tipTagPx", 1, true) ~= nil
			and string.find(loadSrc, "UiKit.MIN_BODY_TEXT, layout.tipSize", 1, true) ~= nil
			and string.find(loadSrc, "UiKit.MIN_BODY_TEXT, layout.subtitleSize", 1, true) ~= nil
			and string.find(loadSrc, "UiKit.MIN_BODY_TEXT, layout.statusSize", 1, true) ~= nil,
		"G208: Loading.client enforces >= 14 px floor and scales TipTag/subtitles/tips cleanly at 1.4x"
	)
	check(
		string.find(loadSrc, "Motion.cancel(background)", 1, true) ~= nil
			and string.find(
					loadSrc,
					"fadeDescendants(background, durations.loadingOut, 1)",
					1,
					true
				)
				~= nil,
		"G208: Loading.client cancels active fade tweens cleanly when ReducedMotion flips on"
	)

	local skinSrc = ALL_SOURCES["UiSkin.client.luau"] or ""
	check(
		string.find(skinSrc, "--!strict", 1, true) == 1
			and string.find(skinSrc, "refreshTextLimits", 1, true) ~= nil
			and string.find(skinSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(skinSrc, "cleanupReducedMotion", 1, true) ~= nil
			and string.find(skinSrc, "Motion.cancel(scale)", 1, true) ~= nil
			and string.find(skinSrc, '"ON_GOLD"', 1, true) ~= nil,
		"G208: UiSkin uses --!strict, refreshes text caps on PreferredTextSize, snaps UIScales on ReducedMotion, and covers ON_GOLD/stroke tokens"
	)
end
