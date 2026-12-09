"""Stoa offline load test.

Loads every file in Stoa.toc under a mock of the game's API (mock.lua), fires
the login events and a round of common game events, runs every /stoa command,
then prints the errors and the global names the mock didn't know.

    python3 Tools/sim/run.py [CLASS] [-v] [--lenient]     # needs: pip install lupa
    STOA_SIM_ADDONS=Bagnon,ElvUI python3 Tools/sim/run.py   # other addons loaded
    STOA_SIM_LOCALE=deDE python3 Tools/sim/run.py           # another language

Names are checked against Tools/sim/api.txt (what Forever's own UI source
has, see apilist.py) and Tools/sim/known_missing.txt. A call to a global
function, C_ function or named frame that is in neither is INVENTED, and the
run exits 1 unless --lenient is given. Any other error exits 1 as well. Names Stoa only tests for existence
(`if C_Foo and C_Foo.Bar then`) are not counted: names outside the lists read
as nil, as in the game, and only an unguarded use fails.
"""
import os
import re
import sys

from lupa import lua51

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ARGS = [a for a in sys.argv[1:] if not a.startswith("-")]
CLASS = (ARGS[0] if ARGS else "PRIEST").upper()
LENIENT = "--lenient" in sys.argv

lua = lua51.LuaRuntime(unpack_returned_tuples=True)
G = lua.globals()
G.SIM_CLASS = CLASS
G.SIM_DIR = os.path.join(ROOT, "Tools/sim") + "/"
lua.execute(open(os.path.join(ROOT, "Tools/sim/mock.lua")).read())
others = lua.table()
for folder in filter(None, os.environ.get("STOA_SIM_ADDONS", "").split(",")):
    others[folder.strip()] = True
G.SIM_OTHER_ADDONS = others
if os.environ.get("STOA_SIM_LOCALE"):
    lua.execute("local l = '%s'; GetLocale = function() return l end" % re.sub(r"[^A-Za-z]", "", os.environ["STOA_SIM_LOCALE"]))
if os.environ.get("STOA_SIM_INTERFACE"):
    lua.execute("local i = %d; GetBuildInfo = function() return '1.15.8', '99999', 'Oct 1 2026', i end" % int(os.environ["STOA_SIM_INTERFACE"]))
lua.execute("""
C_AddOns.IsAddOnLoaded = function(name) return SIM_OTHER_ADDONS[name] or false end
C_AddOns.DisableAddOn = function(name) SIM_OTHER_ADDONS[name] = nil end
ReloadUI = ReloadUI or function() end
if SIM_OTHER_ADDONS.DoesItDie then
	DoesItDie = { API_VERSION = 1, callbacks = {} }
	function DoesItDie.GetRemainingDamage(unit) return 480, 2 end
	function DoesItDie.RegisterCallback(owner, fn) DoesItDie.callbacks[owner] = fn end
end
""")

errors = G.SIM_ERRORS
loader = lua.eval("""function(src, name, ns)
	local fn, err = loadstring(src, "@" .. name)
	if not fn then SIM_ERRORS[#SIM_ERRORS + 1] = err return end
	local ok, e = xpcall(function() return fn("Stoa", ns) end, function(e) return tostring(e) .. "\\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = e end
end""")

ns = lua.table()
files = []
for line in open(os.path.join(ROOT, "Stoa.toc"), encoding="utf-8"):
    line = line.strip()
    if line and not line.startswith("#") and line.endswith(".lua"):
        files.append(line.replace("\\", "/"))
if os.environ.get("SIM_EXTRA"):  # a scratch Lua file run after the toc, to try the checks
    files.append(os.environ["SIM_EXTRA"])
for f in files:
    loader(open(os.path.join(ROOT, f), encoding="utf-8").read(), f, ns)

# STOA_SIM_SETUP=slim, minimal, classic, classictimber, classicbasalt, forge, forgeriveted, matte, matteslim, slate, slatematte, slatematteslim, slatecompact, carbonpages, slateline, slatenumbers, slaterail, leatherline, leathernumbers, matteline, slateslim, matteminimal or pages (the level 60 slot pages) starts the run on that console setting (as a
# saved account would), so those builds are exercised too.
if os.environ.get("STOA_SIM_SETUP") == "slim":
    lua.execute("StoaDB = { modules = { Grimoire = { slim = true } } }")
elif os.environ.get("STOA_SIM_SETUP") == "classic":
    lua.execute("StoaDB = { material = 'classic' }")
elif os.environ.get("STOA_SIM_SETUP") == "classictimber":
    lua.execute("StoaDB = { material = 'classic', classicWall = 'timber', ornament = 'painted' }")
elif os.environ.get("STOA_SIM_SETUP") == "classicbasalt":
    lua.execute("StoaDB = { material = 'classic', classicWall = 'basalt' }")
elif os.environ.get("STOA_SIM_SETUP") == "forge":
    lua.execute("StoaDB = { material = 'forge' }")
elif os.environ.get("STOA_SIM_SETUP") == "forgeriveted":
    lua.execute("StoaDB = { material = 'forge', forgeLook = 'riveted' }")
elif os.environ.get("STOA_SIM_SETUP") == "matte":
    lua.execute("StoaDB = { theme = 'Matte', material = 'matte', grain = 'satin', modules = { Halo = { arcStyle = 'visor' } } }")
elif os.environ.get("STOA_SIM_SETUP") == "slate":
    lua.execute("StoaDB = { theme = 'Ice', material = 'slate', modules = { Halo = { arcStyle = 'line' } } }")
elif os.environ.get("STOA_SIM_SETUP") == "slatematte":
    lua.execute("StoaDB = { theme = 'Ember', material = 'slate', slateFinish = 'matte', modules = { Halo = { shape = 'line', targetCompact = true } } }")
elif os.environ.get("STOA_SIM_SETUP") == "slatematteslim":
    lua.execute("StoaDB = { theme = 'Ember', material = 'slate', slateFinish = 'matte', modules = { Grimoire = { slim = true } } }")
elif os.environ.get("STOA_SIM_SETUP") == "slatecompact":
    lua.execute("StoaDB = { theme = 'Ice', material = 'slate', modules = { Halo = { arcStyle = 'line', targetCompact = true } } }")
elif os.environ.get("STOA_SIM_SETUP") == "slateline":
    lua.execute("StoaDB = { theme = 'Ice', material = 'slate', modules = { Halo = { shape = 'line', lineQuiet = true, restArcs = true } } }")
elif os.environ.get("STOA_SIM_SETUP") == "slatenumbers":
    lua.execute("StoaDB = { theme = 'Ice', material = 'slate', modules = { Halo = { shape = 'numbers', restArcs = true } } }")
elif os.environ.get("STOA_SIM_SETUP") == "slaterail":
    lua.execute("StoaDB = { theme = 'Ice', material = 'slate', modules = { Halo = { shape = 'rail', lineQuiet = true, restArcs = true } } }")
elif os.environ.get("STOA_SIM_SETUP") == "leatherline":
    lua.execute("StoaDB = { modules = { Halo = { shape = 'line' } } }")
elif os.environ.get("STOA_SIM_SETUP") == "leathernumbers":
    lua.execute("StoaDB = { modules = { Halo = { shape = 'numbers' } } }")
elif os.environ.get("STOA_SIM_SETUP") == "matteline":
    lua.execute("StoaDB = { material = 'matte', theme = 'Matte', modules = { Halo = { shape = 'line' } } }")
elif os.environ.get("STOA_SIM_SETUP") == "slateslim":
    lua.execute("StoaDB = { theme = 'Ember', material = 'slate', modules = { Grimoire = { slim = true } } }")
elif os.environ.get("STOA_SIM_SETUP") == "matteslim":
    lua.execute("StoaDB = { theme = 'Matte', material = 'matte', modules = { Grimoire = { slim = true }, Halo = { arcStyle = 'gauge' } } }")
elif os.environ.get("STOA_SIM_SETUP") == "pages":
    lua.execute("StoaDB = { theme = 'Matte', material = 'matte', modules = { Grimoire = { slot1 = 'reputation', slot2 = 'cooldowns', slot3 = 'week' } } }")
elif os.environ.get("STOA_SIM_SETUP") == "carbonpages":
    lua.execute("StoaDB = { theme = 'Ember', material = 'slate', slateFinish = 'matte', modules = { Grimoire = { slot1 = 'reputation', slot2 = 'cooldowns', slot3 = 'week' } } }")
elif os.environ.get("STOA_SIM_SETUP") == "matteminimal":
    lua.execute("StoaDB = { theme = 'Matte', material = 'matte', modules = { Grimoire = { enabled = false }, Halo = { restArcs = true, restFade = true }, Party = { restFade = true } } }")
elif os.environ.get("STOA_SIM_SETUP") == "minimal":
    lua.execute("StoaDB = { modules = { Grimoire = { enabled = false }, Halo = { restArcs = true, restFade = true }, Party = { restFade = true } } }")

