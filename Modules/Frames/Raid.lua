-- Stoa: raid frames for 10, 20 and the odd 40.
-- Built on Blizzard's secure group header so they fill and sort
-- themselves, even in combat, with the party cards' click-cast bindings.
--
-- Healers keep one rule at every size: your group reads as rows right
-- under the Halo, with the combat bar below them. Ten players are two rows of full party cards; twenty are
-- compact rows of small cells, health filling the cell behind the name;
-- forty are two blocks of smaller cells side by side, groups 1-4 on the
-- left and 5-8 on the right, so the raid stays above the console.
-- Everyone else gets a column per group on the left: the wide cards a
-- size smaller up to ten, then the healers' cells, and past twenty their
-- small cells in two blocks, groups 5-8 under 1-4, a narrow tower in the
-- corner rather than a wall across the screen.
local _, ns = ...
local Stoa = ns.Stoa
local UI = Stoa.UI

local Raid = Stoa:NewModule("Raid", {
	hideBlizzardRaid = true,
})

-- The sizes also live in Raid.xml, which the headers build cells from.
local RAID_STYLES = {
	wide = { width = 168, height = 58, gap = 6, style = "raid", template = "StoaRaidButtonTemplate" },
	card = { width = 176, height = 70, gap = 8, style = "party", template = "StoaRaidCardTemplate" },
	cell = { width = 90, height = 26, gap = 3, style = "cell", template = "StoaRaidCellTemplate" },
	tinyLeft = { width = 78, height = 22, gap = 2, style = "tiny", template = "StoaRaidTinyTemplate", groups = "1,2,3,4" },
	tinyRight = { width = 78, height = 22, gap = 2, style = "tiny", template = "StoaRaidTinyTemplate", groups = "5,6,7,8" },
	-- Forty, out of a healer's seat: the same small cells a little wider,
	-- as the tower has room across, so names keep more of their letters.
	tinyTop = { width = 90, height = 22, gap = 2, style = "tiny", template = "StoaRaidTinyWideTemplate", groups = "1,2,3,4" },
	tinyBottom = { width = 90, height = 22, gap = 2, style = "tiny", template = "StoaRaidTinyWideTemplate", groups = "5,6,7,8" },
}
-- The space between the two forty-player blocks.
local BLOCK_GAP = 16
Stoa.RAID_STYLES = RAID_STYLES
Stoa.RAID_CELL = RAID_STYLES.wide

-- Which header shows, by role. A raid of up to ten has no raid11.
local VISIBILITY = {
	HEALER = {
		wide = "hide",
		card = "[@raid11,exists] hide; [group:raid] show; hide",
		cell = "[@raid21,exists] hide; [@raid11,exists] show; hide",
		tinyLeft = "[@raid21,exists] show; hide",
		tinyRight = "[@raid21,exists] show; hide",
		tinyTop = "hide",
		tinyBottom = "hide",
	},
	OTHER = {
		wide = "[@raid11,exists] hide; [group:raid] show; hide",
		card = "hide",
		cell = "[@raid21,exists] hide; [@raid11,exists] show; hide",
		tinyLeft = "hide",
		tinyRight = "hide",
		tinyTop = "[@raid21,exists] show; hide",
		tinyBottom = "[@raid21,exists] show; hide",
	},
}

-- Everyone but healers: columns standing above the chat and its tabs.
local OTHER_LEFT = 36
local OTHER_ABOVE_CONSOLE = 64
local OTHER_SCALE = 0.8

-- The scale a header wears inside the holder. Out of a healer's seat the
-- holder is a size smaller for the wide cards; the cells are already
-- small, so they stand at their own size, as a healer sees them.
function Raid:HeaderScale(key)
	if Stoa:GetRole() == "HEALER" or key == "wide" or key == "card" then return 1 end
	return 1 / OTHER_SCALE
end

local cells = {}

-- Draws a raid cell. Shared with the /stoa test preview.
function UI.raidCell(cell, styleName)
	UI.unitCard(cell, styleName or "raid")
end

