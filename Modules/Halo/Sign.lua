-- Stoa: the signature kit.
-- What every spec signature is made of, so a new class is mostly a list of
-- its spells: coins on the Halo's right (a timer that drains, or a
-- cooldown that comes back), a caption under them, a large word over the
-- ring, and the outline on the combat bar's next press.
--
-- Aura details and cooldowns can be secret in combat. Lookups go by name
-- through the client, your own casts stand in for timers the game hides,
-- and anything unreadable shows less rather than guessing.
local _, ns = ...
local Stoa = ns.Stoa
local UI = Stoa.UI

local Sign = {}
Stoa.Sign = Sign

Sign.COIN = 26
Sign.RADIUS = 168
-- Right of the ring, clear of the target plaque above and the mana number
-- below. 0 = due right.
Sign.ANGLES = { 10, -12, -34 }
-- Below this many seconds left, a timer brightens as a heads-up.
Sign.ENDING = 3

function Sign.knows(spellID)
	if not spellID then return false end
	if IsPlayerSpell and IsPlayerSpell(spellID) then return true end
	return IsSpellKnown and IsSpellKnown(spellID) or false
end

-- A lookup from keys to spell names, read from the client once each so
-- the names match whatever language it runs in.
function Sign.names(spells)
	local cache = {}
	return function(key)
		if not cache[key] and spells[key] then
			local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spells[key])
			if name then cache[key] = name end
		end
		return cache[key]
	end
end

function Sign.aura(unit, name, filter)
	if not name or not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return nil end
	local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, filter)
	if ok then return aura end
end

-- Seconds left on an aura, or nil when the times are hidden.
function Sign.left(aura)
	local expires = Stoa:PlainNumber(aura and aura.expirationTime)
	if not expires or expires == 0 then return nil end
	return expires - GetTime()
end

-- How long a spell of yours lasts, talents included: the length last seen
-- on its aura, else the length in the spell's own description (the game
-- writes talent changes into it), else `base`. Talent and level changes
-- clear what was read, so the next look reads again.
local lengths, seen = {}, {}

local function described(spellID, base)
	local text = C_Spell and C_Spell.GetSpellDescription and C_Spell.GetSpellDescription(spellID)
	if type(text) ~= "string" or Stoa:IsSecret(text) or text == "" then return nil end
	-- The description's time closest to the base length, so a "every 3
	-- sec" beside "over 18 sec" isn't taken for it.
	local best
	for number, unit in text:gmatch("(%d+%.?%d*)%s*(%a+)") do
		local value = tonumber(number)
		unit = unit:lower()
		if unit == "min" or unit == "mins" or unit == "minutes" or unit == "minute" then
			value = value * 60
		elseif not (unit == "sec" or unit == "secs" or unit == "seconds" or unit == "second") then
			value = nil
		end
		if value and value >= base * 0.5 and value <= base * 3
			and (not best or math.abs(value - base) < math.abs(best - base)) then
			best = value
		end
	end
	return best or base
end

function Sign.length(spellID, base)
	if not spellID then return base end
	local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
	if name and seen[name] then return seen[name] end
	local length = lengths[spellID]
	if not length then
		length = described(spellID, base)
		-- Not loaded yet: use the base and read again next time.
		if not length then return base end
		lengths[spellID] = length
	end
	return length
end

-- Remember the full length of your own aura when the game shows it.
function Sign.learn(name, aura)
	local duration = name and aura and Stoa:PlainNumber(aura.duration)
	if duration and duration > 0 then seen[name] = duration end
end

local function forget()
	wipe(lengths)
	wipe(seen)
