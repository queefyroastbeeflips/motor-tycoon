--!strict
-- Community (DETAILS_BOOK section 13). GROUP_ID is the game's Roblox group: members get the "Crew Member" plate frame
-- on their truck. 0 until Parker creates the group (Creator Hub > Groups); with 0 nobody is checked and nothing
-- breaks. Paste the number from the group's web address.
local Community = {}

Community.GROUP_ID = 0
Community.CREW_FRAME = Color3.fromRGB(255, 205, 60) -- the plate frame colour for group members
Community.CODE_FRAME = Color3.fromRGB(60, 200, 255) -- a frame a future code can give (discovery "plate_code")

return Community
