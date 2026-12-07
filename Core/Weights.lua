-- Stoa: what gear is worth to your role.
-- Item level says little in the old world: a +12 Intellect robe is no
-- upgrade for a warrior. Each class and role here has a rough weight for
-- each stat, so an item can be scored for the role you play and compared
-- with what you wear, scaled by level band as you go (see BANDS). The
-- weights are Stoa's own, kept simple on purpose:
-- they rank gear sensibly while levelling and in early raids, they don't
-- replace a theorycrafted list.
--
-- Stats come from the game's item stats table. Its keys differ a little
-- between clients, so each key is matched by the words in it (STRENGTH,
-- SPELL_HEALING ...) rather than by exact name.
local _, ns = ...
local Stoa = ns.Stoa

local Weights = {}
Stoa.Weights = Weights

-- Hit and crit are counted per point of percent, so their weights are large.
local W = {
	WARRIOR = {
		MELEE = { str = 2.0, agi = 1.4, sta = 0.4, ap = 1.0, hit = 18, crit = 16, dps = 6, armor = 0.01 },
		TANK = { sta = 1.5, str = 1.0, agi = 1.0, def = 1.5, dodge = 12, parry = 12, block = 4, armor = 0.08, hit = 8, dps = 3 },
	},
	PALADIN = {
		MELEE = { str = 2.0, agi = 1.2, int = 0.4, sta = 0.4, ap = 1.0, sp = 0.5, hit = 16, crit = 14, dps = 6 },
		TANK = { sta = 1.5, str = 0.8, agi = 0.8, int = 0.3, sp = 0.6, def = 1.5, dodge = 10, parry = 10, block = 4, armor = 0.08, hit = 6 },
		HEALER = { int = 1.0, heal = 0.9, sp = 0.9, mp5 = 2.0, spi = 0.3, scrit = 10, sta = 0.2 },
	},
	PRIEST = {
		RANGED = { sp = 1.0, int = 0.4, spi = 0.3, sta = 0.3, shit = 12, scrit = 8, mp5 = 1.0 },
		HEALER = { heal = 1.0, sp = 1.0, int = 0.8, spi = 0.8, mp5 = 2.0, scrit = 8, sta = 0.2 },
	},
	MAGE = {
		RANGED = { sp = 1.0, int = 0.6, spi = 0.2, sta = 0.3, shit = 14, scrit = 10, mp5 = 0.8 },
	},
	WARLOCK = {
		RANGED = { sp = 1.0, int = 0.4, sta = 0.5, spi = 0.2, shit = 14, scrit = 7 },
	},
	HUNTER = {
		RANGED = { agi = 2.0, rap = 1.0, ap = 0.8, int = 0.4, sta = 0.4, hit = 16, crit = 14, dps = 6 },
	},
	ROGUE = {
		MELEE = { agi = 1.8, str = 1.0, ap = 1.0, sta = 0.3, hit = 18, crit = 14, dps = 6 },
	},
	DRUID = {
		MELEE = { str = 2.4, agi = 1.8, sta = 0.6, ap = 1.0, int = 0.3, hit = 14, crit = 14 },
		TANK = { sta = 1.5, agi = 1.2, str = 1.0, armor = 0.1, def = 1.2, dodge = 10, hit = 6 },
		HEALER = { heal = 1.0, sp = 1.0, int = 0.8, spi = 0.9, mp5 = 2.0, scrit = 6, sta = 0.2 },
		RANGED = { sp = 1.0, int = 0.5, spi = 0.4, shit = 12, scrit = 8, mp5 = 1.0 },
	},
	SHAMAN = {
		MELEE = { str = 1.8, agi = 1.3, int = 0.4, ap = 1.0, hit = 15, crit = 13, dps = 7, sp = 0.4 },
		HEALER = { heal = 1.0, sp = 1.0, int = 0.9, mp5 = 2.4, spi = 0.3, scrit = 8 },
		RANGED = { sp = 1.0, int = 0.6, mp5 = 1.0, shit = 12, scrit = 9 },
	},
}

