-- Stoa: /stoa test. Fills the party cards, or with "/stoa test raid" a raid
-- grid, with sample players so the layout can be checked without a group.
-- The two share a spot on screen, so only one shows at a time. Out of combat
-- only; /stoa test again puts everything back.
local _, ns = ...
local Stoa = ns.Stoa

local SAMPLE = {
	{ name = "Brunhok", class = "WARRIOR", role = "TANK", power = 0.4, mark = 8, health = 0.62, absorb = 0.18, halved = true, pips = { { "SHLD", "shield" }, { "HEALS HALF", "hostile" }, { "RNW 9" } } },
	{ name = "Thalindra", class = "PRIEST", role = "HEALER", power = 0.82, mark = 1, health = 0.95, pips = { { "INNR FR" } } },
	{ name = "Seren", class = "ROGUE", power = 0.65, health = 0.71, dispel = "magic", pips = { { "MAGIC", "magic" } } },
	{ name = "Velaris", class = "MAGE", power = 0.54, health = 0.78, absorb = 0.1, target = true, pips = { { "WS 4" } } },
	{ name = "Orsun", class = "HUNTER", power = 0.7, health = 0.28, far = true },
	{ name = "Kaelith", class = "WARLOCK", status = "DEAD", coming = "RES", health = 0 },
	{ name = "Aldren", class = "PALADIN", status = "OFFLINE", health = 1 },
	{ name = "Mirelle", class = "DRUID", coming = "SUMMON", health = 1 },
	{ name = "Tovan", class = "SHAMAN", health = 0.84, pips = { { "DISEASE", "disease" } }, dispel = "disease" },
	{ name = "Ysolde", class = "MAGE", health = 0.91 },
	{ name = "Harrow", class = "WARRIOR", health = 1 },
	{ name = "Fennick", class = "ROGUE", health = 0.56, dispel = "magic", pips = { { "MAGIC", "magic" } } },
	{ name = "Brisa", class = "DRUID", health = 1 },
	{ name = "Doran", class = "PALADIN", health = 0.88, absorb = 0.12, pips = { { "SHLD", "shield" } } },
	{ name = "Ilsa", class = "PRIEST", health = 1 },
	{ name = "Quill", class = "HUNTER", health = 1 },
	{ name = "Marrow", class = "WARLOCK", health = 0.39 },
	{ name = "Sable", class = "ROGUE", health = 1 },
	{ name = "Torvin", class = "SHAMAN", health = 0.74 },
	{ name = "Arthilian", class = "MAGE", health = 1 },
}

local LOW_HEALTH = 0.35
-- Slate's thin power line and role chip on the sample cards.
local SAMPLE_POWER = { WARRIOR = "text", ROGUE = "accent" }
local SAMPLE_ROLE = { TANK = { "Tank", "accent" }, HEALER = { "Healer", "health" } }
local GROUPS = 4

local active = false
-- What /stoa test was given, so a change of role can draw it again.
local previewKind
local raidPreview

