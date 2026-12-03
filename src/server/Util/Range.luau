--!strict
-- Range (planner Q20): server-side distance check for remotes that stand in for "talk to that stand".
-- World builders tag the part; the check follows the part wherever a builder puts it.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Range = {}

Range.STUDS = 30
Range.SHOP_TAG = "ShopStand" -- BasePart with attribute ShopId
Range.BOARD_TAG = "ContractBoard"

-- True if the player's character is within Range.STUDS of a tagged part in the world. With shopId, only
-- stands carrying that ShopId count. No character or no such part means false.
function Range.near(player: Player, tag: string, shopId: string?): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	for _, inst in CollectionService:GetTagged(tag) do
		if
			inst:IsA("BasePart")
			and inst:IsDescendantOf(Workspace)
			and (shopId == nil or inst:GetAttribute("ShopId") == shopId)
			and (root.Position - inst.Position).Magnitude <= Range.STUDS
		then
			return true
		end
	end
	return false
end

return Range