lua.execute(r"""
local function fire(event, ...)
	for frame in pairs(EVENT_FRAMES) do
		if frame.__events[event] and frame.__scripts.OnEvent then
			local args = { ... }
			local ok, e = xpcall(function() frame.__scripts.OnEvent(frame, event, unpack(args)) end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
			if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = event .. ": " .. e end
		end
	end
end
SIM_FIRE = fire
local function drain()
	for round = 1, 5 do
		local list = {}
		for i, fn in ipairs(SIM_TIMERS) do list[i] = fn end
		for i = #SIM_TIMERS, 1, -1 do SIM_TIMERS[i] = nil end
		for _, fn in ipairs(list) do
			local ok, e = xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
			if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "timer: " .. e end
		end
	end
end
local function updates()
	for _, o in ipairs(SIM_OBJECTS) do
		local fn = o.__scripts.OnUpdate
		if fn then
			local ok, e = xpcall(function() fn(o, 0.1) end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
			if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "OnUpdate " .. tostring(o.__name) .. ": " .. e end
		end
	end
end
fire("ADDON_LOADED", "Stoa")
fire("VARIABLES_LOADED")
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD", true, false)
drain()
if Stoa.blocked then
	-- Another client: nothing may have run, and the saved settings stay untouched.
	if Stoa.db ~= nil or Stoa.modules.Halo.db ~= nil then SIM_ERRORS[#SIM_ERRORS + 1] = "Client gate: Stoa touched its settings" end
	SIM_RAN = "(client gate: Stoa stayed off)"
	do return end
end
SIM_ADVANCE(1)
updates()
for _, e in ipairs({ "SPELLS_CHANGED", "PLAYER_LEVEL_UP", "GROUP_ROSTER_UPDATE", "PLAYER_TARGET_CHANGED",
	"PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_DELAYED", "QUEST_LOG_UPDATE", "UNIT_AURA",
	"PLAYER_EQUIPMENT_CHANGED", "ZONE_CHANGED_NEW_AREA", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION",
	"TAXIMAP_OPENED", "MIRROR_TIMER_START", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "MERCHANT_SHOW",
	"LOOT_READY", "READY_CHECK", "UNIT_HEALTH", "UNIT_POWER_UPDATE", "PLAYER_SPECIALIZATION_CHANGED",
	"ACTIVE_TALENT_GROUP_CHANGED", "UPDATE_SHAPESHIFT_FORM", "CHAT_MSG_WHISPER", "FRIENDLIST_UPDATE" }) do
	local args = { player = true }
	if e == "PLAYER_LEVEL_UP" then fire(e, 25)
	elseif e == "MIRROR_TIMER_START" then fire(e, "BREATH", 50000, 60000, -1, 0, "Breath")
	elseif e:find("^UNIT_") then fire(e, "player")
	elseif e == "CHAT_MSG_WHISPER" then fire(e, "inv", "Friend-Realm")
	else fire(e) end
	drain()
end
SIM_ADVANCE(2)
updates()
local skip = { reset = true, safe = true, backup = true }
local words = {}
for word in pairs(Stoa.commands) do if not skip[word] then words[#words + 1] = word end end
table.sort(words)
SIM_RAN = table.concat(words, " ")
for _, word in ipairs(words) do
	local ok, e = xpcall(function() SlashCmdList.STOA(word) end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "/stoa " .. word .. ": " .. e end
	drain()
end
updates()
-- Procs with every talent known: the game-drawn coins, the list, the art
-- (the mock finds no file, so the own-arc fallback runs too).
do
	local real = IsPlayerSpell
	IsPlayerSpell = function() return true end
	local ok, e = xpcall(function()
		local procs = Stoa.modules.Procs
		if procs and procs.enabled then
			procs:Refresh()
			SlashCmdList.STOA("procs list")
			SlashCmdList.STOA("procs test")
			procs:ShowArt("sim", "Hot_Streak", { "left", "right", "top", "bottom" })
			procs:HideArt("sim")
		end
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "procs: " .. e end
	IsPlayerSpell = real
	drain()
end
-- The spec card under Ready: open, refresh, close.
do
	local ok, e = xpcall(function()
		local switch, console = Stoa.modules.SpecSwitch, Stoa.modules.Grimoire
		local owner = (console and console.roleWord) or UIParent
		switch:Toggle(owner)
		switch:Refresh()
		switch:PlaceProxy()
		switch:Toggle(owner)
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "spec card: " .. e end
	drain()
end
-- Small figures: bags with room, worn gear, a pace and gold history.
do
	local realSlots, realFree, realDurability = C_Container.GetContainerNumSlots, C_Container.GetContainerNumFreeSlots, GetInventoryItemDurability
	C_Container.GetContainerNumSlots = function(bag) return bag == 4 and 0 or 16 end
	C_Container.GetContainerNumFreeSlots = function(bag) return bag == 1 and 0 or 3, 0 end
	GetInventoryItemDurability = function(slot) return slot == 5 and 12 or 80, 100 end
	local ok, e = xpcall(function()
		local console, kit, loot = Stoa.modules.Grimoire, Stoa.modules.Kit, Stoa.modules.Loot
		if kit and kit.enabled then
			kit.windowStart = GetTime() - 600
			kit.samples = { { at = GetTime() - 300, gain = 2000 } }
			for i = 1, 4 do kit.pacedAt = nil; kit:RecordPace() end
		end
		if loot and loot.RecordRate then for i = 1, 3 do loot:RecordRate() end end
		if console and console.UpdateKit then console:UpdateKit(); console:UpdateJourney() end
		for _, button in ipairs({ console and console.gear, console and console.bags }) do
			for _, script in ipairs({ "OnEnter", "OnClick", "OnLeave" }) do
				local fn = button and button:GetScript(script)
				if fn then fn(button) end
			end
		end
		local glance = Stoa.modules.Tally
		if glance and glance.rows then
			glance.columns = 2
			for _, key in ipairs({ "durability", "bags", "goldHour", "reputation", "prof1" }) do glance:Pin(key) end
			glance:Refresh()
			for _, key in ipairs({ "durability", "bags", "goldHour", "reputation", "prof1" }) do glance:Pin(key) end
		end
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Small figures: " .. e end
	C_Container.GetContainerNumSlots, C_Container.GetContainerNumFreeSlots, GetInventoryItemDurability = realSlots, realFree, realDurability
	drain()
end
-- Other addons: answer each question, keeping theirs and then Stoa's.
do
	local ok, e = xpcall(function()
		local c = Stoa.Conflicts
		for _, choice in ipairs({ "theirs", "ours" }) do
			for i = 1, 12 do
				local page = c.page
				if not (page and page:IsShown()) then break end
				page[choice]:GetScript("OnClick")(page[choice])
				drain()
			end
			SlashCmdList.STOA("addons")
			drain()
		end
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Other addons: " .. e end
end
-- DoesItDie: its callback and the plaque's marker and skull.
if DoesItDie and Stoa.modules.Lethal then
	local realExists = UnitExists
	UnitExists = function(u) return u == "player" or u == "target" end
	local ok, e = xpcall(function()
		for _, fn in pairs(DoesItDie.callbacks) do fn("DOTS_CHANGED", "target") end
		Stoa.modules.Lethal:Update()
		if not (Stoa.modules.Lethal.clip and Stoa.modules.Lethal.clip:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "DoesItDie: marker not shown" end
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	UnitExists = realExists
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "DoesItDie: " .. e end
end
-- Shadow Word: Death: the reach line on the plaque, worked out from the rank table.
if Stoa.modules.Death and Stoa.modules.Death.driver and select(2, UnitClass("player")) == "PRIEST" then
	local real = { UnitExists, UnitCanAttack, IsPlayerSpell }
	UnitExists = function(u) return u == "player" or u == "target" end
	UnitCanAttack = function() return true end
	IsPlayerSpell = function(id) return id == 1309595 end
	local shadow, death = Stoa.modules.Shadow, Stoa.modules.Death
	local active = shadow.Active
	shadow.Active = function() return true end
	local ok, e = xpcall(function()
		death:Refresh()
		local hit = death:SafeHit()
		if not (hit and hit > 200 and hit < 1000) then SIM_ERRORS[#SIM_ERRORS + 1] = "Death: odd safe hit " .. tostring(hit) end
		if Stoa.modules.Halo and Stoa.modules.Halo.target and not (death.plaque and death.plaque.clip:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Death: plaque line not shown" end
		IsPlayerSpell = function() return false end
		death:Refresh()
		if death.plaque and death.plaque.clip:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Death: line shown without the spell" end
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	shadow.Active = active
	UnitExists, UnitCanAttack, IsPlayerSpell = real[1], real[2], real[3]
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Death: " .. e end
end
-- Game settings: Stoa's change is noted and put back; the player's own change stays.
do
	local ok, e = xpcall(function()
		local gs = Stoa.GameSettings
		local function held(name)
			for _, kept in ipairs(gs:List()) do
				if kept == name then return true end
			end
			return false
		end
		SIM_CVARS.simTest = "7"
		gs:Set("Comforts", "simTest", "9")
		assert(SIM_CVARS.simTest == "9", "set")
		gs:Restore("simTest")
		assert(SIM_CVARS.simTest == "7", "restore")
		gs:Set("Comforts", "simTest", "9")
		SIM_CVARS.simTest = "3"
		gs:Restore("simTest")
		assert(SIM_CVARS.simTest == "3", "player's value kept")
		Stoa.modules.Comforts:Camera()
		assert(held("cameraDistanceMaxZoomFactor"), "far camera noted")
		SlashCmdList.STOA("restore")
		assert(not held("cameraDistanceMaxZoomFactor"), "restore all")
		assert(SIM_CVARS.cameraDistanceMaxZoomFactor == "0", "camera put back")
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Game settings: " .. e end
end
-- Cooldown Manager: rows found, ready and active read, hidden values left to Stoa.
do
	local ok, e = xpcall(function()
		local function item(id, kind, fields)
			local f = CreateFrame("Frame")
			f.cooldownID = id
			function f:GetCooldownID() return self.cooldownID end
			function f:RefreshSpellCooldownInfo() end
			function f:SetIsActive(v) self.isActive = v end
			function f:GetCooldownFrame() return self.cd end
			f.cd = CreateFrame("Cooldown")
			for k, v in pairs(fields) do f[k] = v end
			return f
		end
		local rows = {
			essential = { item(1, "cooldown", { isOnActualCooldown = true, cooldownStartTime = 100, cooldownDuration = 30 }),
				item(2, "cooldown", { isOnActualCooldown = false }) },
			buffs = { item(3, "buff", { isActive = true }) },
		}
		local spells = { [1] = 10060, [2] = 14751, [3] = 15473 }
		C_CooldownViewer = {
			IsCooldownViewerAvailable = function() return true end,
			GetCooldownViewerCooldownInfo = function(id) return { cooldownID = id, spellID = spells[id], linkedSpellIDs = {} } end,
		}
		EssentialCooldownViewer = CreateFrame("Frame")
		function EssentialCooldownViewer:GetItemFrames() return rows.essential end
		BuffIconCooldownViewer = CreateFrame("Frame")
		function BuffIconCooldownViewer:GetItemFrames() return rows.buffs end
		local m = Stoa.modules.Manager
		SIM_CVARS.cooldownViewerEnabled = "0"
		m.db.enabled = true
		m:OnEnable()
		m.enabled = true
		m:Index()
		assert(m.count == 3, "three rows, got " .. tostring(m.count))
		assert(m:Ready(10060) == false, "cooling read")
		assert(m:Ready(14751) == true, "ready read")
		assert(m:Active(15473) == true, "buff active")
		assert(m:Ready(99999) == nil, "untracked spell")
		assert(Stoa.Sign.ready(14751) == true, "Sign asks the Manager")
		local cd = CreateFrame("Cooldown")
		assert(m:Draw(cd, 10060), "draws the swipe")
		assert(SIM_CVARS.cooldownViewerEnabled == "1", "game setting on")
		local realSecret = Stoa.IsSecret
		Stoa.IsSecret = function(_, v) return v == SECRET end
		rows.essential[1].isOnActualCooldown = SECRET
		assert(m:Ready(10060) == nil, "hidden value left to Stoa")
		Stoa.IsSecret = realSecret
		rows.essential[1].isOnActualCooldown = true
		SlashCmdList.STOA("cdm")
		m.enabled = false
		assert(SIM_CVARS.cooldownViewerEnabled == "1", "still on before restore")
		Stoa.GameSettings:Restore("cooldownViewerEnabled")
		assert(SIM_CVARS.cooldownViewerEnabled == "0", "game setting put back")
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Cooldown Manager: " .. e end
end
-- Keybinding: a form chip is a button a key can press, bound as a click.
if Stoa.modules.Bind and Stoa.modules.Bind.enabled then
	local ok, e = xpcall(function()
		local B = Stoa.modules.Bind
		local made = not _G.StoaFormChip1
		if made then _G.StoaFormChip1 = CreateFrame("Button", "StoaFormChip1", UIParent, "SecureActionButtonTemplate") end
		local found
		for _, button in ipairs(B:Buttons()) do
			if button == _G.StoaFormChip1 then found = button end
		end
		assert(found and found.stoaBindCommand == "CLICK StoaFormChip1:LeftButton", "form chip bindable")
		assert(Stoa.commands.bind ~= Stoa.commands.clicks, "/stoa bind opens keybinding, not click bindings")
		B:Start()
		B:Stop(true)
		if made then _G.StoaFormChip1 = nil end
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Keybinding: " .. e end
end
-- Logging reminder: entering a raid unlogged asks; Start logs; leaving stops.
if Stoa.modules.Logging and Stoa.modules.Logging.enabled then
	local ok, e = xpcall(function()
		local L = Stoa.modules.Logging
		local logging = false
		LoggingCombat = function(on) if on ~= nil then logging = on end return logging end
		local realInstance, realInfo = IsInInstance, GetInstanceInfo
		IsInInstance = function() return true, "raid" end
		GetInstanceInfo = function() return "Molten Core" end
		SIM_CVARS.advancedCombatLogging = "0"
		L:Check()
		assert(L.frame and L.frame:IsShown() and L.frame.state == "off", "asks in a raid")
		L:Start()
		assert(logging and L.frame.state == "on", "starts logging")
		assert(SIM_CVARS.advancedCombatLogging == "1", "advanced logging on")
		IsInInstance = function() return false, "none" end
		L:Check()
		assert(not logging, "stops on leaving")
		SlashCmdList.STOA("log test")
		IsInInstance, GetInstanceInfo = realInstance, realInfo
		Stoa.GameSettings:Restore("advancedCombatLogging")
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Logging: " .. e end
end
-- Pets: with a hungry pet out of a fight, the plaque fills and FEED shows;
-- with none, a Hunter is told to call one.
if Stoa.Pet and Stoa.Pet.enabled then
	local ok, e = xpcall(function()
		local P = Stoa.Pet
		local real = { UnitExists, C_PetInfo, GetPetActionInfo, UnitName, P.Keeper, UnitHealth, UnitHealthMax, Stoa.GetState }
		UnitHealth = function() return 700 end
		UnitHealthMax = function() return 1000 end
		Stoa.GetState = function() return "world" end
		UnitExists = function(u) return u == "player" or u == "pet" end
		UnitName = function(u) return u == "pet" and "Ashmane" or "Taer" end
		C_PetInfo = { GetPetHappiness = function() return 1, 75, 0 end, CanPetEatItem = function() return false end }
		GetPetActionInfo = function(i)
			if i == 9 then return "PET_MODE_DEFENSIVE", "PET_MODE_DEFENSIVE", true, true end
			return nil
		end
		P:UpdateAll()
		local words = table.concat(P:Words(), ",")
		assert(words:find("FEED ASHMANE"), "feed word: " .. words)
		UnitExists = function(u) return u == "player" end
		P.Keeper = function() return "HUNTER" end
		words = table.concat(P:Words(), ",")
		assert(words:find("CALL PET"), "call word: " .. words)
		UnitExists, C_PetInfo, GetPetActionInfo, UnitName, P.Keeper, UnitHealth, UnitHealthMax, Stoa.GetState = unpack(real)
		P:UpdateAll()
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Pet: " .. e end
end
-- Cast sequences: a /castsequence macro on a bar is found, and its
-- current step is read back by the spell's proper name.
do
	local ok, e = xpcall(function()
		local real = { GetActionInfo, GetMacroInfo, SecureCmdOptionParse, QueryCastSequence, C_Spell.GetSpellIDForSpellIdentifier, C_Spell.GetSpellName }
		local asked
		GetActionInfo = function(slot) if slot == 5 then return "macro", 1 end end
		GetMacroInfo = function() return "Shadow", 136207, "#showtooltip\r\n/castsequence reset=target Mind Blast, Shadow Word: Pain, Mind Flay" end
		SecureCmdOptionParse = function(msg) return msg end
		QueryCastSequence = function(seq) asked = seq return 2, nil, "shadow word: pain" end
		C_Spell.GetSpellIDForSpellIdentifier = function(name) return name == "shadow word: pain" and 589 or nil end
		C_Spell.GetSpellName = function(id) return id == 589 and "Shadow Word: Pain" or (real[6] and real[6](id)) end
		Stoa.Spells.ScanSequences()
		local seq = Stoa.Spells.anySequence()
		assert(seq == "reset=target Mind Blast, Shadow Word: Pain, Mind Flay", "sequence: " .. tostring(seq))
		local step = Stoa.Spells.sequenceStep(seq)
		assert(asked == seq and step == "Shadow Word: Pain", "step: " .. tostring(step))
		GetActionInfo, GetMacroInfo, SecureCmdOptionParse, QueryCastSequence, C_Spell.GetSpellIDForSpellIdentifier, C_Spell.GetSpellName = unpack(real)
		Stoa.Spells.ScanSequences()
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Sequence: " .. e end
end
-- Restock: tops a bundled item up to the count, in whole bundles.
if Stoa.Restock then
	local ok, e = xpcall(function()
		local real = { GetMerchantNumItems, GetMerchantItemLink, BuyMerchantItem, C_MerchantFrame, C_Item.GetItemCount, GetMoney }
		local bought = 0
		GetMerchantNumItems = function() return 1 end
		GetMerchantItemLink = function() return "|Hitem:159::|h[Refreshing Spring Water]|h" end
		BuyMerchantItem = function(_, n) bought = bought + (n or 1) end
		C_MerchantFrame = { GetItemInfo = function() return { name = "Refreshing Spring Water", price = 25, stackCount = 5, numAvailable = -1, isPurchasable = true } end }
		C_Item.GetItemCount = function() return 3 end
		GetMoney = function() return 100000 end
		Stoa.char.restock = { [159] = 20 }
		Stoa.Restock:Run()
		assert(bought == 20, "bought " .. bought .. " of 20")
		GetMerchantNumItems, GetMerchantItemLink, BuyMerchantItem, C_MerchantFrame, C_Item.GetItemCount, GetMoney = unpack(real)
		Stoa.char.restock = {}
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Restock: " .. e end
end
-- Shared layout: positions and look round-trip; a bad spot is refused.
do
	local ok, e = xpcall(function()
		local B = Stoa.Backup
		Stoa.char.positions = { halo = { "CENTER", "CENTER", 10, -20 } }
		Stoa.char.layouts = { HEALER = { party = { "TOP", "TOP", 0, -300 }, target = false } }
		Stoa.db.theme = "Tide"
		local text = B:ExportLayout()
		assert(text:find("^STOA%-LAYOUT1:"), "prefix")
		Stoa.char.positions, Stoa.char.layouts, Stoa.db.theme = {}, {}, "Bone"
		assert(B:Import(text), "imports")
		assert(Stoa.char.positions.halo[3] == 10, "position back")
		assert(Stoa.char.layouts.HEALER.party[4] == -300 and Stoa.char.layouts.HEALER.target == false, "role layout back")
		assert(Stoa.db.theme == "Tide", "look back")
		local good = B:Import('STOA-LAYOUT1:{["positions"]={["halo"]={"CENTER",1}},}')
		assert(not good, "bad spot refused")
		SlashCmdList.STOA("layout")
		Stoa.db.theme = "Bone"
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Shared layout: " .. e end
end
-- Pull countdown: in a raid the combat look comes early and goes again on cancel.
do
	local ok, e = xpcall(function()
		local realRaid = IsInRaid
		IsInRaid = function() return true end
		if Stoa:IsPractising() then SlashCmdList.STOA("combat") end
		assert(Stoa:GetState() == Stoa.STATE_WORLD, "starts out of combat")
		Stoa.db.countdownCombat = "raid"
		Stoa:Fire("START_PLAYER_COUNTDOWN", "Player-1", 10, 10, true)
		assert(Stoa:GetState() == Stoa.STATE_COMBAT, "countdown brings the combat look")
		Stoa:Fire("CANCEL_PLAYER_COUNTDOWN", "Player-1", true)
		assert(Stoa:GetState() == Stoa.STATE_WORLD, "cancel puts it back")
		Stoa.db.countdownCombat = "off"
		Stoa:Fire("START_PLAYER_COUNTDOWN", "Player-1", 10, 10, true)
		assert(Stoa:GetState() == Stoa.STATE_WORLD, "off leaves it")
		Stoa.db.countdownCombat = "raid"
		IsInRaid = realRaid
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Pull countdown: " .. e end
end
-- Console time of day: night blends in a cold sky, midday is the theme's own.
do
	local console = Stoa.modules.Grimoire
	if console and console.lightAt then
		if console.lightAt(13).mix ~= 0 then SIM_ERRORS[#SIM_ERRORS + 1] = "Daylight: midday isn't the theme's colour" end
		local night = console.lightAt(1)
		if not (night.b > night.r and night.mix > 0.3) then SIM_ERRORS[#SIM_ERRORS + 1] = "Daylight: night isn't cold" end
		Stoa.daylight = night
		local r, g, b = Stoa:Color("daylit")
		local ar, ag, ab = Stoa:Color("accent")
		if not (b - r > ab - ar) then SIM_ERRORS[#SIM_ERRORS + 1] = "Daylight: night accent isn't cooler" end
		Stoa.daylight = nil
		console.previewHour = 1
		console:UpdateDaylight()
		-- Only Leather and Classic have trim for the sky to light.
		local leather = (Stoa.db.material or "leather") == "leather" or Stoa.db.material == "classic" or Stoa.db.material == "forge"
		if leather and not (Stoa.daylight and Stoa.daylight.mix > 0.3) then SIM_ERRORS[#SIM_ERRORS + 1] = "Daylight: preview hour not shown" end
		if not leather and Stoa.daylight then SIM_ERRORS[#SIM_ERRORS + 1] = "Daylight: lit outside Leather" end
		console.previewHour = nil
		console:UpdateDaylight()
	end
end
-- Finished quests on the XP bar: only quests ready to hand in count, not
-- talk-to quests with no objectives or hidden tracking quests.
do
	local xpbar = Stoa.modules.XPBar
	if xpbar and xpbar.QuestXP then
		local saved, savedXP = C_QuestLog, GetQuestLogRewardXP
		local quests = {
			{ questID = 1, objectives = { { finished = true }, { finished = true } } },
			{ questID = 2, objectives = { { finished = true }, { finished = false } } },
			{ questID = 3, objectives = {} },
			{ questID = 4, objectives = {}, ready = true },
			{ questID = 5, objectives = { { finished = true } }, isHidden = true },
		}
		local byID = {}
		for _, q in ipairs(quests) do byID[q.questID] = q end
		C_QuestLog = {
			GetNumQuestLogEntries = function() return #quests end,
			GetInfo = function(i) return quests[i] end,
			IsComplete = function() return true end,
			IsFailed = function() return false end,
			GetQuestObjectives = function(id) return byID[id].objectives end,
			ReadyForTurnIn = function(id) return byID[id].ready or false end,
		}
		GetQuestLogRewardXP = function() return 100 end
		local ok, xp, count = pcall(xpbar.QuestXP, xpbar)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Quest XP: " .. tostring(xp)
		elseif count ~= 2 or xp ~= 200 then SIM_ERRORS[#SIM_ERRORS + 1] = ("Quest XP: counted %s quests, %s XP (want 2, 200)"):format(tostring(count), tostring(xp)) end
		C_QuestLog, GetQuestLogRewardXP = saved, savedXP
	end
end
-- Dungeon names as Forever gives them find STOA's boss lists.
do
	local find = Stoa.Dungeons and Stoa.Dungeons.find
	if find then
		for game, ours in pairs({ ["Stormwind Stockade"] = "The Stockade", ["Deadmines"] = "The Deadmines", ["the stockade"] = "The Stockade", ["Sunken Temple"] = "The Temple of Atal'Hakkar", ["Scarlet Monastery - Library"] = "Scarlet Monastery" }) do
			local found = find(game)
			if not (found and found.name == ours) then SIM_ERRORS[#SIM_ERRORS + 1] = "Dungeons: " .. game .. " found " .. tostring(found and found.name) end
		end
		if find("Elwynn Forest") or find("The") then SIM_ERRORS[#SIM_ERRORS + 1] = "Dungeons: a zone matched a dungeon" end
	end
end
-- Trainer window: the skill bar, the Settings dropdown and the rows dressed.
do
	if Stoa.modules.Windows then
		local frame = CreateFrame("Frame", "ClassTrainerFrame", UIParent)
		local bar = CreateFrame("StatusBar", "ClassTrainerStatusBar", frame)
		for _, suffix in ipairs({ "Left", "Right", "Middle", "Background" }) do bar:CreateTexture("ClassTrainerStatusBar" .. suffix) end
		bar.rankText = bar:CreateFontString("ClassTrainerStatusBarSkillRank")
		frame.FilterDropdown = CreateFrame("Button", nil, frame)
		frame.FilterDropdown.Background = frame.FilterDropdown:CreateTexture()
		frame.FilterDropdown.Text = frame.FilterDropdown:CreateFontString()
		local step = CreateFrame("Button", nil, frame)
		step.icon = step:CreateTexture()
		step.selectedTex = step:CreateTexture()
		step.disabledBG = step:CreateTexture()
		frame.skillStepButton = step
		frame.Inset = CreateFrame("Frame", nil, frame)
		frame.Inset.GetPoint = function() return "TOPLEFT", frame, "TOPLEFT", 4, -60 end
		-- Opening a trainer dresses it, even when the trainer addon's load
		-- was missed (Forever loads its bootstrap part at startup).
		fire("TRAINER_SHOW")
		if not bar.stoaDressed then SIM_ERRORS[#SIM_ERRORS + 1] = "Trainer: skill bar not dressed" end
		if not frame.FilterDropdown.stoaDressed then SIM_ERRORS[#SIM_ERRORS + 1] = "Trainer: Settings dropdown not dressed" end
		if not step.stoaRow then SIM_ERRORS[#SIM_ERRORS + 1] = "Trainer: skill row not dressed" end
		if not frame.stoaBarRow then SIM_ERRORS[#SIM_ERRORS + 1] = "Trainer: skill bar not moved to its own row" end
		frame:Hide()
		_G.ClassTrainerFrame, _G.ClassTrainerStatusBar = nil, nil
	end
end

-- Tips: the Ready line shows a teaser with no jobs, right-click marks it.
do
	local console, tips = Stoa.modules.Grimoire, Stoa.modules.Tips
	if console and console.roleNote and tips and tips.enabled then
		local ok, e = xpcall(function()
			local real = { console.Jobs }
			console.Jobs = function() return {} end
			StoaDB.tipsSeen, tips.current, tips.started = nil, nil, nil
			console:UpdateJobs()
			local note = console.roleNote
			assert(note:IsShown() and note.tip, "no tip on an empty Ready line")
			local first = note.tip[1]
			assert(note.words:GetText() == note.tip[2], "teaser reads " .. tostring(note.words:GetText()))
			note:GetScript("OnEnter")(note)
			note:GetScript("OnClick")(note, "RightButton")
			assert(StoaDB.tipsSeen[first], "right-click didn't mark the tip")
			assert(note.tip and note.tip[1] ~= first, "the next tip didn't take its place")
			for _, tip in ipairs(tips.LIST) do assert(tips:Where(tip), "no place for tip " .. tip[1]) end
			for _, tip in ipairs(tips.LIST) do StoaDB.tipsSeen[tip[1]] = true end
			console:UpdateJobs()
			assert(not note:IsShown(), "the line shows with every tip marked")
			StoaDB.tipsSeen, tips.current = nil, nil
			console.Jobs = real[1]
			local away = Stoa.modules.Away
			if away then
				away:Build()
				away:NextTip()
				assert((away.tip:GetText() or "") ~= "", "no tip on the away screen")
			end
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Tips: " .. e end
	end
end
-- Full bags: the card offers grey first, never a quest item or gear, asks
-- twice for anything not grey, and deletes only what the cursor then holds.
do
	local ok, e = xpcall(function()
		local F = Stoa.modules.FullBags
		assert(F and F.Show, "FullBags loaded")
		local bags = {
			{ itemID = 11, itemName = "Cracked Bill", stackCount = 3, quality = 0, iconFileID = 1 },
			{ itemID = 12, itemName = "Tough Jerky", stackCount = 2, quality = 1, iconFileID = 1 },
			{ itemID = 13, itemName = "Quest Thing", stackCount = 1, quality = 1, iconFileID = 1 },
			{ itemID = 14, itemName = "Plain Sword", stackCount = 1, quality = 1, iconFileID = 1 },
			{ itemID = 15, itemName = "Ruined Pelt", stackCount = 1, quality = 0, iconFileID = 1 },
			{ itemID = 16, itemName = "Bound Token", stackCount = 1, quality = 1, iconFileID = 1, hasNoValue = true },
			{ itemID = 17056, itemName = "Light Feather", stackCount = 5, quality = 0, iconFileID = 1 },
			{ itemID = 18, itemName = "Some Reagent", stackCount = 1, quality = 0, iconFileID = 1 },
			{ itemID = 19, itemName = "Runed Rod", stackCount = 1, quality = 1, iconFileID = 1 },
			{ itemID = 20, itemName = "Spiced Stew", stackCount = 1, quality = 1, iconFileID = 1 },
		}
		-- The jerky only feeds; the stew also leaves a buff and must stay.
		local uses = { [12] = "Use: Restores 61 health over 18 sec. Must remain seated while eating.",
			[20] = "Use: Restores 552 health over 24 sec. Must remain seated while eating. If you spend at least 10 seconds eating you will become well fed and gain 6 Stamina and Spirit for 15 min." }
		C_TooltipInfo = C_TooltipInfo or {}
		local realTip = C_TooltipInfo.GetBagItem
		C_TooltipInfo.GetBagItem = function(bag, slot)
			local item = bag == 0 and bags[slot]
			return { lines = { { leftText = item and item.itemName or "" }, { leftText = item and uses[item.itemID] or "" } } }
		end
		local info = { [11] = { 0, 4, "", 15 }, [12] = { 1, 125, "", 0 }, [13] = { 1, 50, "", 12 }, [14] = { 1, 900, "INVTYPE_WEAPON", 2 }, [15] = { 0, 31, "", 15 }, [17056] = { 0, 1, "", 15 }, [18] = { 0, 1, "", 5 }, [19] = { 1, 24, "", 7 }, [20] = { 1, 2, "", 0 } }
		local real = { C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo, C_Container.GetContainerNumFreeSlots, C_Container.PickupContainerItem,
			C_Item.GetItemInfo, GetItemInfo, DeleteCursorItem, GetCursorInfo, ClearCursor, C_Container.GetContainerItemQuestInfo }
		local cursor, deleted = nil, {}
		C_Container.GetContainerNumSlots = function(bag) return bag == 0 and #bags or 0 end
		C_Container.GetContainerItemInfo = function(bag, slot) return bag == 0 and bags[slot] or nil end
		C_Container.GetContainerNumFreeSlots = function() return 0, 0 end
		C_Container.GetContainerItemQuestInfo = function() return {} end
		C_Container.PickupContainerItem = function(bag, slot) cursor = bags[slot] and bags[slot].itemID end
		local function itemInfo(id)
			local i = info[tonumber(id) or (type(id) == "string" and tonumber(id:match("item:(%d+)")))]
			if not i then return nil end
			return "x", nil, i[1], nil, nil, nil, nil, nil, i[3], nil, i[2], i[4], 0
		end
		C_Item.GetItemInfo, GetItemInfo = itemInfo, itemInfo
		-- Items.info holds the game's function from load: answer for it here.
		local realItemsInfo = Stoa.Items.info
		Stoa.Items.info = function(id)
			local i = info[tonumber(id) or (type(id) == "string" and tonumber(id:match("item:(%d+)")))]
			if i then return i[1], i[2], i[3], i[4], 0 end
		end
		GetCursorInfo = function() if cursor then return "item", cursor end end
		ClearCursor = function() cursor = nil end
		DeleteCursorItem = function()
			deleted[#deleted + 1] = cursor
			for slot, item in pairs(bags) do if item.itemID == cursor then bags[slot] = nil end end
			cursor = nil
		end
		F:OnEnable()
		F:Show()
		local rows = F.card.rows
		assert(rows[1].candidate.id == 11 and rows[2].candidate.id == 15 and rows[3].candidate.id == 12, "grey by value, then white")
		for _, row in ipairs(rows) do assert(row.candidate.id ~= 13 and row.candidate.id ~= 14 and row.candidate.id ~= 16 and row.candidate.id ~= 17056 and row.candidate.id ~= 18 and row.candidate.id ~= 19 and row.candidate.id ~= 20, "no quest item, gear, reagent, trade good, buff food or unsellable") end
		-- A white item asks first; leaving takes the ask back.
		rows[3]:GetScript("OnClick")(rows[3], "LeftButton")
		assert(#deleted == 0 and rows[3].asked, "white asks first")
		rows[3]:GetScript("OnLeave")(rows[3])
		assert(not rows[3].asked, "leaving cancels")
		rows[3]:GetScript("OnClick")(rows[3], "LeftButton")
		rows[3]:GetScript("OnClick")(rows[3], "LeftButton")
		assert(#deleted == 1 and deleted[1] == 12, "second click destroys the white stack")
		rows[1]:GetScript("OnClick")(rows[1], "LeftButton")
		assert(#deleted == 2 and deleted[2] == 11, "grey goes on one click")
		-- The slot changed under the card: nothing is deleted.
		local stale = F.card.rows[1].candidate
		assert(stale and stale.id == 15, "the next grey moves up")
		bags[5] = { itemID = 14, itemName = "Plain Sword", stackCount = 1, quality = 1, iconFileID = 1 }
		rows[1]:GetScript("OnClick")(rows[1], "LeftButton")
		assert(#deleted == 2, "a changed slot is left alone")
		-- A preview never destroys.
		F:Hide()
		SlashCmdList.STOA("fullbags")
		local first = F.card.rows[1]
		if first.candidate then
			first:GetScript("OnClick")(first, "LeftButton"); first:GetScript("OnClick")(first, "LeftButton")
		end
		assert(#deleted == 2, "the preview destroys nothing")
		F:Hide()
		Stoa.Items.info = realItemsInfo
		C_TooltipInfo.GetBagItem = realTip
		C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo, C_Container.GetContainerNumFreeSlots, C_Container.PickupContainerItem,
			C_Item.GetItemInfo, GetItemInfo, DeleteCursorItem, GetCursorInfo, ClearCursor, C_Container.GetContainerItemQuestInfo = unpack(real, 1, 10)
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Full bags: " .. e end
end
-- Settings window: every page and a search drawn, every setting changed
-- and put back, the lists added to and taken from, a dropdown by keys.
do
	local ok, e = xpcall(function()
		local O, W = Stoa.Options, Stoa.SettingsWindow
		assert(#O.list > 120, "settings listed: " .. #O.list)
		-- Tests above changed reload settings since login; count from here.
		O.snapshot()
		SlashCmdList.STOA("")
		assert(W.page and W.page:IsShown(), "window shows")
		for _, page in ipairs(O.PAGES) do
			W:Show(page[1])
			for _, entry in ipairs(O.onPage(page[1])) do W:Describe(entry) end
		end
		W.search:SetText("camera")
		W.search:GetScript("OnTextChanged")(W.search)
		assert(#O.search("camera") > 0, "search finds camera")
		assert(#O.search("zzzz nothing") == 0, "search finds nothing")
		W.search:SetText("")
		W.search:GetScript("OnTextChanged")(W.search)
		for _, entry in ipairs(O.list) do
			W:Show(entry.page)
			if entry.kind == "toggle" then
				local was = O.value(entry)
				O.set(entry, not was); O.set(entry, was)
				assert(O.value(entry) == was, entry.id .. " put back")
			elseif entry.kind == "choice" and not entry.set then
				local was = O.value(entry)
				for _, option in ipairs(entry.options) do O.set(entry, option[1]) end
				O.set(entry, was)
			elseif entry.kind == "slots" then
				-- Every tile onto every card, the tools, then the console's own:
				-- a caption's list, its tools and the ghost card.
				local c, row = Stoa.modules.Grimoire, W.rowFor(entry)
				local was = c:Shelf()
				for _, well in ipairs(row.wells) do
					if well:IsShown() then
						well:GetScript("OnClick")(well)
						for _, tile in ipairs(row.tiles) do tile:GetScript("OnClick")(tile) end
					end
				end
				for _, tool in ipairs(row.tools) do tool:GetScript("OnClick")(tool) end
				c.db.shelf = { "ready", "journey", "company" }
				c:ShelfPut(nil, "week")
				assert(c:Shelf()[1] == "week" and #c:Shelf() == 4, "add goes on the left")
				c:ShelfPut(1, "company")
				assert(c:Shelf()[1] == "company" and c:Shelf()[4] == "week", "a card on the shelf trades places")
				c:ShelfMove(1, 1)
				assert(c:Shelf()[2] == "company", "move right")
				c:ShelfRemove(2)
				assert(#c:Shelf() == 3, "take off")
				c.db.shelf = { "empty", "ready" }
				assert(#c:Shelf() == 1, "old empty cards drop out")
				c.shelfRoom = 196 * 3 + 40
				local list, out = c:ShelfPlan(nil, "meter1")
				c.shelfRoom = nil
				c.db.shelf = { "ready", "journey", "company" }
				if c.frame and not c.slimCard and not c.db.freeRight then
					-- The sim's screen has no width, so no card is placed: make the handle.
					local handle = c:EmptyHandle(1)
					handle:GetScript("OnEnter")(handle)
					assert(c.shelfTools and c.shelfTools:IsShown(), "caption shows its tools")
					c.shelfTools.buttons[2]:GetScript("OnClick")(c.shelfTools.buttons[2])
					assert(c:Shelf()[2] == "ready", "tool moves the card")
					handle:GetScript("OnClick")(handle)
					handle:GetScript("OnLeave")(handle)
					assert(StoaSettingsMenu and StoaSettingsMenu:IsShown(), "caption opens the list")
					StoaSettingsMenu.rows[1]:GetScript("OnClick")(StoaSettingsMenu.rows[1])
					assert(c:Shelf()[1] == "ready", "list sets the card")
					local ghost = c:ShelfGhost()
					ghost:GetScript("OnEnter")(ghost)
					ghost:GetScript("OnClick")(ghost)
					assert(StoaSettingsMenu:IsShown(), "ghost opens the list")
					StoaSettingsMenu.rows[4]:GetScript("OnClick")(StoaSettingsMenu.rows[4])
					assert(#c:Shelf() == 4, "ghost adds a card")
					ghost:GetScript("OnLeave")(ghost)
				end
				c.db.shelf = was
				c:FitPages()
				assert(#c:Shelf() == #was, "shelf put back")
			elseif entry.kind == "words" then
				local before, had = #entry.items(), {}
				for _, item in ipairs(entry.items()) do had[item[1]] = true end
				entry.add((entry.id == "junkList" and "6948") or (entry.id == "restockList" and "6948 5") or "Simword")
				assert(#entry.items() == before + 1, entry.id .. " added")
				local last
				for _, item in ipairs(entry.items()) do if not had[item[1]] then last = item[1] end end
				entry.remove(last)
				assert(#entry.items() == before, entry.id .. " taken off")
			end
		end
		local waiting = {}
		for _, entry in ipairs(O.list) do if O.waiting(entry) then waiting[#waiting + 1] = entry.id .. "=" .. tostring(O.start[entry.id]) .. ">" .. tostring(O.value(entry)) end end
		assert(#waiting == 0, "nothing waits for a reload after putting back: " .. table.concat(waiting, " "))
		-- A reload setting changed shows in the footer.
		W:Show("plates")
		O.set(O.byId.platesOn, false)
		assert(O.pending() == 1, "one change waits")
		O.set(O.byId.platesOn, true)
		-- More opens and shuts; each page keeps a few everyday settings; a
		-- change is listed on What I've changed and a right-click puts it back.
		W:Show("combat")
		local shown, more = O.onPage("combat")
		assert(#shown > 0 and #more > 0, "combat page folds")
		W.fold:GetScript("OnClick")(W.fold)
		assert(Stoa.db.settingsMore.combat, "More opened")
		W.fold:GetScript("OnClick")(W.fold)
		assert(not Stoa.db.settingsMore.combat, "More shut")
		for _, page in ipairs(O.PAGES) do
			if page[1] ~= "changed" and page[1] ~= "parts" then
				-- As a player sees them: a Style's own settings show only under it.
				local everyday = {}
				for _, entry in ipairs((O.onPage(page[1]))) do
					if O.shown(entry) then everyday[#everyday + 1] = entry end
				end
				assert(#everyday >= 3 and #everyday <= 9, page[1] .. " everyday settings: " .. #everyday)
			end
		end
		-- Parts: each stands for a setting on another page and moves it.
		W:Show("parts")
		assert(#O.parts() >= 15, "parts listed: " .. #O.parts())
		for _, part in ipairs(O.parts()) do
			W:Describe(part)
			if part.kind == "toggle" then
				local was = O.value(part)
				O.set(part, not was)
				assert(O.value(O.byId[part.startId]) == not was, part.id .. " moves its setting")
				O.set(part, was)
			end
		end
		assert(O.pending() == 0, "parts put back leave nothing waiting")
		local before = #O.changed()
		O.set(O.byId.fastLoot, false)
		assert(#O.changed() == before + 1, "a change is listed")
		W:Show("changed")
		local changedRow = W.rowFor(O.byId.fastLoot)
		changedRow:GetScript("OnMouseUp")(changedRow, "RightButton")
		assert(#O.changed() == before, "right-click puts it back")
		-- The theme list: open it, step down by key, choose with Enter.
		W:Show("look")
		local was = Stoa.db.theme
		local select = W.rowFor(O.byId.theme).control
		select:GetScript("OnClick")(select)
		local menu = StoaSettingsMenu
		assert(menu and menu:IsShown(), "theme list open")
		menu:GetScript("OnKeyDown")(menu, "DOWN")
		menu:GetScript("OnKeyDown")(menu, "ENTER")
		assert(Stoa.db.theme ~= was, "theme chosen by keys")
		O.set(O.byId.theme, was)
		-- Click a toggle and a segment as a player would.
		W:Show("comforts")
		local toggle = W.rowFor(O.byId.fastLoot).control
		toggle:GetScript("OnClick")(toggle)
		assert(Stoa.modules.Comforts.db.fastLoot == false, "toggle clicked")
		toggle:GetScript("OnClick")(toggle)
		W:Show("console")
		local glanceRow = W.rowFor(O.byId.glanceLines)
		local line = glanceRow.lines[1]
		line:GetScript("OnClick")(line)
		line.pin:GetScript("OnClick")(line.pin)
		line.pin:GetScript("OnClick")(line.pin)
		line:GetScript("OnClick")(line)
		glanceRow.places.buttons[3]:GetScript("OnClick")(glanceRow.places.buttons[3])
		W:Show("console")
		W:Show("mapchat")
		W:Defaults(); W:Defaults()
		W:Hide()
	end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Settings window: " .. e end
end
-- At a glance: every situation, hover and click each line, pin and reset.
local glance = Stoa.modules.Tally
if glance and glance.rows then
	local realInstance = IsInInstance
	glance.columns = 2
	for _, kind in ipairs({ "none", "party", "raid" }) do
		IsInInstance = function() return kind ~= "none", kind end
		local ok, e = xpcall(function()
			glance:Refresh()
			for _, row in ipairs(glance.rows) do
				if row.key then
					local enter, click, leave = row:GetScript("OnEnter"), row:GetScript("OnClick"), row:GetScript("OnLeave")
					if enter then enter(row) end
					if click then click(row, "LeftButton") end
					if leave then leave(row) end
				end
			end
			local first = glance:Chosen()[1]
			if first then glance:Pin(first); glance:Pin(first) end
			glance:Toggle("clock"); glance:Toggle("clock"); glance:Reset()
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "At a glance (" .. kind .. "): " .. e end
		drain()
	end
	IsInInstance = realInstance
end
-- The experience bar: a stand-in for Blizzard's container (an experience
-- bar and a reputation bar, two dividers), dressed, then swapped about the
-- way Blizzard does as you level and change faction.
do
	local xpbar = Stoa.modules.XPBar
	if xpbar and xpbar.Dress then
		local ok, e = xpcall(function()
			local container = NewObject("Frame", UIParent, "MainStatusTrackingBarContainer")
			container.BarFrameTexture = container:CreateTexture()
			local function bar(index)
				local b = NewObject("Frame", container)
				b.barIndex = index
				b.StatusBar = NewObject("StatusBar", b)
				b.StatusBar.Background = b.StatusBar:CreateTexture()
				b.StatusBar.SetBarTexture = function(own, tex) own:SetStatusBarTexture(tex) end
				b.OverlayFrame = NewObject("Frame", b)
				b.OverlayFrame.Text = b.OverlayFrame:CreateFontString()
				return b
			end
			local xp, rep = bar(4), bar(1)
			xp.ExhaustionLevelFillBar = xp:CreateTexture()
			xp.ExhaustionTick = NewObject("Button", xp)
			xp.ExhaustionTick.Normal = xp.ExhaustionTick:CreateTexture()
			rep.UpdateBarTextures = function(own, level, blue) own.StatusBar:SetBarTexture("rep") end
			container.bars = { [1] = rep, [4] = xp }
			local dividers = {}
			for i = 1, 2 do
				local d = NewObject("Frame", container)
				d.BarDividerTexture = d:CreateTexture()
				dividers[i] = d
			end
			container.HorizontalDividersPool = { EnumerateActive = function() local i = 0 return function() i = i + 1 return dividers[i] end end }
			container.UpdateDividers = function() end
			container.ResizeContainerBars = function() end
			container.ApplyPendingBarToShow = function() end
			container.GetShownBar = function() return xp end
			StatusTrackingBarManager = NewObject("Frame", UIParent, "StatusTrackingBarManager")
			xpbar:Dress()
			xp.StatusBar:SetValue(0.5)
			container:ApplyPendingBarToShow()
			xpbar:Fade(true)
			xpbar:Fade(false)
			xp.StatusBar:SetBarTexture("UI-HUD-ExperienceBar-Fill-Rested")
			rep:UpdateBarTextures(6, false)
			rep:UpdateBarTextures(2, true)
			container:UpdateDividers(20)
			container:ResizeContainerBars()
			Stoa:Fire("STOA_THEME_CHANGED")
			if not (xp.stoaDressed and rep.stoaDressed and container.stoaDressed) then
				error("not dressed")
			end
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Experience bar: " .. e end
		drain()
	end
end
-- Your shield: shown out of combat with a plain amount, hidden at none.
UnitGetTotalAbsorbs = function() return 1200 end
fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
drain()
do
	local halo = Stoa.modules.Halo
	if halo and halo.shield and not halo.shield:IsShown() then
		SIM_ERRORS[#SIM_ERRORS + 1] = "Shield gauge: hidden with a shield up"
	end
end
-- The tank watch wears the target's plaque: medallion, rounded bar, power.
do
	local party = Stoa.modules.Party
	if party and party.watch then
		party:PreviewWatch()
		local watch = party.watch
		if watch.percent:GetText() ~= "62%" or not watch.plaque.medallion then SIM_ERRORS[#SIM_ERRORS + 1] = "Tank watch: preview not on the target's plaque" end
		party:UpdateWatchPower("player")
	end
end
-- A player target's caption names their race and class.
do
	local halo = Stoa.modules.Halo
	if halo and halo.target and halo.target.caption then
		local realExists, realPlayer = UnitExists, UnitIsPlayer
		UnitExists = function(u) return u == "player" or u == "target" end
		UnitIsPlayer = function(u) return u == "player" or u == "target" end
		halo:UpdateTarget()
		-- Matte's slab rows put them at the line's far end, in the cue.
		local words = (halo.target.caption:GetText() or "") .. " " .. (halo.target.cue:GetText() or "")
		if not words:find("HUMAN") then SIM_ERRORS[#SIM_ERRORS + 1] = "Target caption: no race for a player (" .. words .. ")" end
		UnitExists, UnitIsPlayer = realExists, realPlayer
	end
end
-- Items your quests still need, read from the log's item goals.
do
	local realNum, realInfo, realGoals = C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, C_QuestLog.GetQuestObjectives
	C_QuestLog.GetNumQuestLogEntries = function() return 2, 2 end
	C_QuestLog.GetInfo = function(i) return { questID = 100 + i, isHeader = false } end
	C_QuestLog.GetQuestObjectives = function(id)
		if id == 101 then return { { type = "item", text = "Scaber Stalk: 2/5", finished = false } } end
		return { { type = "item", text = "Death Cap: 1/1", finished = true }, { type = "monster", text = "Defias slain: 0/5" } }
	end
	fire("QUEST_LOG_UPDATE")
	drain()
	local items = Stoa.Items
	if not items.questNeeds(nil, "Scaber Stalk") then SIM_ERRORS[#SIM_ERRORS + 1] = "Quest needs: Scaber Stalk missed" end
	if items.questNeeds(nil, "Death Cap") then SIM_ERRORS[#SIM_ERRORS + 1] = "Quest needs: a finished goal counted" end
	if items.questNeeds(nil, "Defias") then SIM_ERRORS[#SIM_ERRORS + 1] = "Quest needs: a kill goal counted" end
	C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, C_QuestLog.GetQuestObjectives = realNum, realInfo, realGoals
	fire("QUEST_LOG_UPDATE")
	drain()
end
-- The sparkle under the game's interact icon: shown for an object's
-- plate, hidden for an NPC's or none.
do
	local comforts = Stoa.modules.Comforts
	if comforts then
		comforts.db.questGlow = true
		local plate = CreateFrame("Frame", nil, UIParent)
		local realExists, realGO, realPlate = UnitExists, UnitIsGameObject, C_NamePlate.GetNamePlateForUnit
		local isObject = true
		UnitExists = function(u) if u == "softinteract" then return true end return realExists(u) end
		UnitIsGameObject = function(u) return u == "softinteract" and isObject end
		C_NamePlate.GetNamePlateForUnit = function(u) if u == "softinteract" then return plate end end
		fire("PLAYER_SOFT_INTERACT_CHANGED", "", "")
		drain()
		local frame = comforts.sparkleFrame
		if not (frame and frame:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Sparkle: not shown for an object" end
		isObject = false
		fire("PLAYER_SOFT_INTERACT_CHANGED", "", "")
		drain()
		if frame and frame:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Sparkle: shown for an NPC" end
		UnitExists, UnitIsGameObject, C_NamePlate.GetNamePlateForUnit = realExists, realGO, realPlate
		comforts.db.questGlow = false
		fire("PLAYER_SOFT_INTERACT_CHANGED", "", "")
		drain()
	end
end
-- Finished quests on the experience bar: a stretch past the fill for the
-- experience a finished quest gives, and none without one.
do
	local xpbar = Stoa.modules.XPBar
	if xpbar and xpbar.enabled then
		local container = CreateFrame("Frame", "MainStatusTrackingBarContainer", UIParent)
		local bar = CreateFrame("Frame", nil, container)
		bar:SetSize(1000, 10)
		bar.StatusBar = CreateFrame("StatusBar", nil, bar)
		bar.StatusBar:SetSize(1000, 6)
		bar.StatusBar.GetWidth = function() return 1000 end
		bar.StatusBar:SetMinMaxValues(0, 10000)
		bar.StatusBar:SetValue(2500)
		bar.ExhaustionLevelFillBar = bar:CreateTexture()
		container.bars = { bar }
		local realNum, realInfo, realComplete, realXP = C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, C_QuestLog.IsComplete, GetQuestLogRewardXP
		C_QuestLog.GetNumQuestLogEntries = function() return 2 end
		C_QuestLog.GetInfo = function(i) return { questID = 100 + i, title = "Q" .. i } end
		C_QuestLog.IsComplete = function(id) return id == 101 end
		local realObjectives = C_QuestLog.GetQuestObjectives
		C_QuestLog.GetQuestObjectives = function(id) return { { finished = id == 101 } } end
		GetQuestLogRewardXP = function(id) return 1500 end
		xpbar:UpdateQuests()
		local stretch = bar.StatusBar.stoaQuests
		if not (stretch and stretch:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Quest XP: no stretch for a finished quest"
		else
			local width
			stretch.SetWidth = function(_, w) width = w end
			xpbar:UpdateQuests()
			if not (width and math.abs(width - 150) < 1) then SIM_ERRORS[#SIM_ERRORS + 1] = "Quest XP: stretch width " .. tostring(width) end
		end
		C_QuestLog.IsComplete = function() return false end
		xpbar:UpdateQuests()
		if stretch and stretch:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Quest XP: stretch shown with nothing finished" end
		C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, C_QuestLog.IsComplete, GetQuestLogRewardXP = realNum, realInfo, realComplete, realXP
		C_QuestLog.GetQuestObjectives = realObjectives
		container.bars = {}
	end
end
-- The price of one in a stack: 6 scales selling for 4s 50c are 75c each.
do
	local tooltip = Stoa.modules.Tooltip
	if tooltip and tooltip.EachPrice then
		local added
		local tip = { GetItem = function() return "Slimy Murloc Scale", "|Hitem:5784|h[Slimy Murloc Scale]|h" end, AddLine = function(_, text) added = text end }
		local realInfo = C_Item.GetItemInfo
		C_Item.GetItemInfo = function() return "Slimy Murloc Scale", nil, 1, 10, 0, "Tradeskill", "Trade Goods", 20, "", 0, 75 end
		tooltip:EachPrice(tip, { price = 450 })
		if not (added and added:find("Each")) then SIM_ERRORS[#SIM_ERRORS + 1] = "Each price: no line for a stack of 6" end
		added = nil
		tooltip:EachPrice(tip, { price = 75 })
		if added then SIM_ERRORS[#SIM_ERRORS + 1] = "Each price: a line for a single item" end
		C_Item.GetItemInfo = realInfo
	end
end
-- The unit tooltip's identity line: a player reads "33 Gnome Mage" with the
-- class and faction lines gone, a guild in brackets, a mob "20 Humanoid"
-- with its difficulty, the item level beside the line and not under it.
do
	local tooltip = Stoa.modules.Tooltip
	if tooltip and tooltip.Identity and Stoa:IsModuleEnabled("Tooltip") then
		local ok, e = xpcall(function()
			local function card(texts)
				local tip = CreateFrame("Frame", "StoaSimTip")
				local lines, pairsAdded = {}, {}
				local function add(text)
					local i = #lines + 1
					local fs = _G["StoaSimTipTextLeft" .. i] or tip:CreateFontString()
					_G["StoaSimTipTextLeft" .. i] = fs
					local held, shown = text, true
					fs.SetText = function(_, v) held = v end
					fs.GetText = function() return held end
					fs.Hide = function() shown = false end
					fs.IsShown = function() return shown end
					lines[i] = fs
				end
				for _, text in ipairs(texts) do add(text) end
				tip.NumLines = function() return #lines end
				tip.AddLine = function(_, text) add(text) end
				tip.AddDoubleLine = function(_, left, right) add(left) pairsAdded[left] = right end
				tip.GetUnit = function() return "x", "mouseover" end
				tip.Show = function() end
				return tip, lines, pairsAdded
			end
			local real = { UnitIsPlayer, UnitLevel, UnitEffectiveLevel, UnitRace, UnitClass, UnitFactionGroup, UnitCreatureType,
				UnitCanAttack, UnitExists, UnitGUID, UnitClassification, GetGuildInfo, UnitIsUnit, UnitIsDeadOrGhost }
			local player, level, faction, attack = true, 33, "Alliance", false
			UnitIsPlayer = function() return player end
			UnitLevel = function() return level end
			UnitEffectiveLevel = UnitLevel
			UnitRace = function() return "Gnome", "Gnome" end
			UnitClass = function() return "Mage", "MAGE" end
			UnitFactionGroup = function(u) if u == "player" then return "Alliance", "Alliance" end return faction, faction end
			UnitCreatureType = function() return "Humanoid" end
			UnitCanAttack = function() return attack end
			UnitExists = function() return false end
			UnitGUID = function() return "Player-1-0001" end
			UnitClassification = function() return "normal" end
			UnitIsUnit = function() return false end
			UnitIsDeadOrGhost = function() return false end
			GetGuildInfo = function() return "Stonespine Company" end
			tooltip.ItemLevel = function() return 25 end

			local tip, lines, added = card({ "Terraof Daice", "Stonespine Company", "Level 33 Gnome (Player)", "Mage", "Alliance" })
			tooltip:DressUnit(tip)
			local id = lines[3]:GetText()
			assert(id:find("33 Gnome", 1, true) and id:find("Mage", 1, true) and not id:find("Player", 1, true) and not id:find("Level", 1, true), "a player's line reads " .. id)
			assert(lines[2]:GetText() == "<Stonespine Company>", "the guild reads " .. tostring(lines[2]:GetText()))
			assert(not lines[4]:IsShown() and not lines[5]:IsShown(), "the class and faction lines stayed")
			assert(not added["ITEM LEVEL"], "the item level still has its own row")
			assert(tip.stoaGear and tip.stoaGear:GetText():find("GlyphSword", 1, true) and tip.stoaGear:GetText():find("25", 1, true), "no gear mark beside the line")
			assert(not tip.stoaLower, "a rule was drawn with nothing under it")

			-- An enemy player: the other faction and how hard they are join the line.
			faction, attack, level = "Horde", true, 36
			UnitExists = function(u) return u == "mouseovertarget" end
			UnitIsUnit = function(a, b) return a == "mouseovertarget" and b == "player" end
			tip, lines, added = card({ "Vexil", "Level 36 Undead (Player)", "Rogue", "Horde" })
			tooltip:DressUnit(tip)
			id = lines[2]:GetText()
			assert(id:find("Horde", 1, true) and (id:find("Hard", 1, true) or id:find("Even", 1, true) or id:find("Deadly", 1, true)), "an enemy player's line reads " .. id)
			assert(added["TARGET"] == "YOU" and tip.stoaLower, "the target pair or its rule is missing")

			-- A mob: creature type, then the difficulty word.
			player, level = false, 20
			UnitExists = function() return false end
			GetGuildInfo = function() return nil end
			tip, lines = card({ "Defias Thug", "Level 20 Humanoid" })
			tooltip:DressUnit(tip)
			id = lines[2]:GetText()
			assert(id:find("20 Humanoid", 1, true) and not id:find("Level", 1, true), "a mob's line reads " .. id)
			-- A friendly NPC with a title; wording STOA can't read is left alone.
			attack, level = false, 30
			tip, lines = card({ "Innkeeper Farley", "Innkeeper", "Level 30 Humanoid" })
			tooltip:DressUnit(tip)
			assert(lines[2]:GetText() == "<Innkeeper>" and lines[3]:GetText():find("30 Humanoid", 1, true), "an NPC's lines read " .. tostring(lines[2]:GetText()))
			tip, lines = card({ "Etwas", "Stufe 30 Humanoid" })
			tooltip:DressUnit(tip)
			assert(lines[2]:GetText() == "Stufe 30 Humanoid", "an unread level line was changed")
			UnitIsPlayer, UnitLevel, UnitEffectiveLevel, UnitRace, UnitClass, UnitFactionGroup, UnitCreatureType,
				UnitCanAttack, UnitExists, UnitGUID, UnitClassification, GetGuildInfo, UnitIsUnit, UnitIsDeadOrGhost = unpack(real)
			tooltip.ItemLevel = nil
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Tooltip identity: " .. e end
	end
end
-- The spellbook: the book loads later (Blizzard_PlayerSpells); a mock of
-- it gets dressed, an item takes STOA's type and the To train word shows.
do
	local spellbook = Stoa.modules.Spellbook
	if spellbook and spellbook.enabled then
		_G.SpellBookItemMixin = { UpdateVisuals = function() end }
		local frame = CreateFrame("Frame", "PlayerSpellsFrame")
		local book = CreateFrame("Frame", nil, frame)
		frame.SpellBookFrame = book
		book.TopBar = book:CreateTexture()
		book.SearchBox = CreateFrame("EditBox", nil, book)
		-- Talents: three tree headers, a tab, Apply with changes waiting.
		local talents = CreateFrame("Frame", nil, frame)
		frame.TalentsFrame = talents
		talents.Background = talents:CreateTexture()
		talents.BackgroundBorder = talents:CreateTexture()
		talents.ApplyButton = CreateFrame("Button", nil, talents)
		talents.TabSystem = CreateFrame("Frame", nil, talents)
		local tab = CreateFrame("Button", nil, talents.TabSystem)
		tab.Text = tab:CreateFontString()
		tab.isSelected = true
		talents.TabSystem.GetChildren = function() return tab end
		talents.ClassCurrencyDisplay = CreateFrame("Frame", nil, talents)
		talents.treeHeaders = {}
		for i, spent in ipairs({ "5", "0", "19" }) do
			local header = CreateFrame("Frame", nil, talents)
			header.Name, header.Text = header:CreateFontString(), header:CreateFontString()
			header.Name:SetText("Tree " .. i)
			header.Text:SetText(spent)
			header.MainRing = header:CreateTexture()
			header.GetCenter = function() return 140 + (i - 1) * 400, 900 end
			talents.treeHeaders[i] = header
		end
		-- Talent buttons in rows 60 apart under each header.
		talents.GetLeft = function() return 0 end
		talents.GetTop = function() return 1000 end
		talents.GetRight = function() return 1300 end
		talents.GetBottom = function() return 0 end
		local buttons = {}
		for tree = 1, 3 do
			for row = 1, 7 do
				local button = CreateFrame("Button", nil, talents)
				button.GetCenter = function() return 100 + (tree - 1) * 400, 840 - (row - 1) * 60 end
				button.GetHeight = function() return 40 end
				buttons[#buttons + 1] = button
			end
		end
		talents.EnumerateAllTalentButtons = function()
			local i = 0
			return function() i = i + 1; return buttons[i] end
		end
		talents.RefreshTreeHeaders = function() end
		talents.HasAnyConfigChanges = function() return true end
		SIM_FIRE("ADDON_LOADED", "Blizzard_PlayerSpells")
		if not talents.stoaTalents then SIM_ERRORS[#SIM_ERRORS + 1] = "Talents: window not dressed" end
		spellbook.DressTreeHeaders(talents)
		if talents.treeHeaders[1].Name:GetText() ~= "TREE 1" then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Talents: tree headers not dressed"
		end
		local trees = talents.stoaTrees
		if not (trees and trees[3] and #trees[3].rails == 7) then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Talents: no tree cards or rails"
		elseif trees[3].next:GetText() ~= "1 more to open row 5" or trees[2].next:GetText() ~= "5 more to open row 2" then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Talents: next row line wrong: " .. tostring(trees[3].next:GetText())
		end
		if not talents.stoaRow then SIM_ERRORS[#SIM_ERRORS + 1] = "Talents: header row not placed" end
		spellbook.PaintWaiting(talents)
		if not talents.stoaWaiting then SIM_ERRORS[#SIM_ERRORS + 1] = "Talents: no changes waiting line" end
		spellbook.PaintTalentTabs(talents)
		if not tab.stoaUnder then SIM_ERRORS[#SIM_ERRORS + 1] = "Talents: tabs not dressed" end
		if not book.stoaBook then SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook: book not dressed" end
		if not frame.stoaTrainWord then SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook: no To train word" end
		local item = CreateFrame("Frame")
		item.Name, item.SubName, item.RequiredLevel = item:CreateFontString(), item:CreateFontString(), item:CreateFontString()
		item.Backplate = item:CreateTexture()
		spellbook.DressItem(item)
		if not item.stoaDressed then SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook: item not dressed" end
		spellbook:ToggleTraining()
		spellbook:ToggleTraining()
		-- The list view: every spell on one page, a heading and two Smites
		-- folded to the best rank.
		spellbook:ShowView("list")
		local realTypes = rawget(Enum, "SpellBookItemType")
		rawset(Enum, "SpellBookItemType", { Spell = 1, FutureSpell = 2 })
		local rows = spellbook:ListRows("")
		if not (rows[1] and rows[1].heading and rows[2] and rows[2].name == "Smite" and rows[2].rank == "Rank 2" and #rows == 2) then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook list: rows not grouped to the best rank"
		end
		if #spellbook:ListRows("zzz") ~= 0 then SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook list: search didn't narrow" end
		-- All ranks: the best Smite, then Rank 1 under it, quieter.
		spellbook.db.allRanks = true
		local every = spellbook:ListRows("")
		if not (#every == 3 and every[2].rank == "Rank 2" and every[3].rank == "Rank 1" and every[3].older and every[1].count == 1) then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook list: all ranks not listed best first"
		end
		spellbook.db.allRanks = false
		if spellbook.list then
			spellbook.list.IsShown = function() return true end
			spellbook.list.GetHeight = function() return 400 end
		end
		spellbook:FillList()
		if not (spellbook.list and spellbook.list.rows[1].entry and spellbook.list.rows[1].entry.heading and spellbook.list.rows[2].entry) then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook list: rows not filled"
		end
		if spellbook.SchoolLabel("Shadow Magic") ~= "Shadow" or spellbook.SchoolLabel("SHADOW MAGIC") ~= "Shadow" or spellbook.SchoolLabel("Holy") ~= "Holy" then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook: Shadow Magic not shortened"
		end
		if rows[1].count ~= 1 then SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook list: heading has no count" end
		if not (spellbook.tools and spellbook.tools.box and spellbook.tools.words[1] and spellbook.tools.ranks) then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook list: no STOA toolbar"
		else
			spellbook.tools.ranks:GetScript("OnClick")(spellbook.tools.ranks)
			if not (spellbook.db.allRanks and spellbook.tools.ranks.chosen) then SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook list: All ranks word didn't switch" end
			spellbook.tools.ranks:GetScript("OnClick")(spellbook.tools.ranks)
		end
		spellbook.tools.box:SetText("zzz")
		spellbook:FillList()
		if spellbook.list.rows[1]:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Spellbook list: STOA search didn't narrow" end
		spellbook.tools.box:SetText("")
		rawset(Enum, "SpellBookItemType", realTypes)
		spellbook:ShowView("pages")
		spellbook:ShowView("list")
	end
end
-- Bag sections: a mock combined bag with a potion, a sword, grey junk and
-- an empty slot gets four labelled sections, and the bag grows for them.
do
	local bags = Stoa.modules.Bags
	if bags and bags.enabled and bags.LayOutSections then
		local combined = CreateFrame("Frame", "ContainerFrameCombinedBags")
		combined.MoneyFrame = CreateFrame("Frame", nil, combined)
		combined.IsShown = function() return true end
		combined.IsProtected = function() return false end
		combined.GetColumns = function() return 10 end
		combined.EnumerateValidItems = function() return ipairs(combined.Items) end
		local contents = { { itemID = 1, quality = 1 }, { itemID = 2, quality = 3 }, { itemID = 3, quality = 0 }, false }
		local classes = { [1] = 0, [2] = 2, [3] = 15 }
		combined.Items = {}
		for slot = 1, 4 do
			local button = CreateFrame("Button", nil, combined)
			button.GetID = function() return slot end
			button.GetBagID = function() return 0 end
			button.GetWidth = function() return 37 end
			button.IsProtected = function() return false end
			combined.Items[slot] = button
		end
		local realInfo, realQuest, realInstant = C_Container.GetContainerItemInfo, C_Container.GetContainerItemQuestInfo, C_Item.GetItemInfoInstant
		C_Container.GetContainerItemInfo = function(_, slot) return contents[slot] or nil end
		C_Container.GetContainerItemQuestInfo = function() return {} end
		C_Item.GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, classes[id], 0 end
		bags:Dress(combined)
		bags.AddViewWord(combined, combined.stoaBag)
		bags.db.bagView = "sections"
		bags:LayOutSections()
		local shown = 0
		for _, label in ipairs(combined.stoaSectionLabels or {}) do
			if label.name:GetText() then shown = shown + 1 end
		end
		if shown ~= 4 or not combined.stoaSectioned or (combined.stoaSectionExtra or 0) <= 0 then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Bag sections: expected 4 sections and a taller bag, got " .. shown
		end
		if bags.SectionOf(0, 3) ~= "junk" or bags.SectionOf(0, 2) ~= "equipment" or bags.SectionOf(0, 4) ~= "empty" then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Bag sections: items sorted into the wrong sections"
		end
		combined.UpdateItemLayout = function() end
		bags:SetView("grid")
		if combined.stoaSectioned then SIM_ERRORS[#SIM_ERRORS + 1] = "Bag sections: grid view didn't undo the sections" end
		bags:SetView("sections")
		C_Container.GetContainerItemInfo, C_Container.GetContainerItemQuestInfo, C_Item.GetItemInfoInstant = realInfo, realQuest, realInstant
	end
end
-- The session recap: counts quests and deaths, shows the card.
do
	local session = Stoa.modules.Session
	if session and session.enabled then
		session:Start()
		fire("QUEST_TURNED_IN", 1, 100, 0)
		fire("PLAYER_DEAD")
		drain()
		local now = session.db.now
		if not now or now.quests ~= 1 or now.deaths ~= 1 then SIM_ERRORS[#SIM_ERRORS + 1] = "Session: quests or deaths not counted" end
		SlashCmdList.STOA("recap")
		if not (session.card and session.card:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Session: /stoa recap didn't show the card" end
		session.card:Hide()
	end
end
-- Quest timers: STOA's own card shows a timed quest counting down.
do
	local savedTimers, savedTitle = C_QuestLog.GetQuestTimers, C_QuestLog.GetTitleForQuestID
	C_QuestLog.GetQuestTimers = function() return { { questID = 77, questTimer = 132 } } end
	C_QuestLog.GetTitleForQuestID = function() return "Prehistoric Prism" end
	fire("QUEST_LOG_UPDATE")
	drain()
	local card = _G.StoaQuestTimers
	if not (card and card:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Quest timers: the card didn't show" end
	C_QuestLog.GetQuestTimers = function() return {} end
	fire("QUEST_LOG_UPDATE")
	drain()
	if card and card:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Quest timers: the card didn't go" end
	C_QuestLog.GetQuestTimers, C_QuestLog.GetTitleForQuestID = savedTimers, savedTitle
end
-- The dungeon companion: bosses from STOA's list, quests under the
-- dungeon's header, a boss ticked off by its kill's name, wings, the
-- preview command, the card and the slim line.
do
	local companion = Stoa.modules.Companion
	if companion and companion.enabled then
		local saved = { IsInInstance, GetInstanceInfo, C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, C_QuestLog.IsComplete }
		IsInInstance = function() return true, "party" end
		local where = "The Deadmines"
		GetInstanceInfo = function() return where, "party", 1, "Normal", 5, 0, false, 36 end
		local log = { { isHeader = true, title = "Westfall" }, { title = "Elsewhere", questID = 1 }, { isHeader = true, title = "Deadmines" }, { title = "Red Silk Bandanas", questID = 2 }, { title = "Oh Brother...", questID = 3 } }
		C_QuestLog.GetNumQuestLogEntries = function() return #log, 2 end
		C_QuestLog.GetInfo = function(i) return log[i] end
		C_QuestLog.IsComplete = function(id) return id == 3 end
		companion.db.run = nil
		companion.db.view = "card"
		companion:Refresh()
		fire("ENCOUNTER_END", 101, "Rhahk'Zor", 1, 5, 1)
		drain()
		companion:Refresh()
		local data = companion.data
		if not (companion.card and companion.card:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: the card didn't show in a dungeon" end
		if not data or #data.bosses ~= 7 or data.down ~= 1 or not data.nextBoss or data.nextBoss.name ~= "Sneed" then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: bosses wrong (expected 7, 1 down, Sneed next), got " .. (data and (#data.bosses .. " " .. data.down .. " " .. tostring(data.nextBoss and data.nextBoss.name)) or "no data")
		end
		if not data or #data.quests ~= 2 or data.questsDone ~= 1 then SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: expected the 2 Deadmines quests, 1 done" end
		if not (Stoa.modules.Top and Stoa.modules.Top.companionHolds) then SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: the quest list wasn't held for the card" end
		-- Wings: every wing until a kill shows which one you're in.
		where = "Scarlet Monastery"
		companion.db.run = nil
		companion:Refresh()
		local all = companion.data and #companion.data.bosses or 0
		fire("ENCOUNTER_END", 201, "Arcanist Doan", 1, 5, 1)
		drain()
		companion:Refresh()
		data = companion.data
		if all ~= 8 or not data or #data.bosses ~= 2 or data.down ~= 1 then SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: wings wrong (" .. all .. " then " .. (data and #data.bosses or 0) .. ")" end
		-- A Forever dungeon, and a kill the list doesn't name.
		where = "Excavation Site: Wetlands"
		companion.db.run = nil
		companion:Refresh()
		fire("ENCOUNTER_END", 301, "Saltspine", 1, 5, 1)
		fire("ENCOUNTER_END", 302, "Someone Unlisted", 1, 5, 1)
		drain()
		companion:Refresh()
		data = companion.data
		if not (companion.card and companion.card:IsShown()) or not data or #data.bosses ~= 5 or data.down ~= 2 then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: Excavation Site wrong (" .. (data and (#data.bosses .. " bosses, " .. data.down .. " down") or "no data") .. ")"
		end
		-- Highland Horror has no encounter: its corpse targeted ticks it off.
		local savedDead, savedName, savedExists = UnitIsDead, UnitName, UnitExists
		UnitIsDead = function() return true end
		UnitExists = function() return true end
		UnitName = function(unit) if unit == "target" then return "Highland Horror" end return savedName(unit) end
		fire("PLAYER_TARGET_CHANGED")
		drain()
		companion:Refresh()
		UnitIsDead, UnitName, UnitExists = savedDead, savedName, savedExists
		data = companion.data
		if not data or data.down ~= 3 then SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: a targeted boss corpse didn't tick it off (" .. (data and data.down or 0) .. " down)" end
		companion:SetView("line")
		if not (companion.bar and companion.bar:IsShown()) or companion.card:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: the line view didn't replace the card" end
		companion:SetView("card")
		IsInInstance, GetInstanceInfo, C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, C_QuestLog.IsComplete = unpack(saved)
		companion:Refresh()
		if companion.card:IsShown() or (Stoa.modules.Top and Stoa.modules.Top.companionHolds) then SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: still showing outside the dungeon" end
		SlashCmdList.STOA("companion stockade")
		if not (companion.card:IsShown() and companion.data and companion.data.where.name == "The Stockade") then SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: the preview didn't show The Stockade" end
		SlashCmdList.STOA("companion off")
		if companion.card:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Companion: the preview didn't end" end
	end
end
-- The target plaque: a medallion with a level badge, docked while it rests
-- on the full console, and a cast bar that shows for the target's cast.
-- Console dividers: a hairline in each wide gap, none in a narrow one.
do
	local console = Stoa.modules.Grimoire
	if console and console.dividers and console.PlaceDividers and console:Slate() then
		-- Slate: no lines; the zones and each page column are cards.
		local ok, e = xpcall(function()
			console:FitPages()
			console:PlaceDividers(3440, 400, 400)
			assert(not console.dividers[3]:IsShown(), "Slate drew a line between cards")
			local shown = 0
			for _, well in pairs(console.wells or {}) do if well[1]:IsShown() then shown = shown + 1 end end
			assert(shown >= 2, "Slate: only " .. shown .. " console cards")
			if console:HousesChat() then assert(_G.StoaChatTabs, "Slate: no chat pills") end
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Slate console cards: " .. e end
	elseif console and console.dividers and console.PlaceDividers then
		local ok, e = xpcall(function()
			console:PlaceDividers(3440, 400, 400)
			if console.bays then
				-- Classic: bays with piers of wall between, no lines.
				assert(not console.dividers[3]:IsShown(), "Classic drew a line over a pier")
				local shown = 0
				for _, bay in ipairs(console.bays) do if bay:IsShown() then shown = shown + 1 end end
				assert(shown >= 2, "Classic: only " .. shown .. " console bays")
				return
			end
			assert(console.dividers[3]:IsShown(), "no line between the bars and the pages")
			assert(console.dividers[2]:IsShown(), "no line before the bars")
			console:PlaceDividers(3440, 1700, 1700)
			assert(not console.dividers[3]:IsShown(), "a line in a gap too narrow for it")
			console:PaintDividers()
			console.db.dividers = false
			console:PlaceDividers(3440, 400, 400)
			assert(not console.dividers[3]:IsShown(), "a line shows with the setting off")
			console.db.dividers = true
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Console dividers: " .. e end
	end
end
-- Small jobs: a missing buff, talent points, a new spell, restock short and
-- an emptied slot make one line; a spell put on a bar drops off.
do
	local console = Stoa.modules.Grimoire
	if console and console.roleNote and console.UpdateJobs then
		local ok, e = xpcall(function()
			local real = { C_ClassTalents, C_Item.GetItemCount, GetInventoryItemID, GetActionInfo, Stoa.missingBuffs, Stoa.Spells.each, Stoa.Spells.name }
			Stoa.char.knownSpells, Stoa.char.newSpells, Stoa.char.wornSlots = nil, nil, nil
			local names = { "Smite" }
			Stoa.Spells.each = function() local t = {} for _, n in ipairs(names) do t[n] = { id = 1 } end return pairs(t) end
			console:NoteSpells()
			assert(not Stoa.char.newSpells, "the first look listed old spells")
			names[2] = "Holy Fire"
			console:NoteSpells()
			assert(Stoa.char.newSpells and Stoa.char.newSpells["Holy Fire"], "a new spell wasn't noted")
			Stoa.missingBuffs = { "INNER FIRE" }
			C_ClassTalents = { HasUnspentTalentPoints = function() return true end }
			C_Item.GetItemCount = function() return 4 end
			Stoa.char.restock = { [17029] = 10 }
			Stoa.char.wornSlots = { [11] = true }
			local list = console:Jobs()
			assert(#list == 5, "jobs: " .. #list)
			console:UpdateJobs()
			if console.slateJobs then
				-- Slate lists them as rows with a count chip instead.
				local jobs = console.slateJobs
				assert(not console.roleNote:IsShown(), "Slate showed the one-line note over its rows")
				assert(jobs.rows[1]:IsShown() and jobs.rows[2]:IsShown(), "Slate's job rows are hidden")
				assert(jobs.count:IsShown() and jobs.count.word == "5", "Slate's count chip reads " .. tostring(jobs.count.word))
				assert(not console.gear:IsShown(), "Slate's gear row stayed under the jobs")
			else
				assert(console.roleNote:IsShown(), "the jobs line is hidden")
				assert(console.roleNote.words:GetText() == "5 small jobs", "line reads " .. tostring(console.roleNote.words:GetText()))
			end
			console:ShowJobs(console.roleNote)
			GetActionInfo = function(slot) if slot == 7 then return "spell", 42 end end
			Stoa.Spells.name = function(id) return id == 42 and "Holy Fire" or nil end
			console:ClearPlaced()
			assert(not Stoa.char.newSpells, "a spell on a bar stayed listed")
			Stoa.missingBuffs, C_ClassTalents, Stoa.char.restock, Stoa.char.wornSlots = nil, nil, {}, nil
			C_ClassTalents = real[1]
			local tips = Stoa.modules.Tips
			if tips then tips.db.enabled = false end
			console:UpdateJobs()
			assert(not console.roleNote:IsShown(), "the line shows with nothing to do")
			if console.slateJobs then
				assert(not console.slateJobs.rows[1]:IsShown() and not console.slateJobs.count:IsShown(), "Slate's job rows stayed with nothing to do")
				assert(console.gear:IsShown(), "Slate's gear row didn't come back")
			end
			if tips then tips.db.enabled = true end
			C_ClassTalents, C_Item.GetItemCount, GetInventoryItemID, GetActionInfo, Stoa.missingBuffs, Stoa.Spells.each, Stoa.Spells.name = unpack(real, 1, 7)
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Small jobs: " .. e end
	end
end
-- Riding: mounting folds the full console to the travel line with chat
-- lifted and the bars faded; a fight brings it all back.
do
	local console = Stoa.modules.Grimoire
	if console and console.frame and console.CheckRiding and not console.db.slim then
		local ok, e = xpcall(function()
			local real = { IsMounted, C_SuperTrack, C_QuestLog.GetDistanceSqToQuest, C_QuestLog.GetTitleForQuestID, GetUnitSpeed }
			local realBar = MultiBarBottomLeft
			local bar = CreateFrame("Frame")
			MultiBarBottomLeft = bar
			local alpha = 0.8
			bar.SetAlpha = function(_, a) alpha = a end
			bar.GetAlpha = function() return alpha end
			IsMounted = function() return true end
			GetUnitSpeed = function() return 14 end
			C_SuperTrack = { GetSuperTrackedQuestID = function() return 99 end }
			C_QuestLog.GetDistanceSqToQuest = function() return 400 * 400 end
			C_QuestLog.GetTitleForQuestID = function() return "Wanted: Hogger" end
			fire("PLAYER_MOUNT_DISPLAY_CHANGED")
			assert(console.riding, "mounting didn't start riding")
			assert(console.ride and console.ride:IsShown(), "the travel line is hidden")
			assert(console.ride.speed:GetText() == "200", "speed reads " .. tostring(console.ride.speed:GetText()))
			local far = tostring(console.ride.far:GetText())
			assert(far:find("^400 yd") and far:find("0:29", 1, true), "distance reads " .. far)
			assert(bar:GetAlpha() == 0, "the bars stayed up")
			local halo = Stoa.modules.Halo
			if halo and halo.target and not IsInGroup() then
				assert(not halo.target.plaque.docked, "the target stayed docked on the folded console")
			end
			local setHeight, height = console.frame.SetHeight, nil
			console.frame.SetHeight = function(f, h) height = h return setHeight(f, h) end
			console:SetOpen(true, true)
			console.frame.SetHeight = setHeight
			assert(height == console.RIDE_HEIGHT, "riding height " .. tostring(height))
			local lockdown = InCombatLockdown
			InCombatLockdown = function() return true end
			console:CheckRiding()
			InCombatLockdown = lockdown
			assert(not console.riding, "a fight left the travel line up")
			assert(math.abs(bar:GetAlpha() - 0.8) < 0.01, "the bars came back at " .. bar:GetAlpha())
			IsMounted, C_SuperTrack, C_QuestLog.GetDistanceSqToQuest, C_QuestLog.GetTitleForQuestID, GetUnitSpeed = unpack(real, 1, 5)
			MultiBarBottomLeft = realBar
			fire("PLAYER_MOUNT_DISPLAY_CHANGED")
			assert(not console.riding, "getting off left the travel line up")
			console:SetOpen(true, true)
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Riding: " .. e end
	end
end
-- The rider: the mount key's pick (favourites, swimmers, never twice
-- running, Shift's everyday mount), getting off, the wheel's choice by
-- cursor angle, the summoning sweep, and saving for riding.
do
	local rider = Stoa.Rider
	if rider and rider.enabled then
		local ok, e = xpcall(function()
			local real = { C_MountJournal, IsMounted, IsSwimming, IsFlyableArea, GetCursorPosition, GetMoney, UnitLevel, IsPlayerSpell, C_SkillInfo }
			local summoned, dismissed
			local mounts = {
				[1] = { "Brown Horse", 101, 1, false, true, 0, true, false, nil, false, true, 1, kind = 230 },
				[2] = { "Pinto", 102, 2, false, true, 0, true, false, nil, false, true, 2, kind = 230 },
				[3] = { "Riding Turtle", 103, 3, false, true, 0, true, false, nil, false, true, 3, kind = 231 },
				[4] = { "Black Stallion", 104, 4, false, true, 0, false, false, nil, false, true, 4, kind = 230 },
				[5] = { "Not Owned", 105, 5, false, false, 0, false, false, nil, false, false, 5, kind = 230 },
			}
			C_MountJournal = {
				GetMountIDs = function() return { 1, 2, 3, 4, 5 } end,
				GetMountInfoByID = function(id) return unpack(mounts[id], 1, 12) end,
				GetMountInfoExtraByID = function(id) return 0, "", "", false, mounts[id].kind end,
				GetMountFromSpell = function(spell) return spell - 100 end,
				SummonByID = function(id) summoned = id end,
				Dismiss = function() dismissed = true end,
			}
			IsMounted = function() return false end
			IsSwimming = function() return false end
			IsFlyableArea = function() return false end
			local list = rider:Mounts()
			assert(#list == 3, "favourites: expected 3, got " .. #list)
			for _ = 1, 20 do
				local m = rider:Pick(false)
				assert(m and (m.id == 1 or m.id == 2), "on land picked " .. tostring(m and m.name))
				assert(m.id ~= rider.last, "picked the same mount twice running")
				rider.last = m.id
			end
			IsSwimming = function() return true end
			assert(rider:Pick(false).id == 3, "in water didn't pick the turtle")
			IsSwimming = function() return false end
			rider.db.everyday = 4
			assert(rider:Pick(true).id == 4, "Shift didn't pick the everyday mount")
			rider:Tap(false)
			assert(summoned == 1 or summoned == 2, "a tap summoned " .. tostring(summoned))
			IsMounted = function() return true end
			rider:Key(true)
			assert(dismissed, "the key didn't get you off")
			IsMounted = function() return false end
			-- The wheel: everyday first at the top, then by name, clockwise.
			GetCursorPosition = function() return 500, 400 end
			rider:OpenWheel()
			local wheel = rider.wheel
			assert(wheel and wheel:IsShown() and wheel.count == 4, "the wheel didn't open with 4 slots")
			assert(wheel.slots[1].mount.id == 4, "the everyday mount isn't first")
			wheel.GetCenter = function() return 500, 400 end
			wheel.GetEffectiveScale = function() return 1 end
			assert(rider:WheelChoice() == "random", "the middle isn't random")
			GetCursorPosition = function() return 500, 480 end
			assert(rider:WheelChoice() == wheel.slots[1], "straight up isn't the first slot")
			GetCursorPosition = function() return 500, 900 end
			assert(rider:WheelChoice() == nil, "far off the ring didn't cancel")
			GetCursorPosition = function() return 500, 480 end
			rider:TrackWheel()
			assert(wheel.hub.name:GetText() == "Black Stallion", "the hub reads " .. tostring(wheel.hub.name:GetText()))
			summoned = nil
			rider:ReleaseWheel()
			assert(not wheel:IsShown() and summoned == 4, "letting go summoned " .. tostring(summoned))
			rider.db.everyday = nil
			-- Saving for riding.
			IsPlayerSpell = function() return false end
			C_SkillInfo = nil
			UnitLevel = function() return 36 end
			GetMoney = function() return 61 * 10000 end
			local step, have, cost = rider:Goal()
			assert(step and step.short == "Apprentice" and have == 610000 and cost == 1000000, "saving goal wrong")
			assert(not rider:Job(), "a job before level 40")
			UnitLevel = function() return 40 end
			GetMoney = function() return 120 * 10000 end
			assert(rider:Job() == "Apprentice Riding can be trained", "no training job: " .. tostring(rider:Job()))
			IsPlayerSpell = function(id) return id == 33388 end
			UnitLevel = function() return 45 end
			assert(not rider:Goal(), "a goal between Apprentice and level 50")
			UnitLevel = function() return 52 end
			assert(rider:Goal().short == "Journeyman", "no Journeyman goal at 52")
			-- The summoning sweep.
			local console = Stoa.modules.Grimoire
			if console and console.StartSweep and console.ringTicks then
				local realCast = UnitCastingInfo
				UnitCastingInfo = function() local t = GetTime() * 1000 return "Brown Horse", "", 1, t - 750, t + 750 end
				console:StartSweep("Brown Horse")
				assert(console.sweeping, "the sweep didn't start")
				console.sweeper:GetScript("OnUpdate")()
				console:EndSweep(true)
				assert(not console.sweeping and console.sweeper:GetScript("OnUpdate") == nil, "the sweep didn't end")
				UnitCastingInfo = realCast
			end
			C_MountJournal, IsMounted, IsSwimming, IsFlyableArea, GetCursorPosition, GetMoney, UnitLevel, IsPlayerSpell, C_SkillInfo = unpack(real, 1, 9)
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Rider: " .. e end
	end
end
-- Player notes: writing one from the card, reading it back by name and by
-- unit, the People list and its filters, the whisper line, the join line.
do
	local notes = Stoa.Notes
	if notes and Stoa:IsModuleEnabled("Notes") then
		local ok, e = xpcall(function()
			local real = { UnitIsPlayer, UnitFullName, UnitExists, IsInGroup, Stoa.GroupUnits, Stoa.Print }
			StoaDB.people = nil
			local key, short = notes:Key("Brakka-Stonespine")
			assert(key == "Brakka-Stonespine" and short == "Brakka", "key reads " .. tostring(key))
			local home = notes:Key("Olwenn")
			assert(home and home:find("^Olwenn%-"), "a home name got no realm: " .. tostring(home))
			notes:Open(key, short, { class = "WARRIOR", className = "Warrior", level = 34 })
			local card = notes.card
			assert(card:IsShown() and card.kind == "note", "the card didn't open on a plain note")
			assert(not card.remove:IsShown(), "a new note offers Remove")
			notes:PickKind("bad")
			card.box:SetText("  Rolled need on the caster staff  ")
			notes:Save()
			assert(not card:IsShown(), "saving left the card up")
			local entry = notes:Get(key)
			assert(entry and entry.kind == "bad" and entry.text == "Rolled need on the caster staff" and entry.class == "WARRIOR", "the note wasn't kept as written")
			assert(notes:Icon("bad", 10):find("GlyphDiamondOpen", 1, true), "the bad mark isn't the hollow diamond")
			-- An empty plain note puts the note away; an empty Good stays.
			notes:Set(home, "Olwenn", "good", "")
			assert(notes:Get(home) and notes:Get(home).text == nil, "a wordless Good wasn't kept")
			notes:Open(home, "Olwenn")
			assert(card.remove:IsShown(), "an old note has no Remove")
			notes:PickKind("note")
			notes:Save()
			assert(not notes:Get(home), "an empty plain note stayed")
			notes:Set(home, "Olwenn", "good", "Great healer")
			notes:Get(key).when = time() - 86400 * 12
			-- By unit.
			UnitExists = function(u) return u == "party1" or u == "player" or real[3](u) end
			UnitIsPlayer = function(u) return u == "party1" or u == "player" end
			UnitFullName = function(u) if u == "party1" then return "Brakka", "Stonespine" end return "Taer", nil end
			assert(notes:UnitKey("party1") == key, "the unit's key reads " .. tostring(notes:UnitKey("party1")))
			assert(notes:WhisperLine("Brakka-Stonespine"):find("Rolled need", 1, true), "the whisper line is missing")
			assert(notes:WhisperLine("Nobody") == nil, "a stranger got a whisper line")
			-- The chat mark: on a noted player's line only, and not when off.
			local _, marked, who = notes.ChatFilter(nil, "CHAT_MSG_SAY", "anyone for Deadmines?", "Brakka-Stonespine", "x")
			assert(marked and marked:find("GlyphDiamondOpen", 1, true) and marked:find("anyone for Deadmines?", 1, true) and who == "Brakka-Stonespine", "a noted player's chat line got no mark")
			assert(select("#", notes.ChatFilter(nil, "CHAT_MSG_SAY", "hello", "Nobody")) == 1, "a stranger's chat line was changed")
			notes.db.chatMark = false
			assert(select("#", notes.ChatFilter(nil, "CHAT_MSG_SAY", "hello", "Brakka-Stonespine")) == 1, "the chat mark showed while switched off")
			notes.db.chatMark = true
			-- The join line: once per group, none for the quiet first look.
			local said = {}
			Stoa.Print = function(_, text) said[#said + 1] = text end
			IsInGroup = function() return true end
			Stoa.GroupUnits = function() return { "player", "party1" } end
			notes:CheckGroup()
			notes:CheckGroup()
			assert(#said == 1 and said[1]:find("Brakka: Rolled need", 1, true), "the join line was said " .. #said .. " times")
			IsInGroup = function() return false end
			notes:CheckGroup()
			IsInGroup = function() return true end
			notes:CheckGroup(true)
			assert(#said == 1, "the quiet look spoke")
			-- The People tab.
			Stoa.Alts:OpenPeople()
			local pane = notes.pane
			assert(pane and pane:IsVisible(), "the People tab didn't open")
			assert(notes.shown == 2, "the list shows " .. tostring(notes.shown))
			assert(pane.rows[1].key == home, "the newest note isn't first")
			notes.filter = "bad"
			notes:FillPane()
			assert(notes.shown == 1 and pane.rows[1].key == key, "the Bad filter shows " .. tostring(notes.shown))
			notes.filter, notes.query = "all", "healer"
			notes:FillPane()
			assert(notes.shown == 1 and pane.rows[1].key == home, "the search shows " .. tostring(notes.shown))
			notes.query = nil
			notes:Remove(key)
			assert(notes.shown == 1, "removing didn't redraw the list")
			Stoa.Alts.page:Hide()
			StoaDB.people = nil
			UnitIsPlayer, UnitFullName, UnitExists, IsInGroup, Stoa.GroupUnits, Stoa.Print = unpack(real)
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Notes: " .. e end
	end
end
-- The talent planner: marks over the trees, the row rule, the order, sharing.
do
	local planner = Stoa.modules.Planner
	if planner and planner.enabled then
		local frame = CreateFrame("Frame", "PlayerSpellsFrame")
		local talents = CreateFrame("Frame", nil, frame)
		frame.TalentsFrame = talents
		local header = CreateFrame("Frame")
		header.GetCenter = function() return 100, 600 end
		talents.treeHeaders = { header }
		-- Two talents in row 1 (2 ranks each), one in row 2.
		local spots = { [11] = { 80, 500 }, [12] = { 120, 500 }, [21] = { 100, 450 } }
		local buttons = {}
		for nodeID, at in pairs(spots) do
			local button = CreateFrame("Button", nil, talents)
			button.GetNodeID = function() return nodeID end
			button.GetCenter = function() return at[1], at[2] end
			buttons[#buttons + 1] = button
		end
		talents.EnumerateAllTalentButtons = function() local i = 0 return function() i = i + 1 return buttons[i] end end
		talents.GetConfigID = function() return 7 end
		local savedTraits = C_Traits
		C_Traits = {
			GetNodeInfo = function(_, nodeID) return { ID = nodeID, maxRanks = nodeID == 21 and 1 or 5, ranksPurchased = 0, entryIDs = { nodeID * 10 } } end,
			GetEntryInfo = function(_, entryID) return { definitionID = entryID } end,
			GetDefinitionInfo = function(def) return { spellID = def } end,
		}
		StoaDB.talentPlans = nil
		planner.db.active = nil
		planner.level = nil
		talents:Show()
		frame:Show()
		planner:Refresh()
		planner:SetPlanning(true)
		local markFor = {}
		for _, mark in pairs(planner.marks or {}) do markFor[mark.nodeID] = mark end
		if not (markFor[11] and markFor[21]) then SIM_ERRORS[#SIM_ERRORS + 1] = "Planner: no marks over the talents" end
		if markFor[21] then
			planner:ClickMark(markFor[21], "LeftButton")
			if #planner:Active().order ~= 0 then SIM_ERRORS[#SIM_ERRORS + 1] = "Planner: a second-row talent was planned with no points in the tree" end
		end
		for _ = 1, 5 do planner:ClickMark(markFor[11], "LeftButton") end
		planner:ClickMark(markFor[11], "LeftButton")
		if #planner:Active().order ~= 5 then SIM_ERRORS[#SIM_ERRORS + 1] = "Planner: a full talent took another point" end
		planner:ClickMark(markFor[21], "LeftButton")
		if #planner:Active().order ~= 6 then SIM_ERRORS[#SIM_ERRORS + 1] = "Planner: the second row didn't open after five points" end
		planner:ClickMark(markFor[11], "RightButton")
		if #planner:Active().order ~= 5 then SIM_ERRORS[#SIM_ERRORS + 1] = "Planner: right-click didn't take a point off" end
		local index = planner:Next(talents, planner:Active())
		if index ~= 1 then SIM_ERRORS[#SIM_ERRORS + 1] = "Planner: the next point isn't the first pick" end
		if not (planner.panel and planner.panel:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Planner: the panel didn't show beside the talents" end
		planner:SetPlanning(false)
		talents:Hide()
		frame:Hide()
		C_Traits = savedTraits
		StoaDB.talentPlans = nil
		_G.PlayerSpellsFrame = nil
	end
end

-- The Characters window: rows, the search across characters, the side panel.
do
	local alts = Stoa.Alts
	if alts and StoaDB then
		StoaDB.alts = StoaDB.alts or {}
		StoaDB.alts["Valen - Test"] = { name = "Valen", realm = "Test", class = "PALADIN", level = 42, money = 381200, seen = time() - 7200,
			bags = { [14047] = 12 }, bank = { [14047] = 40, [2589] = 3 }, gear = { [1] = "|cff1eff00|Hitem:10:0|h[Helm]|h|r" }, raceID = 1, sex = 2, ilvl = 36 }
		local saved = C_Item.GetItemNameByID
		C_Item.GetItemNameByID = function(id) return ({ [14047] = "Runecloth", [2589] = "Linen Cloth" })[id] end
		if not alts.page then alts:Build() end
		alts.page:Show()
		if not (alts.page and alts.page:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Characters: the window didn't open" end
		local shown = 0
		for _, row in ipairs(alts.rows or {}) do if row:IsShown() then shown = shown + 1 end end
		if shown < 1 then SIM_ERRORS[#SIM_ERRORS + 1] = "Characters: no rows" end
		alts:ShowTab("search")
		alts.box:SetText("rune")
		alts:Search()
		local hit = alts.found and alts.found[1]
		if not (hit and hit.total == 52 and #(alts.found) == 1) then SIM_ERRORS[#SIM_ERRORS + 1] = "Characters: search didn't find 52 runecloth" end
		-- The bag search's line: other characters holding a match.
		local bags = Stoa.modules.Bags
		if bags and bags.ShowElsewhere then
			local bag = CreateFrame("Frame", "SimBag", UIParent)
			bag:Show()
			_G.BagItemSearchBox = CreateFrame("EditBox", "SimBagSearch", bag)
			BagItemSearchBox.anchorBag = bag
			BagItemSearchBox:SetText("rune")
			bags:ShowElsewhere()
			if not (bags.elsewhere and bags.elsewhere:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Bags: the other-characters line didn't show" end
			bags.elsewhere:Click()
			if not (alts.box:GetText() == "rune" and alts.tab == "search") then SIM_ERRORS[#SIM_ERRORS + 1] = "Bags: the line didn't open Characters searched" end
			BagItemSearchBox:SetText("")
			bags:ShowElsewhere()
			if bags.elsewhere:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Bags: the line stayed after clearing" end
			_G.BagItemSearchBox = nil
		end
		alts:ShowTab("list")
		alts:Pick(StoaDB.alts["Valen - Test"])
		if not (alts.side and alts.side:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Characters: the side panel didn't open" end
		alts:Pick(nil)
		alts.page:Hide()
		C_Item.GetItemNameByID = saved
		StoaDB.alts["Valen - Test"] = nil
	end
end

do
	local character = Stoa.modules.Character
	if character and character.enabled and character.LayOut and CharacterFrame then
		CharacterFrame.activeSubframe = "PaperDollFrame"
		-- The stats column's icon tabs, which become words in the footer.
		for i = 1, 3 do
			local tab = CreateFrame("CheckButton", "PaperDollSidebarTab" .. i)
			tab.Click = function() character.clicked = i end
		end
		_G.PaperDollSidebarTabs = CreateFrame("Frame")
		character:LayOut()
		local roleOrder = character.roleOrder
		local moved = roleOrder({ { isHeader = true, name = "A" }, { name = "a1" }, { isHeader = true, name = "B" }, { name = "b1" }, { name = "b2" } }, "B")
		if not (moved and moved[1].name == "B" and moved[3].name == "b2" and moved[4].name == "A" and #moved == 5) then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Character stats: role block not moved to the top"
		end
		if roleOrder({ { isHeader = true, name = "B" } }, "B") then SIM_ERRORS[#SIM_ERRORS + 1] = "Character stats: reordered a list already in order" end
		character:PaintSidebarWords()
		local head = _G.CharacterHeadSlot
		if not head then SIM_ERRORS[#SIM_ERRORS + 1] = "Character layout: no head slot to check" end
		if head and not head.stoaSide then SIM_ERRORS[#SIM_ERRORS + 1] = "Character layout: no words beside the head slot" end
		character:UpdateFooter()
		-- Opened mid-fight: the window's size is put back (it isn't protected).
		do
			local lockdown, setSize, h = InCombatLockdown, CharacterFrame.SetSize, nil
			InCombatLockdown = function() return true end
			CharacterFrame.SetSize = function(f, w, hh) h = hh return setSize(f, w, hh) end
			character:LayOut()
			InCombatLockdown, CharacterFrame.SetSize = lockdown, setSize
			if h ~= 560 then SIM_ERRORS[#SIM_ERRORS + 1] = "Character layout: size not kept in combat (" .. tostring(h) .. ")" end
			character.layOutAfterCombat = nil
		end
		-- A detail pane on another page starts under the header, not in it.
		local page = rawget(_G, "ReputationFrame") or CreateFrame("Frame")
		_G.ReputationFrame = page
		local pane = CreateFrame("Frame")
		local right = CharacterFrame.RightPaneHost
		pane.GetNumPoints = function() return 2 end
		pane.GetPoint = function(_, i)
			if i == 1 then return "TOPLEFT", right, "TOPLEFT", 16, -14 end
			return "BOTTOMRIGHT", right, "BOTTOMRIGHT", -12, 14
		end
		local realChildren = page.GetChildren
		page.GetChildren = function() return pane end
		CharacterFrame.activeSubframe = "ReputationFrame"
		local sheetShown = PaperDollFrame and PaperDollFrame.IsShown
		if PaperDollFrame then PaperDollFrame.IsShown = function() return false end end
		character:LayOut()
		if PaperDollFrame then PaperDollFrame.IsShown = sheetShown end
		page.GetChildren = realChildren
		if right and CharacterFrame.stoaHeader and not pane.stoaSeated then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Character layout: detail pane left inside the header"
		end
	end
end
do
	local halo = Stoa.modules.Halo
	local target = halo and halo.enabled and halo.target
	if target then
		local plaque = target.plaque
		if not (plaque.medallion and plaque.SetLevel) then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: no medallion" end
		plaque:SetLevel("15")
		if not plaque.badge:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: level badge hidden" end
		if (halo.targetResting and halo.targetDocks and true or false) ~= (plaque.docked and true or false) then
			SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: docked doesn't follow resting"
		end
		-- The plaque docks on the leather console only.
		if not plaque.bare and halo.targetDocks then
			plaque:SetDocked(true, 302)
			if not (plaque.dock and plaque.dock.join:IsShown()) then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: join missing when docked" end
			halo:LayoutTarget(302)
			if not target.laidDocked then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: not laid out docked" end
			if plaque.coin:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: portrait shows when docked" end
			plaque:SetShadow(true)
			-- Matte ends are straight and cast no shadow.
			if not Stoa.UI.matte() and not plaque.shadow:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: no shadow behind the sweep" end
			if target.tot then
				halo:PlaceTargetOfTarget(302)
				if target.tot.fill and target.tot.fill:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Target of target: panel shows when docked" end
				if not target.tot.slab then SIM_ERRORS[#SIM_ERRORS + 1] = "Target of target: no slab when docked" end
				halo:PlaceTargetOfTarget(nil)
			end
			plaque:SetDocked(false)
			halo:LayoutTarget(nil)
			if plaque.dock and plaque.dock.join:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: join stays undocked" end
			if target.laidDocked then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: still laid out docked" end
			-- The Matte slab has no portrait; the leather plaque keeps its own.
			if not plaque.plain and not plaque.coin:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: portrait missing undocked" end
			if plaque.plain and plaque.coin:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: portrait shows on the slab" end
			if plaque.shadow and plaque.shadow:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Target plaque: shadow stays undocked" end
			halo:PlaceTarget()
		end
		local realCasting, realExists = UnitCastingInfo, UnitExists
		UnitExists = function(unit) return unit == "target" or realExists(unit) end
		UnitCastingInfo = function(unit)
			if unit == "target" then return "Fireball", "Fireball", nil, GetTime() * 1000, GetTime() * 1000 + 2500, false, 1, false end
		end
		halo:UpdateTargetCast()
		if not target.castBar:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Target cast: no bar for a cast" end
		UnitCastingInfo = function() return nil end
		halo:UpdateTargetCast()
		if target.castBar:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Target cast: bar stays after the cast" end
		UnitCastingInfo, UnitExists = realCasting, realExists
	end
end
-- Your own buffs: a priest without Inner Fire gets a button for it, and
-- none once it's on with time to spare.
do
	local buffs = Stoa.modules.SelfBuffs
	local _, classFile = UnitClass("player")
	if buffs and buffs.enabled and classFile == "PRIEST" then
		local realBest, realAura = Stoa.Spells.best, C_UnitAuras.GetAuraDataBySpellName
		Stoa.Spells.best = function(name) if name == "Spell588" then return 588, 1 end return realBest(name) end
		buffs:Build()
		buffs:Update()
		local first = buffs.buttons[1]
		if not (first and first:IsShown() and first.spell == "Spell588") then SIM_ERRORS[#SIM_ERRORS + 1] = "Own buffs: Inner Fire missing but no button" end
		C_UnitAuras.GetAuraDataBySpellName = function(_, name)
			if name == "Spell588" then return { name = "Spell588", duration = 600, expirationTime = GetTime() + 500 } end
		end
		buffs:Update()
		if first and first:IsShown() then SIM_ERRORS[#SIM_ERRORS + 1] = "Own buffs: button stays with Inner Fire on" end
		C_UnitAuras.GetAuraDataBySpellName = function(_, name)
			if name == "Spell588" then return { name = "Spell588", duration = 600, expirationTime = GetTime() + 40 } end
		end
		buffs:Update()
		if not (first and first:IsShown() and first.left:GetText() == "40s") then SIM_ERRORS[#SIM_ERRORS + 1] = "Own buffs: no time left shown for an ending buff (" .. tostring(first and first.left:GetText()) .. ")" end
		Stoa.Spells.best, C_UnitAuras.GetAuraDataBySpellName = realBest, realAura
		buffs:Update()
	end
end
-- Hovering the medallion's shield and mark.
do
	local console = Stoa.modules.Grimoire
	for _, key in ipairs({ "sealShield", "sealMark" }) do
		local gauge = console and console[key]
		if gauge then
			local enter, leave = gauge:GetScript("OnEnter"), gauge:GetScript("OnLeave")
			if not enter then SIM_ERRORS[#SIM_ERRORS + 1] = "Crest " .. key .. ": no tooltip" end
			local ok, e = pcall(function() enter(gauge) leave(gauge) end)
			if not ok then SIM_ERRORS[#SIM_ERRORS + 1] = "Crest " .. key .. ": " .. tostring(e) end
		end
	end
end
UnitGetTotalAbsorbs = function() return 0 end
fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
drain()
-- And again in combat, with secret values.
SIM_ENTER_COMBAT()
fire("PLAYER_REGEN_DISABLED")
drain()
UnitGetTotalAbsorbs = function() return SECRET end
fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
drain()
-- A whisper brings up the card.
do
	fire("CHAT_MSG_WHISPER", "hi there", "Friend-Realm", "", "", "", "", 0, 0, "", 0, 1, "Player-1-0001")
	drain()
	local card = _G.StoaWhisperCard
	if not (card and card:IsShown()) then error("whisper card: a whisper didn't show it") end
	fire("CHAT_MSG_WHISPER", "me too", "Other-Realm", "", "", "", "", 0, 0, "", 0, 2, "Player-1-0002")
	drain()
	if not tostring(card.who:GetText() or ""):find("Multiple people") then error("whisper card: two people didn't say so") end
end
-- A fresh shield in a fight is measured again as the gauge's top.
do
	local halo = Stoa.modules.Halo
	local shield = halo and halo.shield
	if shield then
		local asked = false
		local remeasure = shield.Remeasure
		shield.Remeasure = function(self, unit) asked = true return remeasure(self, unit) end
		local spellName = C_Spell.GetSpellName
		C_Spell.GetSpellName = function(id) if id == 17 then return "Power Word: Shield" end return spellName(id) end
		fire("UNIT_AURA", "player", SECRET)
		fire("UNIT_AURA", "player", { addedAuras = SECRET })
		drain()
		fire("UNIT_AURA", "player", { addedAuras = { { spellId = 17 } } })
		SIM_ADVANCE(0.5)
		drain()
		asked = false
		fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-2", 17)
		SIM_ADVANCE(0.5)
		drain()
		shield.Remeasure = remeasure
		C_Spell.GetSpellName = spellName
		if not asked then error("shield gauge: a fresh Power Word: Shield in a fight wasn't measured again") end
	end
end
for _, e in ipairs({ "UNIT_HEALTH", "UNIT_POWER_UPDATE", "UNIT_AURA", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_START" }) do
	fire(e, "player", "Cast-1", 589)
	fire(e, "target", "Cast-1", 589)
	drain()
end
for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN", "PLAYER_SWING" }) do
	fire(e)
	drain()
end
SIM_ADVANCE(1)
updates()
""")