-- For a class playing a role it has no list for.
local BY_ROLE = {
	MELEE = W.WARRIOR.MELEE, TANK = W.WARRIOR.TANK, HEALER = W.PRIEST.HEALER, RANGED = W.MAGE.RANGED,
}

-- The game's stat key, by the words in it, to Stoa's short name. Checked in
-- order: the spell and ranged forms before the plain ones.
local KEYS = {
	{ "HIT_SPELL", "shit" }, { "SPELL_HIT", "shit" }, { "CRIT_SPELL", "scrit" }, { "SPELL_CRIT", "scrit" },
	{ "SPELL_HEALING", "heal" }, { "HEALING", "heal" },
	{ "SPELL_DAMAGE", "sp" }, { "SPELL_POWER", "sp" }, { "SPELLDAMAGE", "sp" },
	{ "RANGED_ATTACK_POWER", "rap" }, { "ATTACK_POWER", "ap" },
	{ "DAMAGE_PER_SECOND", "dps" },
	{ "STRENGTH", "str" }, { "AGILITY", "agi" }, { "STAMINA", "sta" }, { "INTELLECT", "int" }, { "SPIRIT", "spi" },
	{ "POWER_REGEN0", "mp5" }, { "MANA_REGENERATION", "mp5" },
	{ "DEFENSE", "def" }, { "DODGE", "dodge" }, { "PARRY", "parry" }, { "BLOCK", "block" },
	{ "HIT", "hit" }, { "CRIT", "crit" },
	{ "RESISTANCE0", "armor" }, { "ARMOR", "armor" },
}

local cache = {}

local function short(key)
	if cache[key] ~= nil then return cache[key] end
	local name = false
	for _, pair in ipairs(KEYS) do
		if key:find(pair[1], 1, true) then name = pair[2] break end
	end
	cache[key] = name
	return name
end

-- The lists above are for the level cap. Lower down, staying up and
-- drinking less matter more and hit and crit less (mobs are your level and
-- fights are short), so each band scales a few stats. Highest level first.
local BANDS = {
	{ from = 50, scale = {} },
	{ from = 30, scale = { sta = 1.25, spi = 1.25, hit = 0.8, crit = 0.8, shit = 0.8, scrit = 0.8, def = 0.8 } },
	{ from = 1, scale = { sta = 1.6, spi = 1.6, mp5 = 0.8, hit = 0.5, crit = 0.5, shit = 0.5, scrit = 0.5, def = 0.5, dodge = 0.7, parry = 0.7 } },
}
Weights.BANDS = BANDS

local built = {}