-- Fills a card with a sample the same way Party:UpdateCard fills a real one.
local function fill(card, sample)
	local UI = Stoa.UI
	card.name:SetText(sample.name)
	local color = Stoa:ClassTint() and RAID_CLASS_COLORS[sample.class]
	if color then
		card.name:SetTextColor(color.r, color.g, color.b)
	else
		card.name:SetTextColor(Stoa:Color("text"))
	end
	local strip = card.style and card.style.strip
	local low = not sample.status and sample.health < (strip and 0.5 or LOW_HEALTH)
	local slate = UI.slate()
	-- Slate shows low health in its red, and marks your target in the accent.
	local lowToken = slate and "hostile" or "danger"
	local lined = slate and card.style and card.style.slateBar
	if card.mp then
		card.mp:SetShown(lined and sample.power ~= nil and not sample.status)
		if card.mp:IsShown() then
			card.mp:SetMinMaxValues(0, 1)
			card.mp:SetValue(sample.power)
			card.mp:SetStatusBarColor(Stoa:Color(SAMPLE_POWER[sample.class] or "mana"))
		end
	end
	if card.role then
		local role = lined and SAMPLE_ROLE[sample.role]
		if role then card.role:Set(role[1], role[2]) else card.role:Hide() end
		card.name:SetPoint("RIGHT", role and card.role or card.percent, "LEFT", -6, 0)
	end
	card.hp:SetMinMaxValues(0, 1)
	card.hp:SetValue(sample.status and 0 or sample.health)
	card.hp:SetStatusBarColor(Stoa:Color(low and lowToken or "health"))
	card.absorb:SetMinMaxValues(0, 1)
	card.absorb:SetValue(sample.absorb or 0)
	UI.setHalved(card.hp, sample.halved and not Stoa.modules.Party:Quiet() or false)
	card.percent:SetText(sample.status and "-" or math.floor(sample.health * 100 + 0.5))
	card.percent:SetTextColor(Stoa:Color(low and lowToken or "text"))

	local pips = {}
	-- Help on its way (a resurrection, a summon) takes the first word.
	local coming = sample.coming
	if sample.status then
		pips[1] = { coming or sample.status, coming and "accent" }
	else
		local quiet = Stoa.modules.Party:Quiet()
		for _, pip in ipairs(sample.pips or {}) do
			if not quiet or (sample.dispel and pip[2] == sample.dispel) then pips[#pips + 1] = pip end
		end
		if low and not quiet then table.insert(pips, 1, { "LOW", lowToken }) end
		if coming then table.insert(pips, 1, { coming, "accent" }) end
	end
	UI.setPips(card, pips)
	-- A sample raid target mark on the card's corner.
	local mark = card.mark
	if mark then
		mark:SetShown(sample.mark ~= nil)
		if sample.mark and mark.SetSpriteSheetCell then
			mark:SetSpriteSheetCell(sample.mark, 4, 4)
			local size = math.max(9, math.min(14, (card:GetHeight() or 40) * 0.36))
			mark:SetSize(size, size)
		end
	end
	if coming then
		UI.cellWord(card, coming, "accent")
	elseif sample.status then
		UI.cellWord(card, sample.status, "muted")
	elseif sample.dispel then
		UI.cellWord(card, sample.pips[1][1], sample.dispel)
	elseif low then
		UI.cellWord(card, "LOW", lowToken)
	end

	card.glow:Clear()
	if UI.stripRest(card, not (sample.status or sample.dispel or low or sample.target)) then
		if low then card.name:SetTextColor(Stoa:Color(lowToken)) end
	elseif sample.dispel then
		local r, g, b = Stoa:Color(sample.dispel)
		card.state:Set(r, g, b)
		card.glow:Set(r, g, b, 0.22)
	elseif low then
		card.state:Set(Stoa:Color(lowToken))
	elseif sample.target then
		if slate then
			local r, g, b = Stoa:Color("accent")
			card.state:Set(r, g, b, 0.4)
		else
			card.state:Set(Stoa:Color("text"))
		end
	else
		card.state:Clear()
	end
	card:SetAlpha(sample.status and 0.42 or (sample.far and 0.6 or 1))
end

local function showParty()
	local party = Stoa.modules.Party
	if not party.cards then return end
	UnregisterStateDriver(party.frame, "visibility")
	party.frame:Show()
	party.frame:SetAlpha(1)
	for i, card in ipairs(party.cards) do
		if card.unit == "player" then
			UnregisterStateDriver(card, "visibility")
		else
			UnregisterUnitWatch(card)
		end
		card.preview = true
		card:Show()
	end
	party:Layout()
	for i, card in ipairs(party.cards) do fill(card, SAMPLE[i]) end
end

local function hideParty()
	local party = Stoa.modules.Party
	if not party.cards then return end
	for _, card in ipairs(party.cards) do
		card.preview = nil
		if card.unit == "player" then
			RegisterStateDriver(card, "visibility", "[group] show; hide")
		else
			card:Hide()
			RegisterUnitWatch(card)
		end
	end
	RegisterStateDriver(party.frame, "visibility", "[group:raid] hide; show")
	party:Layout()
end

-- The raid preview is plain frames drawn by the same code as real cells,
-- laid out the way the real headers would: for healers, compact rows for
-- 20 or two rows of cards for 10; columns of cells for everyone else.
-- Forty players, for healers: two blocks of four groups side by side.
local function showForty(raid)
	raidPreview = raidPreview or {}
	for _, built in pairs(raidPreview) do built:Hide() end
	local size = Stoa.RAID_STYLES.tinyLeft
	local frame = raidPreview.forty
	if not frame then
		frame = CreateFrame("Frame", nil, raid.holder)
		frame.cells = {}
		for group = 1, 8 do
			for slot = 1, 5 do
				local cell = CreateFrame("Button", nil, frame)
				cell:SetSize(size.width, size.height)
				cell.group, cell.slot = group, slot
				Stoa.UI.raidCell(cell, size.style)
				table.insert(frame.cells, cell)
			end
		end
		raidPreview.forty = frame
	end
	local blockWidth = 5 * (size.width + size.gap) - size.gap
	local gap = 16
	frame:SetSize(blockWidth * 2 + gap, 4 * (size.height + size.gap) - size.gap)
	frame:ClearAllPoints()
	frame:SetPoint("TOP", raid.holder, "TOP")
	for i, cell in ipairs(frame.cells) do
		local right = cell.group > 4
		local x = (right and blockWidth + gap or 0) + (cell.slot - 1) * (size.width + size.gap)
		local y = ((cell.group - 1) % 4) * (size.height + size.gap)
		cell:ClearAllPoints()
		cell:SetPoint("TOPLEFT", x, -y)
		cell:Show()
		fill(cell, SAMPLE[(i - 1) % #SAMPLE + 1])
	end
	frame:Show()
end

local function showRaid(ten, forty)
	local raid = Stoa.modules.Raid
	if not raid.holder then return end
	local healer = Stoa:GetRole() == "HEALER"
	if forty and healer then return showForty(raid) end
	local key = ten and (healer and "card" or "wide") or not healer and forty and "tinyLeft" or "cell"
	local size = Stoa.RAID_STYLES[key]
	local groups = ten and 2 or forty and 8 or GROUPS
	raidPreview = raidPreview or {}
	for _, built in pairs(raidPreview) do built:Hide() end
	local frame = raidPreview[key]
	if not frame then
		frame = CreateFrame("Frame", nil, raid.holder)
		frame.cells = {}
		for group = 1, 8 do
			for slot = 1, 5 do
				local cell = CreateFrame("Button", nil, frame)
				cell:SetSize(size.width, size.height)
				cell.group, cell.slot = group, slot
				Stoa.UI.raidCell(cell, size.style)
				table.insert(frame.cells, cell)
			end
		end
		raidPreview[key] = frame
	end
	local across, down = 5, groups
	-- Forty, out of a healer's seat: groups 5-8 in a block under 1-4.
	local stacked = forty and not healer
	local blockHeight = 5 * (size.height + size.gap) - size.gap + 16
	if not healer then across, down = math.min(groups, 4), stacked and 10 or 5 end
	frame:SetSize(across * (size.width + size.gap) - size.gap, down * (size.height + size.gap) - size.gap)
	frame:SetScale(raid:HeaderScale(key))
	frame:ClearAllPoints()
	if healer then
		frame:SetPoint("TOP", raid.holder, "TOP")
	else
		frame:SetPoint("TOPLEFT", raid.holder, "TOPLEFT")
	end
	for i, cell in ipairs(frame.cells) do
		local x, y = cell.slot - 1, cell.group - 1
		if not healer then x, y = y, x end
		local drop = 0
		if stacked and cell.group > 4 then x, drop = x - 4, blockHeight end
		cell:ClearAllPoints()
		cell:SetPoint("TOPLEFT", x * (size.width + size.gap), -y * (size.height + size.gap) - drop)
		cell:SetShown(cell.group <= groups)
		fill(cell, SAMPLE[(i - 1) % #SAMPLE + 1])
	end
	frame:Show()
end

local function hideRaid()
	for _, built in pairs(raidPreview or {}) do built:Hide() end
end

function Stoa:TogglePreview(kind)
	if InCombatLockdown() then
		self:Print("The preview can be shown once combat ends.")
		return
	end
	if active then
		hideParty()
		hideRaid()
		active = false
		self.previewing = nil
		self:Fire("STOA_PREVIEW_CHANGED")
		self:Print("Preview hidden.")
		return
	end
	active = true
	local raid = kind == "raid" or kind == "raid10" or kind == "raid40"
	self.previewing = raid and "raid" or "party"
	self:Fire("STOA_PREVIEW_CHANGED")
	previewKind = kind
	if raid then
		showRaid(kind == "raid10", kind == "raid40")
		self:Print("Showing a sample raid. /stoa test raid10 or raid40 for ten or forty players, /stoa test to hide it; /stoa unlock to move it.")
	else
		showParty()
		self:Print("Showing a sample party. /stoa test raid or raid10 for a raid, /stoa test to hide; /stoa unlock to move it.")
	end
end

Stoa.commands.test = function(rest) Stoa:TogglePreview(rest:lower()) end

-- Entering combat ends the preview, so sample frames never stand in for real
-- ones in a fight.
Stoa:On("PLAYER_REGEN_DISABLED", function()
	if not active then return end
	active = false
	Stoa.previewing = nil
	Stoa:Fire("STOA_PREVIEW_CHANGED")
	hideRaid()
	Stoa:AfterCombat(hideParty)
end)

-- A change of role moves the raid (a healer's rows under the Halo, everyone
-- else's columns on the left): the sample follows, drawn for the new role.
Stoa:On("STOA_ROLE_CHANGED", function()
	if not (active and Stoa.previewing == "raid") then return end
	Stoa:AfterCombat(function()
		C_Timer.After(0, function()
			if not (active and Stoa.previewing == "raid") or InCombatLockdown() then return end
			showRaid(previewKind == "raid10", previewKind == "raid40")
			Stoa:Fire("STOA_PREVIEW_CHANGED")
		end)
	end)
end)
