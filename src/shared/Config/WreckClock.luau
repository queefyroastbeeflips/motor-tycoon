--!strict
-- C40: the clock rules for time-gated wrecks, as pure functions of Lighting.ClockTime (0-24) so tests can call them.
local WreckClock = {}

WreckClock.NIGHT_START = 20
WreckClock.NIGHT_END = 5
WreckClock.RADIO_START = 2.5
WreckClock.RADIO_END = 3.5

function WreckClock.isNight(t: number): boolean
	return t >= WreckClock.NIGHT_START or t < WreckClock.NIGHT_END
end

function WreckClock.inRadioWindow(t: number): boolean
	return t >= WreckClock.RADIO_START and t < WreckClock.RADIO_END
end

return WreckClock
