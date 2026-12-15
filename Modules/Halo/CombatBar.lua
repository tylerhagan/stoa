-- Stoa: the combat bar.
-- In combat the console folds away and a compact row of your main bar's
-- spells sits under the Halo, close to your eyes: rounded icons, the key
-- small in each one's top corner, a sweep for cooldowns, dimmed when you
-- can't use them.
--
-- The buttons are Stoa's own secure action buttons pointing at the same
-- action slots as Blizzard's main bar, so your keybinds keep working on
-- Blizzard's buttons and a click here casts the same spell. The row follows
-- the main bar's page, so a transform or vehicle shows its own spells.
-- Which buttons rest in the row is worked out out of combat; the game
-- shows the row only in combat.
--
-- One or two more rows can follow from the bottom-left and bottom-right
-- bars, the same size and on the same columns as the first, so the rows
-- read as one grid. Long cooldowns sit dim until they're ready.
local _, ns = ...
local Stoa = ns.Stoa
local UI = Stoa.UI

local Bar = Stoa:NewModule("CombatBar", { count = 12, rows = "2", healerRows = "1", nextPress = "stoa" })
-- Each spec keeps its own number of rows.
Stoa:SpecSettings(Bar, { "rows", "healerRows" })

local SIZE = 38
local GAP = 8
local TOP = -74
-- The space between a healer's group rows and the bar under them.
local ROWS_GAP = 18
-- Rows after the main bar: the bar each one mirrors (as its page of action
-- slots and its key bindings) and its button size.
local EXTRA_ROWS = {
	{ page = 6, binding = "MULTIACTIONBAR1BUTTON", size = SIZE, gap = GAP },
	{ page = 5, binding = "MULTIACTIONBAR2BUTTON", size = SIZE, gap = GAP },
}
-- The space between rows (the keys sit inside the buttons).
local KEY_ROOM = GAP
-- A cooldown longer than this dims its button until it's ready.
local LONG_COOLDOWN = 30
local WAITING_ALPHA = 0.38
local MASK = UI.MEDIA .. "Textures\\ButtonMask"

-- Newer clients keep the action API under C_ActionBar.
local function api(name)
	return (C_ActionBar and C_ActionBar[name]) or _G[name]
end
local HasAction = api("HasAction")
local GetActionTexture = api("GetActionTexture")
local IsUsableAction = api("IsUsableAction")
local IsActionInRange = api("IsActionInRange")
local GetActionCount = api("GetActionCount")
local GetActionInfo = api("GetActionInfo")

local plain = Stoa.safe.plain

-- "SHIFT-Q" reads as the Shift key's arrow (a drawn glyph) and Q; Ctrl
-- and Alt keep short letters ("c-", "a-").
local SHIFT = Stoa.UI.SHIFT
local function shortKey(key)
	if type(key) ~= "string" then return "" end
	key = key:gsub("SHIFT%-", SHIFT):gsub("CTRL%-", "c-"):gsub("ALT%-", "a-")
	key = key:gsub("BUTTON", "M"):gsub("MOUSEWHEELUP", "WU"):gsub("MOUSEWHEELDOWN", "WD")
	return key
end

-- The main bar's page, as Blizzard's own main bar picks it: a transform,
-- vehicle or possession brings its own page, as do stances and bar paging.
-- An attribute driver keeps it current in combat with no secure code.
local function pageConditions()
	local function index(name, fallback)
		local fn = api(name)
		return tonumber(plain(fn and fn())) or fallback
	end
	local override = index("GetOverrideBarIndex", 14)
	local vehicle = index("GetVehicleBarIndex", 12)
	local temp = index("GetTempShapeshiftBarIndex", 13)
	return ("[overridebar] %d; [vehicleui] %d; [possessbar] %d; [shapeshift] %d; "
		.. "[bonusbar:5] 11; [bonusbar:1] 7; [bonusbar:2] 8; [bonusbar:3] 9; [bonusbar:4] 10; "
		.. "[bar:2] 2; [bar:3] 3; [bar:4] 4; [bar:5] 5; [bar:6] 6; 1"):format(override, vehicle, vehicle, temp)
