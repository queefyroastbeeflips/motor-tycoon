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

return EventParticipation
