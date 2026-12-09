-- Stoa: other addons in Stoa's look.
-- Some addons people keep beside Stoa have their own windows: Questie's quest
-- tracker, Bagnon's bags, Details' meters, RestedXP's guide window. Where an addon lets others dress
-- it (a skin list, or fonts and colours in its own settings), Stoa offers its
-- look once, after the "two addons, one job" questions are settled:
--   Use Stoa's look: the addon keeps working exactly as before, in Stoa's
--   type and colours. Its own settings are changed the way you could change
--   them yourself, and what they were is kept, so Leave it puts them back.
--   Leave it: nothing changes.
-- The answer is remembered account-wide; /stoa looks asks again.
--
-- Stoa's fonts and a flat bar are also offered through LibSharedMedia, so
-- any addon with a font or texture list can pick "STOA Display", "STOA UI"
-- or "STOA Flat".
local _, ns = ...
local Stoa = ns.Stoa
-- Hooks on the game's code are guarded (Core/Report.lua).
local hooksecurefunc = Stoa.SafeHook
local UI = Stoa.UI

local Looks = {}
Stoa.Looks = Looks

local FONT_DISPLAY = "STOA Display"
local FONT_UI = "STOA UI"
local BAR = "STOA Flat"
local FONT_DISPLAY_FILE = UI.MEDIA .. "Fonts\\TenorSans-Regular.ttf"
local FONT_UI_FILE = UI.MEDIA .. "Fonts\\Inter-SemiBold.ttf"
local BAR_FILE = "Interface\\Buttons\\WHITE8X8"

local function isLoaded(folder)
	if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(folder) end
	return IsAddOnLoaded and IsAddOnLoaded(folder)
end

local function media()
	local lsm = LibStub and LibStub("LibSharedMedia-3.0", true)
	if not lsm then return end
	pcall(lsm.Register, lsm, "font", FONT_DISPLAY, FONT_DISPLAY_FILE)
	pcall(lsm.Register, lsm, "font", FONT_UI, FONT_UI_FILE)
	pcall(lsm.Register, lsm, "statusbar", BAR, BAR_FILE)
	return lsm
end

local function saved()
	Stoa.db.looks = Stoa.db.looks or {}
	return Stoa.db.looks
end

local copy = Stoa.copy

-- Questie -------------------------------------------------------------------------
-- Questie reads its tracker's fonts by LibSharedMedia name from its profile.

local QUESTIE_KEYS = {
	trackerFontHeader = FONT_DISPLAY, trackerFontSizeHeader = 13,
	trackerFontZone = FONT_DISPLAY, trackerFontSizeZone = 12,
	trackerFontQuest = FONT_UI, trackerFontSizeQuest = 11,
	trackerFontObjective = FONT_UI, trackerFontSizeObjective = 10,
	trackerFontOutline = "",
	trackerBackdropEnabled = false, trackerBorderEnabled = false,
}

local function questieProfile()
	local questie = _G.Questie
	local db = type(questie) == "table" and questie.db
	return type(db) == "table" and type(db.profile) == "table" and db.profile or nil
end

local function questieRefresh()
	local loader = _G.QuestieLoader
	if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then return end
	local ok, tracker = pcall(loader.ImportModule, loader, "QuestieTracker")
	if ok and type(tracker) == "table" and type(tracker.Update) == "function" then pcall(tracker.Update, tracker) end
end