# Places where the game's own frames return something the mock can't guess
# (the damage meter's entries hand back font strings from GetName/GetValue).
KNOWN = ["Modules/Skins/Meters.lua:41"]
errs = [errors[i] for i in range(1, len(errors) + 1)]
errs = [e for e in errs if not any(k in e for k in KNOWN)]

# A call that reached a name the client does not have shows up as Lua's
# "attempt to call/index ... (a nil value)" at the line that made it.
invented = {}
GLOBAL_USE = re.compile(r"(\S+?\.lua:\d+): attempt to (?:call|index) global '([A-Z]\w*)'")
FIELD_CALL = re.compile(r"(\S+?\.lua:\d+): attempt to call field '(\w+)'")
rest = []
for e in errs:
    head = e.split("\n")[0]
    m = GLOBAL_USE.search(head)
    if m and not G.SIM_ALLOWED(m.group(2)):
        invented.setdefault(m.group(2), set()).add(m.group(1))
        continue
    m = FIELD_CALL.search(head)
    if m:
        full = G.SIM_FIELD_MISSES[m.group(1) + ":" + m.group(2)]
        if full:
            invented.setdefault(full, set()).add(m.group(1))
            continue
    rest.append(e)
errs = rest
seen = set()
print(f"Class {CLASS}: {len(files)} files, {len(errs)} errors")
print("Commands run:", G.SIM_RAN)
for e in errs:
    head = e.split("\n")[0]
    if head in seen:
        continue
    seen.add(head)
    print("ERROR", "\n      ".join(e.split("\n")[:6]))
