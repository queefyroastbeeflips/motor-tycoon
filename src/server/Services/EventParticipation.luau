--!strict
-- EventParticipation: who dismantled at least one object of the active world event.
-- Kept in its own tiny module so SalvageService (records) and EventService (pays) do not require each other.

local EventParticipation = {}

local counts: { [string]: { [Player]: number } } = {}

function EventParticipation.reset(eventId: string)
	counts[eventId] = {}
end

function EventParticipation.record(eventId: string, player: Player)
	local forEvent = counts[eventId]
	if not forEvent then
		return -- no such event is running; ignore stale tags
	end
	forEvent[player] = (forEvent[player] or 0) + 1
end

-- Returns the participants (player -> objects dismantled) and clears the event.
function EventParticipation.take(eventId: string): { [Player]: number }
	local forEvent = counts[eventId] or {}
	counts[eventId] = nil
	return forEvent
end

-- Pure payout math (planner item 3): 100 * (1 + 0.5 * (participants - 1)), capped at 400.
function EventParticipation.bonusFor(participants: number): number
	if participants < 1 then
		return 0
	end
	return math.min(400, 100 * (1 + 0.5 * (participants - 1)))
end

-- C185: one results line for the panel, e.g. "Cargo Spill done: 3 players, +$200 each".
function EventParticipation.resultLine(label: string, players: number, bonus: number): string
	if players < 1 or bonus <= 0 then
		return label .. " done: nobody joined"
	end
	return string.format(
		"%s done: %d %s, +$%d each",
		label,
		players,
		if players == 1 then "player" else "players",
		bonus
	)
end

return EventParticipation