end

-- While one of these is up the page is swapped for the transform's own.
local SWAPPED = "[combat,overridebar][combat,vehicleui][combat,possessbar][combat,shapeshift][combat,bonusbar:5] show; hide"
local RESTING = "[overridebar][vehicleui][possessbar][shapeshift][bonusbar:5] hide; [combat] show; hide"
-- Pages past the six bars belong to a transform, vehicle or possession.
local LAST_BAR_PAGE = 10

function Bar:Page()
	return tonumber((self.pager:GetAttribute("actionpage"))) or 1
end

-- The page the main bar rests on once a transform ends: a stance's own page
-- (a warrior's stances, a druid's forms, a rogue's stealth: bonus bars 1-4,
-- pages 7-10) or the paged bar.
local function restingPage()
	local offset = GetBonusBarOffset and tonumber(plain(GetBonusBarOffset())) or 0
	if offset >= 1 and offset <= 4 then return 6 + offset end
	local GetPage = api("GetActionBarPage")
	return tonumber(plain(GetPage and GetPage())) or 1
end

-- When slot i of the main row holds a spell on another stance's page than
-- the one it rests on now, as driver conditions, so a stance swapped in a
-- fight brings its own spells: "[combat,bonusbar:2]".
local function otherStances(i, page, has)
	local GetForms = GetNumShapeshiftForms
	if not (GetForms and (tonumber(plain(GetForms())) or 0) > 0) then return "" end
	local when = ""
	for offset = 1, 4 do
		if 6 + offset ~= page and has(i, 6 + offset) then
			when = when .. ("[combat,bonusbar:%d]"):format(offset)
		end
	end
	-- Out of a form (a druid back in caster form) the paged bar returns.
	if page > 6 then
		local GetPage = api("GetActionBarPage")
		local bar = tonumber(plain(GetPage and GetPage())) or 1
		if has(i, bar) then when = when .. "[combat,nobonusbar]" end
	end
	return when
end

function Bar:MakeButton(name, parent, size)
	local button = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
	button:SetFrameStrata("LOW")
	button:SetSize(size, size)
	button.size = size
	-- Both: the game acts on the press or the release depending on the
	-- "cast on key down" setting and ignores the other, so a click casts
	-- once either way. Up alone did nothing with that setting on.
	button:RegisterForClicks("AnyUp", "AnyDown")
	button:Hide()

	-- An outline behind the button for the suggested next press.
	local nextRing = button:CreateTexture(nil, "BACKGROUND", nil, -8)
	nextRing:SetPoint("TOPLEFT", -3, 3)
	nextRing:SetPoint("BOTTOMRIGHT", 3, -3)
	nextRing:SetTexture(MASK)
	UI.tint(nextRing, "accent")
	nextRing:Hide()
	button.nextRing = nextRing

	UI.roundPanel(button, 0.9)
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetAllPoints()
	icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local mask = button:CreateMaskTexture()
	mask:SetAllPoints()
	mask:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	icon:AddMaskTexture(mask)
	button.icon = icon

	local highlight = button:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetAllPoints()
	highlight:SetColorTexture(1, 1, 1, 0.15)
	highlight:AddMaskTexture(mask)

	-- Lit while the game holds the press for later: an attack queued for
	-- the next swing (Raptor Strike, Heroic Strike), a spell waiting for
	-- its target, auto attack while it runs. Without it a key press on
	-- such a spell showed nothing until the swing landed.
	local queued = button:CreateTexture(nil, "OVERLAY")
	queued:SetAllPoints()
	queued:SetColorTexture(1, 1, 1, 0.32)
	queued:SetBlendMode("ADD")
	queued:AddMaskTexture(mask)
	queued:Hide()
	button.queued = queued

	local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	cooldown:SetAllPoints()
	cooldown:SetSwipeTexture(MASK)
	cooldown:SetDrawEdge(false)
	cooldown:SetDrawBling(false)
	button.cooldown = cooldown
	-- A long cooldown finishing brings its button back up.
	cooldown:HookScript("OnCooldownDone", function()
		button.waiting = nil
		Bar.RefreshAlpha(button)
	end)

	local count = UI.text(button, "sans", Stoa.typeSize.caption, "text", "RIGHT")
	count:SetPoint("BOTTOMRIGHT", 1, 1)
	Stoa:SetFont(count, "sans", Stoa.typeSize.caption, "OUTLINE")
	button.count = count
	-- The key sits small in the top corner, so rows stay close together.
	local key = UI.text(button, "sans", Stoa.typeSize.caption, "text", "RIGHT")
	key:SetPoint("TOPRIGHT", -2, -2)
	Stoa:SetFont(key, "sans", Stoa.typeSize.caption, "OUTLINE")
	key:SetAlpha(0.85)
	button.key = key

	button:SetScript("OnEnter", function(own)
		if own.slot then
			GameTooltip_SetDefaultAnchor(GameTooltip, own)
			GameTooltip:SetAction(own.slot)
		end
	end)
	button:SetScript("OnLeave", GameTooltip_Hide)
	return button