-- Where each look keeps the game's dispel marks (Party:BuildDispelBox):
-- the box's top right from the cell's top right, in the box's own units,
-- and its scale. Cards keep them inside the bottom right corner as the
-- party cards do; the compact cells just left of the percent.
local DISPEL_SPOT = {
	raid = { "BOTTOMRIGHT", -2, 19, 1.3 },
	party = { "BOTTOMRIGHT", -2, 19, 1.5 },
	cell = { "TOPRIGHT", -26, -4, 1 },
	tiny = { "TOPRIGHT", -22, -2, 1 },
}

-- In a fight the game refuses STOA's aura reads, so a cell can't name a
-- debuff you could remove; the game draws its own mark in the cell's box
-- instead. The box follows the cell's unit token (raid3 is whoever is
-- third in the raid), so it is only handed over again when the token
-- changes.
local function followDispel(cell, unit)
	local party = Stoa.modules.Party
	if not (cell.dispelBox and party) or cell.dispelUnit == unit then return end
	party:UnanchorDispel(cell)
	cell.dispelUnit = unit
	if unit then party:AnchorDispel(cell) end
end

-- Called from the XML templates for every cell a header makes. A header
-- may make cells in combat, so this only draws; bindings follow after.
local function onLoad(cell, styleName)
	UI.raidCell(cell, styleName)
	local party, spot = Stoa.modules.Party, DISPEL_SPOT[styleName]
	if party and party.BuildDispelBox and spot then
		xpcall(party.BuildDispelBox, Stoa.catch, party, cell, nil, spot[1], spot[2], spot[3], spot[4])
	end
	cell:SetScript("OnAttributeChanged", function(self, key, value)
		if key == "unit" then
			self.unit = value
			xpcall(followDispel, Stoa.catch, self, value)
			if value then xpcall(Stoa.modules.Party.UpdateCard, Stoa.catch, Stoa.modules.Party, self, true) end
		end
	end)
	cell:SetScript("OnEnter", function(self)
		if not self.unit then return end
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit(self.unit)
		Stoa:AddZoneLine(GameTooltip, self.unit)
		Stoa.modules.Party:Peek("card", true)
	end)
	cell:SetScript("OnLeave", function()
		GameTooltip_Hide()
		Stoa.modules.Party:Peek("card", false)
	end)

	cells[cell] = true
	Stoa:RegisterClickFrame(cell)
end
function StoaRaidButton_OnLoad(cell) onLoad(cell, "raid") end
function StoaRaidCard_OnLoad(cell) onLoad(cell, "party") end
function StoaRaidCell_OnLoad(cell) onLoad(cell, "cell") end
function StoaRaidTiny_OnLoad(cell) onLoad(cell, "tiny") end

function Raid:Build()
	local holder = CreateFrame("Frame", "StoaRaid", UIParent)
	local wide = RAID_STYLES.wide
	holder:SetSize(5 * wide.width + 4 * wide.gap, wide.height)
	holder:SetFrameStrata("LOW")
	self.holder = holder

	self.headers = {}
	for key, size in pairs(RAID_STYLES) do
		local header = CreateFrame("Frame", key == "wide" and "StoaRaidHeader" or nil, holder, "SecureGroupHeaderTemplate")
		header:SetAttribute("template", size.template)
		header:SetAttribute("templateType", "Button")
		header:SetAttribute("showRaid", true)
		header:SetAttribute("showParty", false)
		header:SetAttribute("showPlayer", true)
		header:SetAttribute("groupBy", "GROUP")
		header:SetAttribute("groupingOrder", "1,2,3,4,5,6,7,8")
		if size.groups then header:SetAttribute("groupFilter", size.groups) end
		header:SetAttribute("columnSpacing", size.gap)
		header:SetAttribute("unitsPerColumn", 5)
		header:SetAttribute("maxColumns", 8)
		header.size = size
		self.headers[key] = header
	end
	self.header = self.headers.wide

	self:Place()
	Stoa:RegisterMover("raid", holder, "Raid", { default = function() self:Place() end })
end

