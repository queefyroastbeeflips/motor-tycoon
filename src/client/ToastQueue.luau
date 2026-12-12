--!strict
-- Bound pending notices so a burst cannot leave the HUD reading out stale messages.
local ToastQueue = {}
ToastQueue.MAX_PENDING = 3

function ToastQueue.push(pending: { string }, active: string?, text: string): boolean
	if text == "" or text == active or table.find(pending, text) then
		return false
	end
	if #pending >= ToastQueue.MAX_PENDING then
		table.remove(pending, 1)
	end
	table.insert(pending, text)
	return true
end

function ToastQueue.tone(text: string): "positive" | "warning" | "neutral"
	local lower = string.lower(text)
	-- FULL LOAD is a reward. Ordinary cargo refusal messages can also contain "full".
	if string.sub(lower, 1, 9) == "full load" then
		return "positive"
	end
	for _, word in { "not enough", "can't", "cannot", "full", "too far", "failed", "expired" } do
		if string.find(lower, word, 1, true) then
			return "warning"
		end
	end
	for _, word in
		{ "+$", "sold", "unlocked", "complete", "delivered", "bought", "purchased", "paid" }
	do
		if string.find(lower, word, 1, true) then
			return "positive"
		end
	end
	return "neutral"
end

return ToastQueue
