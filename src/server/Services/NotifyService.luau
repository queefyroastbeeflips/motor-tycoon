--!strict
-- NotifyService: server -> client toast messages.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local NotifyService = {}

function NotifyService.send(player: Player, text: string)
	Remotes.get("Notify"):FireClient(player, text)
end

return NotifyService