-- How far under the Halo the healer's grid reaches while it stands there (a
-- healer in a raid, the grid not moved by hand); nil otherwise. Judged from
-- the raid's size, as Place's visibility rules are: two rows of cards up to
-- ten players, four rows of cells up to twenty, four of the smaller beyond.
function Raid:RowBottom()
	if not (self.enabled and self.holder) or Stoa:HasSavedPosition("raid") then return nil end
	if Stoa:GetRole() ~= "HEALER" or not _G.StoaHalo then return nil end
	local sample = Stoa.previewing == "raid"
	if not sample and not IsInRaid() then return nil end
	local count = sample and 10 or (GetNumGroupMembers and GetNumGroupMembers() or 10)
	local size, rows = RAID_STYLES.card, 2
	if count > 20 then
		size, rows = RAID_STYLES.tinyLeft, 4
	elseif count > 10 then
		size, rows = RAID_STYLES.cell, 4
	end
	return (Stoa.HEALER_ROW_TOP or 40) + rows * size.height + (rows - 1) * size.gap
end

-- Healers: rows centred under the Halo, like the party row. Everyone
-- else: a column per group on the left, the cells sized to the raid as
-- the visibility rules say. Out of combat only.
function Raid:Place()
	local healer = Stoa:GetRole() == "HEALER"
	local visibility = VISIBILITY[healer and "HEALER" or "OTHER"]
	for key, header in pairs(self.headers) do
		local gap = header.size.gap
		header:ClearAllPoints()
		if healer then
			header:SetAttribute("point", "LEFT")
			header:SetAttribute("xOffset", gap)
			header:SetAttribute("yOffset", 0)
			header:SetAttribute("columnAnchorPoint", "TOP")
			if key == "tinyLeft" then
				header:SetPoint("TOPRIGHT", self.holder, "TOP", -BLOCK_GAP / 2, 0)
			elseif key == "tinyRight" then
				header:SetPoint("TOPLEFT", self.holder, "TOP", BLOCK_GAP / 2, 0)
			else
				header:SetPoint("TOP", self.holder, "TOP")
			end
		else
			header:SetAttribute("point", "TOP")
			header:SetAttribute("xOffset", 0)
			header:SetAttribute("yOffset", -gap)
			header:SetAttribute("columnAnchorPoint", "LEFT")
			-- Forty: groups 5-8 stand under 1-4, a full group's height
			-- down, so the lower block never moves as the upper fills.
			local y = key == "tinyBottom" and -(5 * header.size.height + 4 * gap + BLOCK_GAP) or 0
			header:SetPoint("TOPLEFT", self.holder, "TOPLEFT", 0, y)
		end
		header:SetScale(self:HeaderScale(key))
		UnregisterStateDriver(header, "visibility")
		RegisterStateDriver(header, "visibility", visibility[key])
	end
	self.holder:SetScale(healer and 1 or OTHER_SCALE)
	local wide = RAID_STYLES.wide
	if healer then
		self.holder:SetSize(5 * wide.width + 4 * wide.gap, wide.height)
	else
		-- As tall as a full group, so the columns rest on the console.
		self.holder:SetSize(8 * wide.width + 7 * wide.gap, 5 * wide.height + 4 * wide.gap)
	end

	if Stoa:HasSavedPosition("raid") then return end
	self.holder:ClearAllPoints()
	local halo = _G.StoaHalo
	if healer and halo then
		-- Right under the Halo in and out of combat, like the party row, so
		-- it never jumps and stays clear of the action bars at rest. The
		-- combat bar stands below it (Raid:RowBottom).
		self.holder:SetPoint("TOP", halo, "BOTTOM", 0, -(Stoa.HEALER_ROW_TOP or 40))
	elseif healer then
		self.holder:SetPoint("TOP", UIParent, "CENTER", 0, -260)
	else
		local console = Stoa:IsModuleEnabled("Grimoire") and Stoa.modules.Grimoire:OpenHeight() or 0
		self.holder:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", OTHER_LEFT / OTHER_SCALE, (console + OTHER_ABOVE_CONSOLE) / OTHER_SCALE)
	end
end

local function eachCellFor(unit, fn)
	for cell in pairs(cells) do
		-- Unit events fire for every token, raidN included, so names match.
		if cell.unit == unit and cell:IsVisible() then fn(cell) end
	end
end

local function hideBlizzardRaid()
	if CompactRaidFrameContainer then CompactRaidFrameContainer:SetParent(UI.hidden) end
end