unknown = G.SIM_UNKNOWN
names = sorted(k for k in unknown.keys())
try:
    print("UNKNOWN GLOBALS:", " ".join(names))
    methods = G.SIM_UNKNOWN_METHODS
    print("UNKNOWN METHODS (not in the widget list; informational):", " ".join(sorted(k for k in methods.keys())))
    absent = set(k for k in G.SIM_ABSENT.keys()) | set(v for v in G.SIM_FIELD_MISSES.values())
    print("ABSENT (read but not in api.txt; Stoa guarded them or never called them; informational):", " ".join(sorted(absent - set(invented))))
    for name in sorted(invented):
        print("INVENTED", name, " ".join(sorted(invented[name])))
    print("INVENTED:", len(invented))
except BrokenPipeError:
    pass

# Every texture and font Stoa asked for from its own folder must exist.
import glob
paths = G.SIM_PATHS
missing = []
for path in list(paths.keys()):
    norm = path.replace("\\", "/")
    if "/AddOns/Stoa/" not in norm:
        continue
    rel = norm.split("/AddOns/Stoa/", 1)[1]
    base = os.path.join(ROOT, rel)
    if not (os.path.exists(base) or glob.glob(base + ".*")):
        missing.append(rel)
print("Own files used:", sum(1 for p in paths.keys() if "AddOns" in p.replace("\\", "/")), "missing:", " ".join(sorted(missing)) or "none")