-- Bagnon --------------------------------------------------------------------------
-- Bagnon has a skin list other addons may add to. Stoa's skin is always in
-- it (pick "Stoa" in Bagnon's own options any time); the look sets it on
-- each of Bagnon's windows.

local BAGNON_FRAMES = { "inventory", "bank", "vault", "guild" }

local function bagnon()
	local addon = _G.Bagnon
	if type(addon) == "table" and type(addon.Skins) == "table" and type(addon.Skins.Register) == "function" then return addon end
end

local function dressBagnon(bg)
	if not bg.stoaDressed then
		bg.stoaDressed = true
		UI.windowPanel(bg, 0.96, { header = 34 })
	end
end

local function registerBagnon()
	local addon = bagnon()
	if not addon or addon.Skins:Get("Stoa") then return end
	pcall(addon.Skins.Register, addon.Skins, {
		id = "Stoa", template = "BackdropTemplate",
		x = 0, y = 0, x1 = 0, y1 = 0, margin = 2, inset = 4, closeX = -2, closeY = -2,
		load = function(bg) xpcall(dressBagnon, Stoa.catch, bg) end,
		-- Stoa's panel takes the theme's colours, whatever Bagnon's are set to.
		borderColor = function() end,
		centerColor = function() end,
	})
end

local function bagnonProfiles()
	local addon = bagnon()
	local player = addon and addon.player
	return type(player) == "table" and type(player.profile) == "table" and player.profile or nil
end

local function bagnonRefresh()
	local addon = bagnon()
	if addon and type(addon.SendSignal) == "function" then pcall(addon.SendSignal, addon, "UPDATE_ALL") end
end

-- Details -------------------------------------------------------------------------
-- Details has a skin list too. Stoa's is built on Details' own Minimalistic
-- skin, with no panel behind the rows (like Stoa's own meters), faint bars in
-- class colour and Stoa's type.

local function details()
	local addon = _G.Details
	if type(addon) == "table" and type(addon.InstallSkin) == "function" and type(addon.GetSkin) == "function" then return addon end
end

local function registerDetails()
	local addon = details()
	if not addon or addon:GetSkin("Stoa") then return end
	local base = addon:GetSkin("Minimalistic")
	if type(base) ~= "table" then return end
	local skin = copy(base)
	skin.author, skin.desc, skin.no_cache, skin.is_cached_skin = "Stoa", "STOA's quiet meters: no panel, faint bars, STOA's type.", true, nil
	local props = skin.instance_cprops or {}
	skin.instance_cprops = props
	props.bg_alpha = 0
	props.color = { 0, 0, 0, 0 }
	props.backdrop_texture = "None"
	if type(props.attribute_text) == "table" then props.attribute_text.text_face = FONT_DISPLAY end
	local rows = props.row_info or {}
	props.row_info = rows
	rows.font_face, rows.font_face_file, rows.font_size = FONT_UI, FONT_UI_FILE, 11
	rows.height = 18
	rows.texture, rows.texture_file = BAR, BAR_FILE
	-- Class-coloured bars ignore the row's alpha in Details, so the bars
	-- are one quiet colour and the class shows in the name.
	rows.texture_class_colors = false
	rows.fixed_texture_color = { 0.6, 0.6, 0.6 }
	rows.textL_class_colors = true
	rows.alpha = 0.25
	rows.textL_outline, rows.textR_outline = true, true
	rows.texture_background, rows.texture_background_file = BAR, BAR_FILE
	rows.fixed_texture_background_color = { 0, 0, 0, 0 }
	pcall(addon.InstallSkin, addon, "Stoa", skin)
end

local function detailsInstances()
	local addon = details()
	if not addon or type(addon.GetInstance) ~= "function" then return {} end
	local list = {}
	for id = 1, 10 do
		local ok, instance = pcall(addon.GetInstance, addon, id)
		if ok and type(instance) == "table" and type(instance.ChangeSkin) == "function" then list[#list + 1] = { id = id, instance = instance } end
	end
	return list
end

-- A Details window in one of the console's slots (Console:PlaceDocks).
-- `spot` is nil when it has none, and the window is then left where it is.
-- Docked, the window is cut down to its title and rows, through Details'
-- own setters (each saves on the window, so it holds through a reload):
-- no backdrop or header art, no icon, the title buttons only under the
-- mouse, and the title in STOA's type on the line of the pages' headings.
-- Its title stands above the window's own frame, so the frame starts that
-- much lower.
local DETAILS_TITLE = 20
local DETAILS_RULE = 3
local detailsRules = setmetatable({}, { __mode = "k" })

-- The hairline under the title, as under the pages' headings.
local function detailsRule(frame, shown)
	local rule = detailsRules[frame]
	if not rule then
		if not shown then return end
		rule = UI.line(frame)
		rule:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, DETAILS_RULE)
		rule:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, DETAILS_RULE)
		detailsRules[frame] = rule
	end
	rule:SetShown(shown)
end

local function call(instance, method, ...)
	local fn = instance[method]
	if type(fn) == "function" then pcall(fn, instance, ...) end
end

local function stripDetails(instance)
	call(instance, "SetBackdropTexture", "None")
	call(instance, "SetBackgroundAlpha", 0)
	call(instance, "InstanceColor", 0, 0, 0, 0)
	call(instance, "HideStatusBar")
	call(instance, "HideMainIcon", true)
	call(instance, "SetAutoHideMenu", true, true)
	-- The rows as STOA's look for Details draws them, said outright: a
	-- window that wears another skin, or whose rows were changed by hand,
	-- is in the console all the same.
	-- Details draws class-coloured bars at full strength whatever the
	-- row's alpha says, so the bars are one quiet colour, as STOA's own
	-- meter rows are, and the class shows in the name.
	local r, g, b = Stoa:Color("muted")
	call(instance, "SetBarSettings", 18, BAR, false, { r, g, b }, BAR, false, { 0, 0, 0, 0 }, 0.25)
	call(instance, "SetBarTextSettings", 11, FONT_UI, nil, true, false, true, true)
	-- Details hangs the title off the right of its header's corner art, a
	-- gap that was the icon's; the title is pulled back flush with the
	-- window's left edge.
	local x = 0
	local frame = instance.baseframe
	local ball = frame and frame.cabecalho and frame.cabecalho.ball
	if ball and ball.GetRight then
		local right, left = Stoa:PlainNumber(ball:GetRight()), Stoa:PlainNumber(frame:GetLeft())
		if right and left then x = left - right end
	end
	call(instance, "AttributeMenu", true, x, 8, FONT_UI, 11, { r, g, b, 1 }, 1, false)
end

-- Out of a slot again: the window's skin is put back on as Details ships
-- it (or STOA's, when that look is worn), with its icon and buttons.
local function unstripDetails(instance)
	call(instance, "SetAutoHideMenu", false, false)
	call(instance, "HideMainIcon", false)
	local skin = instance.skin
	if type(skin) == "string" and type(instance.ChangeSkin) == "function" then
		-- Another skin first: Details only resets a window on a change.
		pcall(instance.ChangeSkin, instance, skin == "Minimalistic" and "Minimalistic v2" or "Minimalistic")
		pcall(instance.ChangeSkin, instance, skin)
	end
end

function Looks:DockDetails(n, spot)
	local docked = Stoa.db.detailsDocked
	if not spot and not (docked and docked[n]) then return end
	local addon = details()
	if not addon or type(addon.GetInstance) ~= "function" then return end
	local ok, instance = pcall(addon.GetInstance, addon, n)
	local frame = ok and type(instance) == "table" and instance.baseframe
	if type(frame) ~= "table" or not frame.SetPoint then return end
	if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then return end
	if not spot then
		docked[n] = nil
		detailsRule(frame, false)
		unstripDetails(instance)
		return
	end
	frame:ClearAllPoints()
	frame:SetPoint("TOPRIGHT", UIParent, "BOTTOMRIGHT", -spot.right, spot.top - DETAILS_TITLE)
	frame:SetSize(spot.width, spot.height - DETAILS_TITLE)
	-- Details keeps its own record of where each window is.
	if type(instance.SaveMainWindowPosition) == "function" then pcall(instance.SaveMainWindowPosition, instance) end
	if not docked then
		docked = {}
		Stoa.db.detailsDocked = docked
	end
	docked[n] = true
	stripDetails(instance)
	detailsRule(frame, true)
end

-- RestedXP -------------------------------------------------------------------------
-- RestedXP's guide window takes themes: colour tables it registers and lets
-- you pick in its own settings. Stoa adds one built from the current Stoa
-- theme (its panel, text and accent, the Inter type, RestedXP's neutral
-- DarkMode art for borders and banner), and the look selects it.

local RXP_THEME = "STOA"

local function restedxp()
	local ace = LibStub and LibStub("AceAddon-3.0", true)
	local ok, addon = pcall(function() return ace and ace:GetAddon("RXPGuides", true) end)
	if ok and type(addon) == "table" and type(addon.RegisterTheme) == "function" then return addon end
end

local function restedxpProfile()
	local addon = restedxp()
	local settings = addon and addon.settings
	return type(settings) == "table" and type(settings.profile) == "table" and settings.profile or nil
end

local function rgba(token, alpha)
	local r, g, b = Stoa:Color(token)
	return { r, g, b, alpha or 1 }
end

local function mixed(token, over, amount, alpha)
	local r, g, b = Stoa:Color(token)
	local r2, g2, b2 = Stoa:Color(over)
	return { r + (r2 - r) * amount, g + (g2 - g) * amount, b + (b2 - b) * amount, alpha or 1 }
end

local function registerRestedXP()
	local addon = restedxp()
	if not addon then return end
	local art = "Interface/AddOns/RXPGuides/Textures/DarkMode/"
	local accent = Stoa:Hex("accent")
	pcall(addon.RegisterTheme, addon, {
		name = RXP_THEME, displayName = RXP_THEME, author = "STOA",
		applicable = true,
		background = mixed("panel", "text", 0, 0.95),
		bottomFrameBG = mixed("panel", "text", 0.05, 0.95),
		bottomFrameHighlight = rgba("accent", 0.3),
		mapPins = rgba("accent", 1),
		tooltip = accent,
		textColor = { Stoa:Color("text") },
		font = FONT_UI_FILE,
		texturePath = art,
		headerTexture = "rxp-banner",
		bgTextures = { edge = BAR_FILE, bottom = BAR_FILE, guideName = BAR_FILE },
		edges = { edge = art .. "rxp-borders", guideName = art .. "rxp-borders" },
	})
end

-- RestedXP's waypoint arrow: its dark-mode arrow vanishes on dark ground,
-- so the STOA theme swaps in a matte arrow with a pale edge and soft glow.
local GUIDE_ARROW = UI.MEDIA .. "Textures\\GuideArrow"

local function stoaArrow(arrow)
	local profile = restedxpProfile()
	if profile and profile.activeTheme == RXP_THEME and arrow and arrow.texture then
		arrow.texture:SetTexture(GUIDE_ARROW)
	end
end

local function hookArrow(addon)
	local arrow = addon.arrowFrame
	if type(arrow) ~= "table" or arrow.stoaHooked or type(arrow.UpdateVisuals) ~= "function" then return end
	arrow.stoaHooked = true
	hooksecurefunc(arrow, "UpdateVisuals", stoaArrow)
end

-- RestedXP's step check boxes: its dark-mode box is a near-black square that
-- vanishes on the dark panel, so the STOA theme draws a pale outlined box
-- with an accent tick instead. Re-applied each time a step line is bound,
-- after RestedXP sets its own textures.
local CHECK_BOX = UI.MEDIA .. "Textures\\GlyphBox"
local CHECK_TICK = UI.MEDIA .. "Textures\\GlyphTick"

local function stoaCheck(elementFrame)
	local button = type(elementFrame) == "table" and elementFrame.button
	if not (button and button.SetNormalTexture) then return end
	local profile = restedxpProfile()
	if not (profile and profile.activeTheme == RXP_THEME) then
		-- Another theme: RestedXP has put its own art back; undo the tint.
		if button.stoaTinted then
			button.stoaTinted = nil
			for _, texture in ipairs({ button:GetNormalTexture(), button:GetCheckedTexture(), button:GetDisabledCheckedTexture() }) do
				texture:SetVertexColor(1, 1, 1, 1)
			end
		end
		return
	end
	button.stoaTinted = true
	button:SetNormalTexture(CHECK_BOX)
	button:SetCheckedTexture(CHECK_TICK)
	button:SetDisabledCheckedTexture(CHECK_TICK)
	local r, g, b = Stoa:Color("text")
	button:GetNormalTexture():SetVertexColor(r, g, b, 0.75)
	local ar, ag, ab = Stoa:Color("accent")
	button:GetCheckedTexture():SetVertexColor(ar, ag, ab, 1)
	local disabled = button:GetDisabledCheckedTexture()
	if disabled then disabled:SetVertexColor(ar, ag, ab, 0.6) end
end

local function hookChecks(addon)
	if addon.stoaChecksHooked or type(addon.BindActiveStepElement) ~= "function" then return end
	addon.stoaChecksHooked = true
	hooksecurefunc(addon, "BindActiveStepElement", stoaCheck)
end

-- Redraws RestedXP in whichever theme it has selected.
local function restedxpRefresh()
	local addon = restedxp()
	local profile = restedxpProfile()
	if not (addon and profile) then return end
	hookArrow(addon)
	hookChecks(addon)
	local arrow = addon.arrowFrame
	if type(arrow) == "table" and type(arrow.UpdateVisuals) == "function" then
		C_Timer.After(0, function() pcall(arrow.UpdateVisuals, arrow) end)
	end
	if profile.enableThemeLiveReload and type(addon.ReloadTheme) == "function" then
		pcall(addon.ReloadTheme, addon)
	elseif type(addon.LoadActiveTheme) == "function" then
		pcall(addon.LoadActiveTheme, addon)
		if type(addon.RenderFrame) == "function" then pcall(addon.RenderFrame, "themeReload") end
	end
end

-- The looks -------------------------------------------------------------------------

local LOOKS = {
	{
		key = "questie", folder = "Questie", name = "Questie", what = "its quest tracker",
		available = function() return questieProfile() ~= nil end,
		apply = function(before)
			local profile = questieProfile()
			for key, value in pairs(QUESTIE_KEYS) do
				if before[key] == nil then before[key] = copy(profile[key]) end
				profile[key] = value
			end
			questieRefresh()
		end,
		restore = function(before)
			local profile = questieProfile()
			for key in pairs(QUESTIE_KEYS) do profile[key] = copy(before[key]) end
			questieRefresh()
		end,
	},
	{
		key = "bagnon", folder = "Bagnon", name = "Bagnon", what = "its bag windows",
		available = function() return bagnon() ~= nil and bagnonProfiles() ~= nil end,
		apply = function(before)
			local profiles = bagnonProfiles()
			for _, id in ipairs(BAGNON_FRAMES) do
				local profile = profiles[id]
				if type(profile) == "table" then
					if before[id] == nil then before[id] = profile.skin or false end
					profile.skin = "Stoa"
				end
			end
			bagnonRefresh()
		end,
		restore = function(before)
			local profiles = bagnonProfiles()
			for _, id in ipairs(BAGNON_FRAMES) do
				local profile = profiles[id]
				if type(profile) == "table" and before[id] ~= nil then profile.skin = before[id] or nil end
			end
			bagnonRefresh()
		end,
	},
	{
		key = "details", folder = "Details", name = "Details", what = "its meter windows",
		available = function() return details() ~= nil and details():GetSkin("Stoa") ~= nil end,
		apply = function(before)
			for _, each in ipairs(detailsInstances()) do
				local key = tostring(each.id)
				if before[key] == nil then before[key] = each.instance.skin or false end
				pcall(each.instance.ChangeSkin, each.instance, "Stoa")
			end
		end,
		restore = function(before)
			for _, each in ipairs(detailsInstances()) do
				local skin = before[tostring(each.id)]
				if skin then pcall(each.instance.ChangeSkin, each.instance, skin) end
			end
		end,
	},
	{
		key = "restedxp", folder = "RXPGuides", name = "RestedXP", what = "its guide window",
		available = function() return restedxpProfile() ~= nil end,
		apply = function(before)
			local profile = restedxpProfile()
			registerRestedXP()
			if before.theme == nil or before.theme == RXP_THEME then
				before.theme = profile.activeTheme ~= RXP_THEME and profile.activeTheme or false
			end
			-- Always redrawn: RestedXP loads before STOA, so at login it can't
			-- find the STOA theme its settings name and draws its default,
			-- though activeTheme already reads STOA.
			profile.activeTheme = RXP_THEME
			restedxpRefresh()
		end,
		restore = function(before)
			local profile = restedxpProfile()
			-- No theme noted: RestedXP falls back to its own default.
			profile.activeTheme = before.theme or nil
			restedxpRefresh()
		end,
	},
}

Looks.list = LOOKS

local function ready(look)
	if not isLoaded(look.folder) then return false end
	local ok, yes = pcall(look.available)
	return ok and yes
end

-- For the welcome page: whether a look can be offered, and whether it's on.
function Looks:Ready(look)
	return ready(look)
end

function Looks:IsOn(look)
	local entry = saved()[look.key]
	return type(entry) == "table" and entry.on or false
end

-- Puts a look on (true) or takes it off (false), remembering the answer.
function Looks:Set(look, on)
	local entry = saved()[look.key]
	if type(entry) ~= "table" then entry = { before = {} } end
	entry.before = entry.before or {}
	if on then
		xpcall(look.apply, Stoa.catch, entry.before)
		entry.on = true
	else
		if entry.on then xpcall(look.restore, Stoa.catch, entry.before) end
		entry.on = false
		entry.before = {}
	end
	saved()[look.key] = entry
end

-- Puts back on any look Stoa wears, for windows an addon made since (Details
-- makes a new window with its default skin).
function Looks:Refresh()
	for _, look in ipairs(LOOKS) do
		local entry = saved()[look.key]
		if type(entry) == "table" and entry.on and ready(look) then xpcall(look.apply, Stoa.catch, entry.before) end
	end
end

-- The offer -------------------------------------------------------------------------

function Looks:Ask(look)
	if not self.page then
		self.page = Stoa.Conflicts:Page("StoaLooksPage",
			function() self:Answer(true) end,
			function() self:Answer(false) end)
	end
	local page = self.page
	self.asking = look
	page.title:SetText(look.name .. " in STOA's look")
	page.body:SetText(("STOA can dress %s in its own type and colours, so %s sits with the rest of your screen. %s keeps working exactly as it does now."):format(
		look.name, look.what, look.name))
	page.note:SetText(("You can change it back any time with /stoa looks, or in %s's own settings."):format(look.name))
	page.left.text:SetText("Use STOA's look")
	page.right.text:SetText("Leave it")
	page:Show()
end

function Looks:Answer(on)
	local look = self.asking
	if not look then return end
	self.asking = nil
	self.page:Hide()
	self:Set(look, on)
	if on then
		Stoa:Print(("%s now wears Stoa's look. /stoa looks to change."):format(look.name))
	end
	self:Next()
end

-- Offers each look not answered before, one at a time.
function Looks:Next()
	if Stoa.Conflicts.asking then return end
	-- The welcome page offers them itself.
	if Stoa.Welcome and Stoa.Welcome:Pending() then return end
	for _, look in ipairs(LOOKS) do
		local entry = saved()[look.key]
		if not look.offered and type(entry) ~= "table" and ready(look) then
			look.offered = true
			Stoa:AfterCombat(function() self:Ask(look) end)
			return
		end
	end
end

-- Font files added while the game was running can't be read until it restarts
-- (a /reload isn't enough), so a fresh install or an update with new files
-- falls back to the game's fonts. A fresh font object reports no file then.
function Stoa:MediaMissing()
	if Looks.missing ~= nil then return Looks.missing end
	local ok, missing = pcall(function()
		local probe = CreateFont("StoaFontProbe" .. math.random(1, 1e9))
		local set = probe:SetFont(FONT_UI_FILE, 12, "")
		return set == false or probe:GetFont() == nil
	end)
	Looks.missing = ok and missing or false
	return Looks.missing
end

Stoa.RESTART_NOTE = "STOA's fonts and art need a full game restart after installing or updating (a /reload isn't enough)."

Stoa:On("PLAYER_LOGIN", function()
	media()
	if Stoa:MediaMissing() then Stoa:Print(Stoa.RESTART_NOTE) end
	xpcall(registerBagnon, Stoa.catch)
	xpcall(registerDetails, Stoa.catch)
	xpcall(registerRestedXP, Stoa.catch)
end)

-- RestedXP's colours are copied into its theme, so a new Stoa theme is
-- copied again and redrawn when RestedXP wears it.
Stoa:On("STOA_THEME_CHANGED", function()
	if not restedxp() then return end
	xpcall(registerRestedXP, Stoa.catch)
	local profile = restedxpProfile()
	if profile and profile.activeTheme == RXP_THEME then xpcall(restedxpRefresh, Stoa.catch) end
end)

Stoa:On("STOA_READY", function()
	C_Timer.After(2, function() Looks:Refresh() end)
	-- After the welcome page and any "two addons, one job" question.
	C_Timer.After(8, function() Looks:Next() end)
end)

-- Bagnon's skin draws Stoa's panel in the theme's colours: a new theme
-- repaints it through Stoa's own panels, nothing to do here.

-- Classic and Forge are still being made: released builds keep them out of
-- the Style pickers unless one is already worn or `/stoa wip` lets them in.
function Stoa:ShowsUnfinishedStyles()
	local db = self.db
	if not db then return false end
	return db.unfinishedStyles == true or db.material == "classic" or db.material == "forge"
end

Stoa.commands.wip = function()
	Stoa.db.unfinishedStyles = not Stoa.db.unfinishedStyles or nil
	Stoa:Print(Stoa.db.unfinishedStyles and "Classic and Forge are offered under Settings > Look > Style after a /reload."
		or "Classic and Forge are no longer offered (after a /reload), unless one is worn.")
end

Stoa.commands.looks = function()
	local any = false
	for _, look in ipairs(LOOKS) do
		if ready(look) then
			any = true
			local entry = saved()[look.key]
			local on = type(entry) == "table" and entry.on
			Stoa:Print(("%s: %s."):format(look.name, on and "in Stoa's look" or "its own look"))
			look.offered = nil
			if type(entry) == "table" and not entry.on then saved()[look.key] = nil end
		end
	end
	if not any then
		Stoa:Print("None of the addons STOA can dress are here (Questie, Bagnon, Details, RestedXP).")
		return
	end
	-- Asks about each one again, starting with those in Stoa's look.
	for _, look in ipairs(LOOKS) do
		local entry = saved()[look.key]
		if type(entry) == "table" and entry.on then
			Looks.asking = look
			look.offered = true
			Looks:Ask(look)
			Looks.page.title:SetText(look.name .. " is in STOA's look")
			Looks.page.left.text:SetText("Keep STOA's look")
			Looks.page.right.text:SetText("Its own look")
			return
		end
	end
	Looks:Next()
end