function Raid:OnEnable()
	self:Build()
	if self.db.hideBlizzardRaid then
		Stoa:AfterCombat(function() xpcall(hideBlizzardRaid, Stoa.catch) end)
	end

	local party = Stoa.modules.Party
	-- In a raid one unit can fire a dozen events in a moment (every aura,
	-- every hit), so they're gathered and each cell is drawn once a tenth
	-- of a second at most.
	local dirty = {}
	for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_FLAGS", "UNIT_CONNECTION", "UNIT_AURA", "UNIT_ABSORB_AMOUNT_CHANGED",
		"INCOMING_RESURRECT_CHANGED", "INCOMING_SUMMON_CHANGED" }) do
		Stoa:On(event, function(unit)
			if unit and IsInRaid() then dirty[unit] = true end
		end)
	end
	Stoa:NewTicker(0.1, function()
		if not next(dirty) then return end
		for unit in pairs(dirty) do
			eachCellFor(unit, function(cell) party:UpdateCard(cell) end)
		end
		wipe(dirty)
	end)
	Stoa:On("GROUP_ROSTER_UPDATE", function()
		for cell in pairs(cells) do
			if cell.unit then party:UpdateCard(cell) end
		end
	end)
	local function updateAll(snap)
		for cell in pairs(cells) do
			if cell.unit and cell:IsVisible() then party:UpdateCard(cell, snap == true) end
		end
	end
	Stoa:On("PLAYER_TARGET_CHANGED", updateAll)
	Stoa:On("STOA_THEME_CHANGED", updateAll)
	Stoa:On("RAID_TARGET_UPDATE", function()
		for cell in pairs(cells) do
			if cell.unit then party:UpdateMark(cell) end
		end
	end)
	-- Buff timers count down. Each pass also sets every bar straight to its
	-- value, so a bar can never stay behind its number (after a wipe the
	-- cards read 100 over empty bars, even past a /reload).
	Stoa:NewTicker(1, function()
		if IsInRaid() then updateAll(true) end
	end)
	Stoa:On("STOA_ROLE_CHANGED", function()
		Stoa:AfterCombat(function() self:Place() end)
	end)
	Stoa:On("STOA_COMBAT_LAYOUT", function()
		if not InCombatLockdown() then self:Place() end
	end)

	Stoa:NewTicker(0.3, function()
		if not IsInRaid() then return end
		for cell in pairs(cells) do
			if cell.unit then party:UpdateRange(cell) end
		end
	end)
end

-- /stoa raidprobe: what the shown raid cells are drawing, for the case
-- where a cell keeps its bar but loses its panel and words.
local function says(fn, ...)
	local ok, a, b, c, d = pcall(fn, ...)
	if not ok then return "err" end
	local out = {}
	for _, v in ipairs({ a, b, c, d }) do
		out[#out + 1] = Stoa:IsSecret(v) and "secret" or type(v) == "number" and string.format("%.2f", v) or tostring(v)
	end
	return table.concat(out, ",")
end
Stoa.commands.raidprobe = function()
	local n = 0
	for cell in pairs(cells) do
		if cell.unit and cell:IsVisible() and n < 3 then
			n = n + 1
			local name, fill = cell.name, cell.stoaSurface
			Stoa:Print(string.format("%s a=%s eff=%s lvl=%s hp=%s gone=%s", cell.unit, says(cell.GetAlpha, cell),
				says(cell.GetEffectiveAlpha, cell), says(cell.GetFrameLevel, cell), says(cell.hp.GetFrameLevel, cell.hp), tostring(cell.gone)))
			Stoa:Print(string.format("  name vis=%s a=%s text=%s font=%s", says(name.IsVisible, name), says(name.GetAlpha, name),
				says(name.GetText, name), says(name.GetFont, name)))
			if fill then
				Stoa:Print(string.format("  fill vis=%s a=%s tex=%s col=%s", says(fill.IsVisible, fill), says(fill.GetAlpha, fill),
					says(fill.GetTexture, fill), says(fill.GetVertexColor, fill)))
			end
			if cell.HasSecretAspect and Enum.SecretAspect then
				Stoa:Print("  secret alpha=" .. says(cell.HasSecretAspect, cell, Enum.SecretAspect.Alpha))
			end
		end
	end
	if n == 0 then Stoa:Print("No raid cells showing.") end
end