end

-- The default spot: under the Halo, or mid-screen until the Halo exists.
function Bar:PlaceAnchor()
	local anchor, halo = self.anchor, _G.StoaHalo
	anchor:ClearAllPoints()
	if halo then
		-- Under the healer's party row or raid grid when it stands under
		-- the Halo.
		local under = Stoa.HealerRowBottom and Stoa:HealerRowBottom()
		local top = under and -(under + ROWS_GAP) or TOP
		self.shift = TOP - top
		anchor:SetPoint("TOP", halo, "BOTTOM", 0, top)
	else
		anchor:SetPoint("TOP", UIParent, "CENTER", 0, -40 + TOP)
	end
	self.anchored = halo ~= nil
end

-- The healer row came, went or changed height: out of combat the bar takes
-- its place under it again, and what hangs under the bar follows.
function Bar:Reanchor()
	if InCombatLockdown() or not self.anchor or Stoa:HasSavedPosition("combatbar") then return end
	local before = self.shift or 0
	self:PlaceAnchor()
	if (self.shift or 0) ~= before then Stoa:Fire("STOA_COMBAT_LAYOUT", Stoa:CombatLayout()) end
end

function Bar:Build()
	local pager = CreateFrame("Frame", "StoaCombatBarPager", UIParent)
	RegisterAttributeDriver(pager, "actionpage", pageConditions())
	pager:HookScript("OnAttributeChanged", function(_, name)
		if name == "actionpage" then self:UpdateAll() end
	end)
	self.pager = pager

	-- The rows hang from this frame, so one mover shifts the whole bar. By
	-- default it sits under the Halo, where the rows always went.
	local anchor = CreateFrame("Frame", "StoaCombatBarAnchor", UIParent)
	anchor:SetSize(12 * SIZE + 11 * GAP, SIZE)
	anchor:SetFrameStrata("LOW")
	self.anchor = anchor
	self:PlaceAnchor()
	Stoa:RegisterMover("combatbar", anchor, "Combat bar", { default = function() self:PlaceAnchor() end })

	self.buttons, self.all = {}, {}
	for i = 1, 12 do
		local button = self:MakeButton("StoaCombatButton" .. i, pager, SIZE)
		-- Button i acts on slot i of whatever page the pager holds.
		button:SetID(i)
		button:SetAttribute("type", "action")
		button:SetAttribute("useparent-actionpage", true)
		button.binding = "ACTIONBUTTON" .. i
		self.buttons[i] = button
		self.all[#self.all + 1] = button
	end

	-- The extra rows point at fixed slots, so no paging.
	self.extra = {}
	for r, row in ipairs(EXTRA_ROWS) do
		local buttons = {}
		for i = 1, 12 do
			local button = self:MakeButton(("StoaCombatRow%dButton%d"):format(r + 1, i), UIParent, row.size)
			button.fixed = i + (row.page - 1) * 12
			button:SetAttribute("type", "action")
			button:SetAttribute("action", button.fixed)
			button.binding = row.binding .. i
			buttons[i] = button
			self.all[#self.all + 1] = button
		end
		self.extra[r] = buttons
	end
end

-- How many rows show in combat: healers keep their eyes on the group, so
-- they default to one.
function Bar:RowCount()
	local wanted = Stoa:GetRole() == "HEALER" and self.db.healerRows or self.db.rows
	return math.max(1, math.min(#EXTRA_ROWS + 1, tonumber(wanted) or 1))
end

-- Out of combat only: lays out the buttons the current page fills, centred
-- under the Halo, to show in combat. At rest the others wait to the right
-- and show only while a transform swaps the page; while transformed, the
-- transform's spells sit centred and your resting ones wait to the right
-- for when it ends. Empty buttons fade out either way.
function Bar:Layout()
	local halo = _G.StoaHalo
	if not halo or InCombatLockdown() then return end
	if not self.anchored and not Stoa:HasSavedPosition("combatbar") then self:PlaceAnchor() end
	-- At rest the row shows the page the pager holds, a stance's page
	-- included: reading the paged bar there (page 1 for a warrior in Battle
	-- Stance) left out every spell only the stance's page held.
	local page = self:Page()
	local swapped = page > LAST_BAR_PAGE
	local base = swapped and restingPage() or page
	local function has(i, onPage) return plain(HasAction(i + (onPage - 1) * 12)) end
	local filled, spare = {}, {}
	for i, button in ipairs(self.buttons) do
		UnregisterStateDriver(button, "visibility")
		button:Hide()
		if i <= self.db.count then
			local now = has(i, swapped and page or base)
			local other = swapped and has(i, base)
			if now then
				filled[#filled + 1] = { button, (not swapped or other) and "[combat] show; hide" or SWAPPED }
			elseif swapped then
				if other then spare[#spare + 1] = { button, RESTING } end
			else
				spare[#spare + 1] = { button, otherStances(i, page, has) .. SWAPPED }
			end
		end
	end
	local width = #filled * SIZE + (#filled - 1) * GAP
	local x = -width / 2
	self.shown = {}
	for _, list in ipairs({ filled, spare }) do
		for _, entry in ipairs(list) do
			local button, driver = entry[1], entry[2]
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", self.anchor, "TOP", x, 0)
			x = x + SIZE + GAP
			RegisterStateDriver(button, "visibility", driver)
			if list == filled then self.shown[#self.shown + 1] = button end
		end
	end

	-- The extra rows: only filled buttons, centred, each row under the last.
	-- They step aside while a transform has the main row.
	local y = TOP - SIZE - KEY_ROOM
	local rows = self:RowCount()
	for r, buttons in ipairs(self.extra) do
		local row = EXTRA_ROWS[r]
		local used = {}
		for _, button in ipairs(buttons) do
			UnregisterStateDriver(button, "visibility")
			button:Hide()
			if r < rows and plain(HasAction(button.fixed)) then used[#used + 1] = button end
		end
		if #used > 0 then
			-- On the first row's columns, as near the middle as they fit.
			local rowX = -width / 2 + math.floor(math.max(0, #filled - #used) / 2) * (SIZE + GAP)
			if #used > #filled then rowX = -(#used * row.size + (#used - 1) * row.gap) / 2 end
			for _, button in ipairs(used) do
				button:ClearAllPoints()
				button:SetPoint("TOPLEFT", self.anchor, "TOP", rowX, y - TOP)
				rowX = rowX + row.size + row.gap
				RegisterStateDriver(button, "visibility", RESTING)
				self.shown[#self.shown + 1] = button
			end
			y = y - row.size - KEY_ROOM
		end
	end
	local offset = y - 6
	if offset ~= self.groupOffset then
		self.groupOffset = offset
		Stoa:Fire("STOA_COMBAT_LAYOUT", Stoa:CombatLayout())
	end
	-- Laid out again while the combat look is still up but the game's fight
	-- is over (practice combat, or the calm seconds after a fight; a layout
	-- queued during the fight runs the moment it ends): the drivers above
	-- only show the row in a real fight, so hold it up by hand until the
	-- state goes back to the world.
	if Stoa:GetState() == Stoa.STATE_COMBAT and not InCombatLockdown() and not self:Taken() then
		self:HoldUp()
	end
	self:UpdateAll()
end

-- How far the lowest row's foot stands above the bottom of the screen, or
-- nil when it can't be told. The console's folded seal steps aside for a
-- stack that reaches down to it (a ten-player grid over three rows).
function Bar:FootHeight()
	local anchor = self.anchor
	local top = anchor and Stoa:PlainNumber(anchor:GetTop())
	if not (top and self.groupOffset) then return nil end
	return top + self.groupOffset + 6 - TOP
end

-- Empty buttons vanish; ones waiting on a long cooldown sit dim. Alpha can
-- change in combat where showing and hiding can't.
function Bar.RefreshAlpha(button)
	button:SetAlpha(button.empty and 0 or button.waiting and WAITING_ALPHA or 1)
end

-- Outlines the button holding the named spell, or none. Spell ranks have
-- their own IDs, so buttons are matched by name. Settings pick whose
-- order it follows: STOA's (the spec's guide priority), the game's own
-- suggestion, or none.
function Bar:SetNext(spellName)
	local mode = self.db and self.db.nextPress
	if mode == false or mode == "off" then
		spellName = nil
	elseif mode == "game" and spellName then
		spellName = Stoa.Sign and Stoa.Sign.assisted() or nil
	end
	for _, button in ipairs(self.all or {}) do
		local match = false
		if spellName and button.slot and GetActionInfo and button:IsVisible() then
			local kind, id = GetActionInfo(button.slot)
			if kind == "spell" and not Stoa:IsSecret(id) and id then
				match = C_Spell.GetSpellName(id) == spellName
			elseif kind == "macro" then
				-- A cast sequence lights when its current step is the press.
				local sequence = Stoa.Spells.sequenceAt(button.slot)
				match = sequence ~= nil and Stoa.Spells.sequenceStep(sequence) == spellName
			end
		end
		button.nextRing:SetShown(match)
	end
end

function Bar:UpdateKeys()
	for _, button in ipairs(self.all or {}) do
		button.key:SetText(shortKey(GetBindingKey(button.binding)))
	end
end

-- Seconds left on a slot's cooldown, or nil when the game won't say.
function Bar:CooldownLeft(slot)
	local start, duration
	if C_ActionBar and C_ActionBar.GetActionCooldown then
		local ok, info = pcall(C_ActionBar.GetActionCooldown, slot)
		if ok and type(info) == "table" then start, duration = info.startTime, info.duration end
	elseif GetActionCooldown then
		start, duration = GetActionCooldown(slot)
	end
	start, duration = plain(start), plain(duration)
	if type(start) ~= "number" or type(duration) ~= "number" then return nil end
	if start == 0 or duration == 0 then return 0 end
	return start + duration - GetTime()
end

function Bar:UpdateCooldowns()
	for _, button in ipairs(self.all or {}) do
		local cooldown, slot = button.cooldown, button.slot
		-- A button not yet laid out (combat at login) has no slot to read.
		if not slot then
			-- nothing to show yet
		-- Cooldowns may be secret in combat; newer clients hand out a
		-- duration object the cooldown frame can draw without reading it.
		elseif C_ActionBar and C_ActionBar.GetActionCooldownDuration and cooldown.SetCooldownFromDurationObject then
			pcall(function()
				cooldown:SetCooldownFromDurationObject(C_ActionBar.GetActionCooldownDuration(slot))
			end)
		else
			local start, duration
			if C_ActionBar and C_ActionBar.GetActionCooldown then
				local info = C_ActionBar.GetActionCooldown(slot)
				if type(info) == "table" then start, duration = info.startTime, info.duration end
			elseif GetActionCooldown then
				start, duration = GetActionCooldown(slot)
			end
			if start then pcall(cooldown.SetCooldown, cooldown, start, duration) end
		end
		-- Dim while a long cooldown runs. If the game keeps the times secret
		-- the button just keeps its sweep.
		local waiting = self:CooldownLeft(slot)
		if waiting ~= nil then
			button.waiting = waiting > LONG_COOLDOWN or nil
			Bar.RefreshAlpha(button)
		end
	end
end

-- Usable, out of mana, or out of range: dimmed, blue-tinted, or dimmed with
-- its key in the warning colour, so range reads as a word-free shape cue
-- rather than red alone.
function Bar:UpdateState()
	for _, button in ipairs(self.all or {}) do
		local slot = button.slot
		if not slot then break end
		local usable, noMana = IsUsableAction(slot)
		usable, noMana = plain(usable), plain(noMana)
		local inRange = IsActionInRange and plain(IsActionInRange(slot))
		local icon = button.icon
		if noMana then
			-- Short of mana: tinted toward the theme's mana colour.
			local r, g, b = Stoa:Color("mana")
			icon:SetVertexColor(0.3 + r * 0.4, 0.3 + g * 0.4, 0.3 + b * 0.4)
		elseif usable == false then
			icon:SetVertexColor(0.4, 0.4, 0.4)
		else
			icon:SetVertexColor(1, 1, 1)
		end
		button.queued:SetShown(IsCurrentAction ~= nil and plain(IsCurrentAction(slot)) == true)
		local far = inRange == false
		icon:SetAlpha(far and 0.5 or 1)
		button.key:SetTextColor(Stoa:Color(far and "danger" or "text"))
	end
end

function Bar:UpdateAll()
	if not self.buttons then return end
	local page = self:Page()
	for i, button in ipairs(self.all) do
		local slot = button.fixed or i + (page - 1) * 12
		button.slot = slot
		button.icon:SetTexture(GetActionTexture(slot))
		button.empty = plain(HasAction(slot)) == false
		Bar.RefreshAlpha(button)
		local count = GetActionCount and plain(GetActionCount(slot))
		button.count:SetText(count and count > 1 and count or "")
	end
	self:UpdateKeys()
	self:UpdateCooldowns()
	self:UpdateState()
end

-- A vehicle, possess or override bar has the row.
function Bar:Taken()
	return (HasOverrideActionBar and HasOverrideActionBar())
		or (HasVehicleActionBar and HasVehicleActionBar())
		or (IsPossessBarVisible and IsPossessBarVisible())
end

-- Shows the filled buttons without their drivers (out of combat only).
function Bar:HoldUp()
	if InCombatLockdown() then return end
	for _, button in ipairs(self.shown or {}) do
		UnregisterStateDriver(button, "visibility")
		button:Show()
	end
end

function Bar:OnEnable()
	-- A test build saved this as on/off.
	if type(self.db.nextPress) == "boolean" then self.db.nextPress = self.db.nextPress and "stoa" or "off" end
	self:Build()
	local function layout()
		Stoa:AfterCombat(function() xpcall(self.Layout, Stoa.catch, self) end)
	end
	Stoa:On("PLAYER_ENTERING_WORLD", function() C_Timer.After(0.5, layout) end)
	Stoa:On("ACTIONBAR_SLOT_CHANGED", function()
		self:UpdateAll()
		layout()
	end)
	-- A page swap shows straight away; the resting layout follows after
	-- combat.
	for _, event in ipairs({ "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_OVERRIDE_ACTIONBAR", "UPDATE_VEHICLE_ACTIONBAR", "UPDATE_POSSESS_BAR", "UPDATE_SHAPESHIFT_FORM" }) do
		Stoa:On(event, function()
			self:UpdateAll()
			layout()
		end)
	end
	-- The page driver can land a moment after the game's events.
	self.pager:HookScript("OnAttributeChanged", function(_, name)
		if name == "actionpage" then layout() end
	end)
	Stoa:On("UPDATE_BINDINGS", function() self:UpdateKeys() end)
	Stoa:On("STOA_ROLE_CHANGED", layout)
	Stoa:On("ACTIONBAR_UPDATE_COOLDOWN", function() self:UpdateCooldowns() end)
	Stoa:On("SPELL_UPDATE_COOLDOWN", function() self:UpdateCooldowns() end)
	Stoa:On("ACTIONBAR_UPDATE_USABLE", function() self:UpdateState() end)
	Stoa:On("ACTIONBAR_UPDATE_STATE", function() self:UpdateState() end)
	Stoa:On("SPELL_UPDATE_USABLE", function() self:UpdateState() end)
	Stoa:On("PLAYER_TARGET_CHANGED", function() self:UpdateState() end)
	Stoa:OnUnit("UNIT_POWER_FREQUENT", { "player" }, function() self:UpdateState() end)
	Stoa:On("BAG_UPDATE_DELAYED", function() self:UpdateAll() end)
	-- Range has no event, so it rides the combat clock. If an update ever
	-- errors the listener stops rather than repeating.
	local ticking = true
	Stoa:On("STOA_TICK", function()
		if not ticking or not InCombatLockdown() then return end
		if not xpcall(self.UpdateState, Stoa.catch, self) then ticking = false end
	end)
	-- The game hides the row the moment combat ends, but the rest of the
	-- combat look waits out the calm seconds (Core/State.lua). The filled
	-- buttons are held up by hand until then, and the state change back to
	-- the world lays the row out again with its drivers.
	Stoa:On("PLAYER_REGEN_ENABLED", function()
		if InCombatLockdown() or Stoa:GetState() ~= Stoa.STATE_COMBAT or self:Taken() then return end
		self:HoldUp()
	end)
	-- /stoa combat practice: the game only shows the row in real combat,
	-- so the filled buttons are shown by hand while practising.
	-- The row fades with the Halo and the console (Stoa.TRANSITION): in as
	-- the fight starts, out as the calm ends, then it is laid out again.
	local pager = self.pager
	-- The row leaves first: it starts fading TRANSITION.lead seconds before
	-- the calm ends and the rest of the combat look goes. A new fight in
	-- that moment brings it straight back.
	local leaving = false
	Stoa:On("STOA_CALM_ENDING", function()
		if Stoa:IsPractising() or Stoa:GetState() ~= Stoa.STATE_COMBAT then return end
		leaving = true
		UI.fade(pager, 0, Stoa.TRANSITION.out)
	end)
	Stoa:On("PLAYER_REGEN_DISABLED", function()
		if not leaving then return end
		leaving = false
		UI.fade(pager, 1, Stoa.TRANSITION.into)
	end)
	Stoa:On("STOA_STATE_CHANGED", function(state)
		if state == Stoa.STATE_COMBAT then
			leaving = false
			pager:SetAlpha(0)
			UI.fade(pager, 1, Stoa.TRANSITION.into)
		end
		if InCombatLockdown() then return end
		if state == Stoa.STATE_WORLD and not Stoa:IsPractising() then
			-- Already on its way out when the calm ran its course.
			local wait = Stoa.TRANSITION.out
			if leaving then
				wait = math.max(0, Stoa.TRANSITION.out - Stoa.TRANSITION.lead)
			else
				UI.fade(pager, 0, Stoa.TRANSITION.out)
			end
			leaving = false
			C_Timer.After(wait, function()
				if Stoa:GetState() ~= Stoa.STATE_WORLD or InCombatLockdown() then return end
				layout()
				pager:SetAlpha(1)
			end)
			return
		end
		if Stoa:IsPractising() then
			self:HoldUp()
		else
			layout()
		end
	end)
	layout()
end

-- A spec change can bring its own number of rows.
Stoa:On("STOA_SPEC_SETTINGS", function()
	if Bar.enabled then Stoa:AfterCombat(function() Bar:Layout() end) end
end)