function Weights.current()
	local _, class = UnitClass("player")
	local role = Stoa:GetRole()
	if not role then return nil end
	local base = (W[class] and W[class][role]) or BY_ROLE[role]
	local level = Stoa:PlainNumber(UnitLevel("player")) or 60
	local band = BANDS[#BANDS]
	for _, b in ipairs(BANDS) do
		if level >= b.from then band = b break end
	end
	local key = tostring(base) .. band.from
	if not built[key] then
		local out = {}
		for stat, weight in pairs(base) do out[stat] = weight * (band.scale[stat] or 1) end
		built[key] = out
	end
	return built[key]
end

local ARMOR_FLOOR = 0.005
-- In the first levels gear has only a point or two of stats, and armour is a
-- real share of staying alive, so it counts for more. The extra fades out by
-- ARMOR_EARLY_UNTIL; roles that already weigh armour higher keep their weight.
local ARMOR_EARLY = 0.04
local ARMOR_EARLY_UNTIL = 20

local function armorWeight(weights)
	local base = weights.armor or ARMOR_FLOOR
	local level = Stoa:PlainNumber(UnitLevel("player")) or 60
	if level >= ARMOR_EARLY_UNTIL then return base end
	local early = ARMOR_FLOOR + ARMOR_EARLY * (ARMOR_EARLY_UNTIL - level) / (ARMOR_EARLY_UNTIL - 1)
	return math.max(base, early)
end

local getStats = (C_Item and C_Item.GetItemStats) or GetItemStats

-- Damage for one school ("+20 Shadow damage") is spell power to a caster
-- whose spells are of that school, and nothing to one whose aren't. The game's
-- stats table leaves it out, so it's read from the item's tooltip text. The
-- share is how much of a caster's damage the school carries.
local SCHOOL_SHARE = {
	PRIEST = { shadow = 1 },
	WARLOCK = { shadow = 1, fire = 0.6 },
	MAGE = { fire = 0.85, frost = 0.85, arcane = 0.6 },
	DRUID = { nature = 0.85, arcane = 0.85 },
	SHAMAN = { nature = 1, fire = 0.4, frost = 0.3 },
	PALADIN = { holy = 1 },
}
local SCHOOL_WORDS = { shadow = true, fire = true, frost = true, arcane = true, nature = true, holy = true }
Weights.SCHOOL_SHARE = SCHOOL_SHARE

local schoolCache = {}

-- { school = amount } from the item's lines, or false when it has none.
local function schoolDamage(link)
	if schoolCache[link] ~= nil then return schoolCache[link] end
	local getLines = C_TooltipInfo and C_TooltipInfo.GetHyperlink
	if not getLines then return false end
	local ok, data = pcall(getLines, link)
	if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return false end
	local found = false
	for _, line in ipairs(data.lines) do
		local text = line.leftText
		if type(text) == "string" and not Stoa:IsSecret(text) then
			text = text:lower()
			-- "+20 Shadow damage", "+20 Shadow Spell Damage", and the old
			-- "Increases damage done by Shadow spells and effects by up to 20".
			-- Weapon damage ("+ 3 - 7 Fire Damage") has a space after the plus.
			local amount, word = text:match("%+(%d+) (%a+) spell damage")
			if not amount then amount, word = text:match("%+(%d+) (%a+) damage$") end
			if not amount then word, amount = text:match("damage done by (%a+) spells and effects by up to (%d+)") end
			if amount and word and SCHOOL_WORDS[word] then
				found = found or {}
				found[word] = (found[word] or 0) + tonumber(amount)
			end
		end
	end
	if data.lines[1] then schoolCache[link] = found end
	return found
end

local function schoolOf(key)
	for word in pairs(SCHOOL_WORDS) do
		if key:find(word:upper(), 1, true) then return word end
	end
end

-- An item's worth to your role, or nil when its stats aren't known.
function Weights.score(link)
	local weights = Weights.current()
	if not (weights and link and getStats) or Stoa:IsSecret(link) then return nil end
	local ok, stats = pcall(getStats, link)
	if not ok or type(stats) ~= "table" then return nil end
	local total, seen = 0, 0
	local armor = armorWeight(weights)
	local _, class = UnitClass("player")
	local shares = (weights.sp or 0) > 0 and SCHOOL_SHARE[class] or nil
	local keyed = false
	for key, value in pairs(stats) do
		local name = type(key) == "string" and short(key)
		value = Stoa:PlainNumber(value)
		-- A school's own damage, should a client list it: by the school's share.
		local school = name == "sp" and schoolOf(key)
		if school then
			keyed = true
			name = false
			if value then
				seen = seen + 1
				total = total + value * weights.sp * (shares and shares[school] or 0)
			end
		end
		if name and value then seen = seen + 1 end
		-- Every role values armour a little, so plain armour with no other
		-- stats still scores (and mail beats leather for the same slot).
		local weight = (name == "armor" and armor) or weights[name] or 0
		if name and value then total = total + value * weight end
	end
	if not keyed then
		local schools = schoolDamage(link)
		for school, value in pairs(schools or {}) do
			seen = seen + 1
			total = total + value * (weights.sp or 0) * (shares and shares[school] or 0)
		end
	end
	-- Second: how many stats were read, so "nothing your role counts" (a
	-- real answer) is told from "no stats to read".
	return total, seen
end