end
for _, event in ipairs({ "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "PLAYER_LEVEL_UP" }) do
	Stoa:On(event, forget)
end

-- An aura's stacks, or nil when hidden.
function Sign.stacks(aura)
	return Stoa:PlainNumber(aura and aura.applications)
end

-- When a spell comes back and its cooldown's length; nil when it's ready.
-- The third value says whether the game would say at all.
function Sign.readyAt(spellID)
	local info = C_Spell and C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(spellID)
	if type(info) ~= "table" then return nil, nil, false end
	local start, duration = Stoa:PlainNumber(info.startTime), Stoa:PlainNumber(info.duration)
	if not start or not duration then return nil, nil, false end
	if start == 0 or duration <= 1.5 then return nil, nil, true end
	return start + duration, duration, true
end

-- Your own casts time the cooldowns the game hides in combat: when each
-- spell was last cast, and how long its cooldown was the last time the
-- game showed it (out of combat, say), by name so every rank counts.
local castAt, cooldownOf = {}, {}

local function learnCooldown(spellID)
	local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
	if not name then return end
	local _, duration, readable = Sign.readyAt(spellID)
	if readable and duration and duration > 1.5 then cooldownOf[name] = duration end
	return name
end

Stoa:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, function(_, _, spellID)
	if not spellID or Stoa:IsSecret(spellID) then return end
	local name = learnCooldown(spellID)
	if name then castAt[name] = GetTime() end
end)

-- Whether a spell is off cooldown (the global cooldown aside), or nil when
-- the game won't say and your casts can't tell. `guess` is a cooldown
-- length to time from your last cast before the game has shown one.
function Sign.ready(spellID, guess)
	local managed = Stoa.Manager and Stoa.Manager:Ready(spellID)
	if managed ~= nil then return managed end
	local ends, duration, readable = Sign.readyAt(spellID)
	if readable then
		if duration and duration > 1.5 then learnCooldown(spellID) end
		return not ends or ends - GetTime() <= 0.3
	end
	local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
	local length = name and (cooldownOf[name] or guess)
	if not length then return nil end
	local at = castAt[name]
	return not at or GetTime() - at >= length - 0.3
end

function Sign.hostileTarget()
	if not UnitExists("target") then return false end
	local hostile = UnitCanAttack("player", "target")
	if Stoa:IsSecret(hostile) then return true end
	local dead = UnitIsDeadOrGhost("target")
	return hostile and not (not Stoa:IsSecret(dead) and dead)
end

function Sign.unitKey(unit)
	local guid = UnitGUID(unit)
	if guid and not Stoa:IsSecret(guid) then return guid end
end

function Sign.targetKey()
	return Sign.unitKey("target") or "target"
end

-- The game's own suggested next spell, by name, where it offers one.
function Sign.assisted()
	if not (C_AssistedCombat and C_AssistedCombat.GetNextCastSpell) then return nil end
	local ok, spellID = pcall(C_AssistedCombat.GetNextCastSpell, false)
	if ok and spellID and not Stoa:IsSecret(spellID) then
		return C_Spell.GetSpellName(spellID)
	end
end

-- Spells found by name, for Forever spells whose IDs STOA doesn't carry:
-- the ID of the one you know, or nil. Read again when spells change.
local byName = {}
Stoa:On("SPELLS_CHANGED", function() wipe(byName) end)

function Sign.spell(name)
	if not name then return nil end
	local id = byName[name]
	if id == nil then
		id = false
		local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
		local found = type(info) == "table" and info.spellID
		if found and not Stoa:IsSecret(found) and Sign.knows(found) then id = found end
		byName[name] = id
	end
	return id or nil
end

-- A spell you know, by name, that is off cooldown and usable now (rage,
-- energy, a reactive strike's opening). A cooldown the game hides counts
-- as not ready, so the outline doesn't claim what it can't see.
function Sign.can(name)
	local id = Sign.spell(name)
	if not id or not Sign.ready(id) then return false end
	if C_Spell and C_Spell.IsSpellUsable then
		local ok, usable = pcall(C_Spell.IsSpellUsable, id)
		if ok and usable ~= nil and not Stoa:IsSecret(usable) and not usable then return false end
	end
	return true
end

-- A spell you know, by name, that the game says you can use now: for
-- strikes with no real cooldown that open up (Execute, Revenge, Overpower).
function Sign.usable(name)
	local id = Sign.spell(name)
	if not id or not (C_Spell and C_Spell.IsSpellUsable) then return false end
	local ok, usable = pcall(C_Spell.IsSpellUsable, id)
	return ok and not Stoa:IsSecret(usable) and usable == true
end

-- Whether your own debuff of this name is missing from the target.
function Sign.missing(name)
	return not Sign.aura("target", name, "HARMFUL|PLAYER")
end

-- Your mana, 0 to 1, or nil when hidden.
function Sign.manaShare()
	local mana, most = Stoa:PlainNumber(UnitPower("player", 0)), Stoa:PlainNumber(UnitPowerMax("player", 0))
	if mana and most and most > 0 then return mana / most end
end

function Sign.inCombat()
	return Stoa:GetState() == Stoa.STATE_COMBAT
end

-- The druid form you're in: "bear", "cat", "moonkin", "travel" or nil.
local FORMS = { [1] = "cat", [5] = "bear", [8] = "bear", [31] = "moonkin", [3] = "travel", [4] = "travel", [27] = "travel", [29] = "travel" }
function Sign.form()
	if not GetShapeshiftFormID then return nil end
	local id = GetShapeshiftFormID()
	if Stoa:IsSecret(id) then return nil end
	return id and FORMS[id] or nil
end

-- Building -----------------------------------------------------------------------

-- The ground line (Halo shape) has no ring to stand beside: the coins sit
-- in a row over the power bar instead, from its inner end outwards.
local function groundLine()
	local module = Stoa.modules.Halo
	return module and module.Line and module:Line() and module.LINE or nil
end
local LINE_COIN_GAP, LINE_COIN_LIFT = 6, 10

-- For the specs that draw their own coins (Shadow, Discipline, Paladin):
-- the same row. Each answers true when it placed the piece.
Sign.groundLine = groundLine
-- Where the coin row's bottom edge sits: over the power bar, or beside it
-- when the shape keeps its numbers above.
local function coinRowY(line)
	-- Beside the bar: level with it.
	if line.below then return line.y - Sign.COIN / 2 end
	return line.y + (line.top or line.height / 2) + LINE_COIN_LIFT
end
-- Where the row starts: the bar's inner end, or past its outer end when
-- the shape keeps its numbers above the bars.
local function coinRowX(line)
	return line.below and (line.gap + line.width + 12) or line.gap
end
-- The side rail (on your left): the coins run in a row above the rails,
-- outwards from their inner edge, so they clear the numbers beside them.
local function sideRail()
	local module = Stoa.modules.Halo
	return module and module.Rail and module:Rail() and module.RAIL or nil
end
Sign.sideRail = sideRail
local function railLeft(rail)
	return rail.x + 2 * rail.width + rail.gap + 8
end
Sign.railLeft = railLeft
function Sign.lineCoin(coin, halo, i)
	local rail = sideRail()
	if rail then
		coin:SetPoint("BOTTOMRIGHT", halo, "CENTER", -(rail.x + (i - 1) * (Sign.COIN + LINE_COIN_GAP)), rail.bottom + rail.height + 8)
		return true
	end
	local line = groundLine()
	if not line then return false end
	coin:SetPoint("BOTTOMLEFT", halo, "BOTTOM", coinRowX(line) + (i - 1) * (Sign.COIN + LINE_COIN_GAP), coinRowY(line))
	return true
end
function Sign.lineCaption(caption, halo)
	local rail = sideRail()
	if rail then
		caption:SetJustifyH("RIGHT")
		caption:SetPoint("BOTTOMRIGHT", halo, "CENTER", -rail.x, rail.bottom + rail.height + 8 + Sign.COIN + 4)
		return true
	end
	local line = groundLine()
	if not line then return false end
	-- Out at the line's right end, past the power number and level with
	-- it, so nothing stands over the line but the coins (a healer's cast
	-- bar sits above them, Halo:PlaceCast).
	caption:SetJustifyH("LEFT")
	caption:SetPoint("LEFT", halo, "BOTTOM", line.gap + line.width + (line.numbers and 14 or 76) + 6, line.y)
	return true
end

function Sign.buildCoins(halo)
	local coins = {}
	for i = 1, #Sign.ANGLES do
		local coin = CreateFrame("Frame", nil, halo)
		coin:SetSize(Sign.COIN, Sign.COIN)
		if not Sign.lineCoin(coin, halo, i) then
			local angle = math.rad(Sign.ANGLES[i])
			coin:SetPoint("CENTER", halo, "CENTER", Sign.RADIUS * math.cos(angle), Sign.RADIUS * math.sin(angle))
		end
		local ring = UI.circle(coin, "BORDER", 0, Sign.COIN)
		ring:SetPoint("CENTER")
		ring:SetColorTexture(1, 1, 1)
		local fill = UI.circle(coin, "BORDER", 1, Sign.COIN - 4, "panel")
		fill:SetPoint("CENTER")
		local cooldown = CreateFrame("Cooldown", nil, coin, "CooldownFrameTemplate")
		cooldown:SetPoint("CENTER")
		cooldown:SetSize(Sign.COIN - 4, Sign.COIN - 4)
		cooldown:SetSwipeTexture(UI.CIRCLE_MASK)
		cooldown:SetSwipeColor(0, 0, 0, 0.65)
		cooldown:SetDrawEdge(false)
		cooldown:SetDrawBling(false)
		cooldown:SetHideCountdownNumbers(true)
		if cooldown.SetUseCircularEdge then cooldown:SetUseCircularEdge(true) end
		-- The letter sits above the cooldown, which hides itself when idle.
		local face = CreateFrame("Frame", nil, coin)
		face:SetAllPoints()
		face:SetFrameLevel(cooldown:GetFrameLevel() + 2)
		local letter = UI.text(face, "mark", Stoa.typeSize.label, "text", "CENTER")
		letter:SetPoint("CENTER", 0, 1)
		UI.legible(letter)
		coin.ring, coin.cooldown, coin.letter = ring, cooldown, letter
		coin:Hide()
		coins[i] = coin
	end
	return coins
end

-- The caption under the coins: counts, procs, stacks.
function Sign.buildCaption(halo)
	local caption = UI.caption(halo, "")
	if not Sign.lineCaption(caption, halo) then
		local angle = math.rad(Sign.ANGLES[#Sign.ANGLES])
		caption:SetPoint("TOP", halo, "CENTER", Sign.RADIUS * math.cos(angle), Sign.RADIUS * math.sin(angle) - Sign.COIN / 2 - 4)
	end
	UI.legible(caption)
	return caption
end

-- The large word over the ring (TAUNT, a missing form).
function Sign.buildWord(halo, text)
	local word = UI.text(halo, "serif", Stoa.typeSize.title, "danger", "CENTER")
	word:SetPoint("BOTTOM", halo, "TOP", 0, 6)
	Stoa:SetFont(word, "serif", Stoa.typeSize.title, "OUTLINE")
	word:SetText(text or "")
	word:Hide()
	return word
end

-- Coins ------------------------------------------------------------------------
-- A timer coin (a DoT, a buff you keep up) is lit while it runs, draining
-- as it goes, turns pale gold in its last seconds, and fades to a faint
-- outline once it's off, like an unticked line on a checklist: it keeps its
-- place, so what's missing reads at a glance. A cooldown coin is pale gold
-- when ready, bone while its effect is up, and muted while it comes back.

-- How far a timer coin that's off fades.
local OFF_ALPHA = 0.35

function Sign.paintTimer(coin, state)
	local off = state == "off"
	local token = state == "ending" and "accent" or "muted"
	local r, g, b = Stoa:Color(token)
	coin.ring:SetVertexColor(r, g, b, state == "on" and 0.7 or 1)
	coin.letter:SetTextColor(Stoa:Color(state == "on" and "text" or token))
	UI.coinLit(coin, not off)
	coin.ring:SetAlpha(off and OFF_ALPHA or 1)
	coin.letter:SetAlpha(off and OFF_ALPHA + 0.15 or 1)
end
local paintTimer = Sign.paintTimer

local function paintCooldown(coin, state)
	local token = state == "ready" and "accent" or state == "active" and "text" or "muted"
	local r, g, b = Stoa:Color(token)
	coin.ring:SetVertexColor(r, g, b, state == "cooling" and 0.6 or 1)
	coin.letter:SetTextColor(Stoa:Color(state == "cooling" and "muted" or token))
	UI.coinLit(coin, state ~= "cooling")
	coin.ring:SetAlpha(1)
	coin.letter:SetAlpha(1)
end

local function letter(coin, text)
	coin.letter:SetText(text)
	Stoa:SetFont(coin.letter, "serif", text:len() > 1 and Stoa.typeSize.body or Stoa.typeSize.label)
end

-- A timer running until `ends` out of `length`. With no time known but an
-- aura seen, the client may still draw the swipe from the aura. Returns
-- "on", "ending" or "off".
function Sign.timer(coin, text, ends, length, aura, unit)
	letter(coin, text)
	coin.cooldown:SetReverse(true)
	coin:Show()
	if ends and ends > GetTime() then
		coin.cooldown:SetCooldown(ends - length, length)
		local state = ends - GetTime() < Sign.ENDING and "ending" or "on"
		paintTimer(coin, state)
		return state
	end
	if aura then
		if C_UnitAuras.GetAuraDuration and coin.cooldown.SetCooldownFromDurationObject then
			pcall(function()
				coin.cooldown:SetCooldownFromDurationObject(C_UnitAuras.GetAuraDuration(unit, aura.auraInstanceID))
			end)
		end
		paintTimer(coin, "on")
		return "on"
	end
	coin.cooldown:Clear()
	paintTimer(coin, "off")
	return "off"
end

-- A cooldown coin for a spell. `castAt` is your last cast of it, for when
-- the game hides the cooldown; `active` shows its effect is up. Returns
-- "ready", "active" or "cooling".
function Sign.cooldown(coin, text, spellID, castAt, length, active)
	letter(coin, text)
	UI.coinArt(coin, spellID)
	coin.cooldown:SetReverse(false)
	coin:Show()
	local manager = Stoa.Manager
	if not active and manager then active = manager:Active(spellID) or active end
	if active then
		coin.cooldown:Clear()
		paintCooldown(coin, "active")
		return "active"
	end
	-- The game's Cooldown Manager, when Stoa reads it, knows in combat.
	local managed = manager and manager:Ready(spellID)
	if managed ~= nil then
		if managed then
			coin.cooldown:Clear()
			paintCooldown(coin, "ready")
			return "ready"
		end
		manager:Draw(coin.cooldown, spellID)
		paintCooldown(coin, "cooling")
		return "cooling"
	end
	local ends, duration, readable = Sign.readyAt(spellID)
	if not readable then
		if castAt and length and GetTime() - castAt < length then
			ends, duration = castAt + length, length
		end
		-- The client can still draw a hidden cooldown's swipe.
		if C_Spell.GetSpellCooldownDuration and coin.cooldown.SetCooldownFromDurationObject then
			local drawn = pcall(function()
				coin.cooldown:SetCooldownFromDurationObject(C_Spell.GetSpellCooldownDuration(spellID))
			end)
			if drawn then
				local state = ends and "cooling" or "ready"
				paintCooldown(coin, state)
				return state
			end
		end
	end
	if ends and ends > GetTime() then
		coin.cooldown:SetCooldown(ends - duration, duration)
		paintCooldown(coin, "cooling")
		return "cooling"
	end
	coin.cooldown:Clear()
	paintCooldown(coin, "ready")
	return "ready"
end

function Sign.hideFrom(coins, first)
	for i = first, #coins do
		coins[i].cooldown:Clear()
		coins[i]:Hide()
	end
end

-- Casts --------------------------------------------------------------------------
-- Your casts, kept per target, so a DoT's time survives switching targets
-- and a hidden cooldown can still be timed.

local Casts = {}
Casts.__index = Casts

function Sign.casts(longest)
	return setmetatable({ onTarget = {}, own = {}, longest = longest or 60 }, Casts)
end

function Casts:Note(key, onTarget)
	local now = GetTime()
	self.own[key] = now
	if not onTarget then return end
	for who, list in pairs(self.onTarget) do
		local live = false
		for _, at in pairs(list) do
			if now - at < self.longest then live = true end
		end
		if not live then self.onTarget[who] = nil end
	end
	local who = Sign.targetKey()
	self.onTarget[who] = self.onTarget[who] or {}
	self.onTarget[who][key] = now
end

-- When you last cast this at your target, if within `length` seconds.
function Casts:On(key, length)
	local list = self.onTarget[Sign.targetKey()]
	local at = list and list[key]
	if at and GetTime() - at < length then return at end
end

-- When you last cast this at all.
function Casts:Last(key)
	return self.own[key]
end

-- If the game hides which target is which, a target change forgets them.
function Casts:ForgetHidden()
	self.onTarget.target = nil
end

-- A DoT or debuff of yours on the target: the aura's own time when shown,
-- otherwise your cast at this target.
function Sign.debuff(coin, text, name, casts, key, length)
	UI.coinArt(coin, name)
	local aura = Sign.aura("target", name, "HARMFUL|PLAYER")
	Sign.learn(name, aura)
	local left = Sign.left(aura)
	if left then return Sign.timer(coin, text, GetTime() + left, length, aura, "target"), aura end
	local at = casts:On(key, length)
	if at then return Sign.timer(coin, text, at + length, length), aura end
	return Sign.timer(coin, text, nil, length, aura, "target"), aura
end

-- A buff of yours on yourself, the same way.
function Sign.buff(coin, text, name, casts, key, length)
	UI.coinArt(coin, name)
	local aura = Sign.aura("player", name, "HELPFUL")
	local left = Sign.left(aura)
	if left then return Sign.timer(coin, text, GetTime() + left, length, aura, "player"), aura end
	local at = not aura and casts:Last(key)
	if at and GetTime() - at < length then return Sign.timer(coin, text, at + length, length), aura end
	return Sign.timer(coin, text, nil, length, aura, "player"), aura
end

-- Everyone in your group, yourself included.
function Sign.groupUnits()
	local units = { "player" }
	if IsInRaid() then
		units = {}
		for i = 1, GetNumGroupMembers() do units[#units + 1] = "raid" .. i end
	elseif IsInGroup() then
		for i = 1, GetNumSubgroupMembers() do units[#units + 1] = "party" .. i end
	end
	return units
end

-- How many in your group carry your aura of this name.
function Sign.countOnGroup(name)
	local count = 0
	for _, unit in ipairs(Sign.groupUnits()) do
		if UnitExists(unit) and Sign.aura(unit, name, "HELPFUL|PLAYER") then count = count + 1 end
	end
	return count
end

-- Whether your target is fighting someone else and wants a taunt.
function Sign.wantsTaunt()
	if not IsInGroup() or not Sign.hostileTarget() then return false end
	local fighting = UnitAffectingCombat("target")
	if Stoa:IsSecret(fighting) or not fighting then return false end
	local status = UnitThreatSituation("player", "target")
	if Stoa:IsSecret(status) then return false end
	return status == nil or status <= 1
end

-- Combo points on the target, or nil when hidden.
function Sign.comboPoints()
	local points
	if Enum and Enum.PowerType and Enum.PowerType.ComboPoints and UnitPower then
		points = Stoa:PlainNumber(UnitPower("player", Enum.PowerType.ComboPoints))
	end
	if not points and GetComboPoints then
		points = Stoa:PlainNumber(GetComboPoints("player", "target"))
	end
	return points
end

function Sign.power()
	return Stoa:PlainNumber(UnitPower("player"))
end

-- A signature module: runs Refresh on the events every signature cares
-- about and on a short ticker in combat. `extra` lists more events.
function Sign.wire(module, extra)
	local function refresh() xpcall(module.Refresh, Stoa.catch, module) end
	Stoa:On("PLAYER_TARGET_CHANGED", function()
		if module.casts then module.casts:ForgetHidden() end
		refresh()
	end)
	Stoa:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, function(unit, _, spellID)
		if module.NoteCast and spellID and not Stoa:IsSecret(spellID) then
			local name = C_Spell.GetSpellName(spellID)
			if name then xpcall(module.NoteCast, Stoa.catch, module, name, spellID) end
		end
		refresh()
	end)
	Stoa:OnUnit("UNIT_AURA", { "player", "target" }, refresh)
	for _, event in ipairs({ "SPELL_UPDATE_COOLDOWN", "UPDATE_SHAPESHIFT_FORM", "UNIT_THREAT_LIST_UPDATE",
		"GROUP_ROSTER_UPDATE", "STOA_ROLE_CHANGED", "STOA_STATE_CHANGED", "SPELLS_CHANGED", "STOA_COOLDOWNS" }) do
		Stoa:On(event, refresh)
	end
	for _, event in ipairs(extra or {}) do Stoa:On(event, refresh) end
	local ticking = true
	Stoa:On("STOA_TICK", function()
		if not ticking or not Sign.inCombat() or not module:Active() then return end
		if not xpcall(module.Refresh, Stoa.catch, module) then ticking = false end
	end)
	refresh()
end

-- Sets the combat bar's outline, when this signature owns it.
function Sign.setNext(module, spellName)
	local bar = Stoa.modules.CombatBar
	if not (bar and bar.SetNext) or not module:Active() then return end
	bar:SetNext(Sign.inCombat() and spellName or nil)
end

-- Every other class ------------------------------------------------------------------
-- Every class has a signature file now; this stays for any class the
-- game adds, so it still gets the combat bar's outline: the game's own
-- suggestion for the next press, where it gives one. The Halo's slot
-- shows its main cooldown (Halo.lua).

local Assist = Stoa:NewModule("Assist", {})

local SIGNED = { PRIEST = true, PALADIN = true, DRUID = true, MAGE = true, WARRIOR = true, ROGUE = true, HUNTER = true, WARLOCK = true, SHAMAN = true }

function Assist:Active()
	local _, classFile = UnitClass("player")
	return classFile ~= nil and not SIGNED[classFile]
end

function Assist:Refresh()
	Sign.setNext(self, Sign.hostileTarget() and Sign.assisted() or nil)
end

function Assist:OnEnable()
	if not self:Active() then return end
	Sign.wire(self)
end