# Forever's client has per-addon object caps (LimitedLuaResources in Logs/General.log;
# off on build 70634, but the numbers are there). Everything the sim made, every
# preview and /stoa command included, so a high-water mark, not a typical session.
CAPS = {"Frame": 10000, "Texture": 40000, "FontString": 5000, "AnimGroup": 2000, "Timer": 500}
FRAMES = {"Frame", "Button", "CheckButton", "StatusBar", "EditBox", "ScrollFrame", "Slider", "Cooldown", "GameTooltip", "Model", "PlayerModel", "MessageFrame", "ScrollingMessageFrame"}
made = {k: 0 for k in CAPS}
objects = G.SIM_OBJECTS
for i in range(1, len(objects) + 1):
    if not objects[i]["__made"]:
        continue
    kind = objects[i]["__type"]
    if kind in FRAMES:
        kind = "Frame"
    elif kind in ("MaskTexture", "Line"):
        kind = "Texture"
    elif kind == "AnimationGroup":
        kind = "AnimGroup"
    elif kind in ("Ticker",):
        kind = "Timer"
    if kind in made:
        made[kind] += 1
print("Objects made vs Forever's per-addon caps:", ", ".join("%s %d/%d" % (k, made[k], CAPS[k]) for k in CAPS))
over = [k for k in CAPS if made[k] > CAPS[k] * 0.5]
if over:
    print("OVER HALF A CAP:", " ".join(over))

if "-v" in sys.argv:
    prints = G.SIM_PRINTS
    for i in range(1, len(prints) + 1):
        print("PRINT", prints[i])

if "-v" in sys.argv:
    print("MOCK STAND-INS DROPPED (not in api.txt):", " ".join(sorted(k for k in G.SIM_REMOVED.keys())))
# An error fails the run, so a check that runs this (CI) stops on it.
if errs or (invented and not LENIENT):
    sys.exit(1)
