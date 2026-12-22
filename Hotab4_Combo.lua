-- Hotab4 Combo v0.12.47
-- Adler32: 3360470103
-- Carnival Core | Dark Carnival Assistant by Hotab4

local DC_VERSION = "0.12.47"

local Config = (function()
	local c = type(Config) == "table" and Config or {}
	local mem = {}
	local rs, ri, ws, wi = c.ReadString, c.ReadInt, c.WriteString, c.WriteInt
	if not (rs and ri and ws and wi) and Log and Log.Write then
		Log.Write("[Carnival Core] Config API missing, settings kept in memory")
	end
	return {
		ReadString = rs or function(s, n, d)
			local v = mem[tostring(s) .. "\0" .. tostring(n)]
			if v == nil then return d end
			return tostring(v)
		end,
		ReadInt = ri or function(s, n, d) return tonumber(mem[tostring(s) .. "\0" .. tostring(n)]) or d end,
		WriteString = ws or function(s, n, v) mem[tostring(s) .. "\0" .. tostring(n)] = v end,
		WriteInt = wi or function(s, n, v) mem[tostring(s) .. "\0" .. tostring(n)] = v end,
	}
end)()

local __loaders, __loaded = {}, {}
local function __require(name)
	local m = __loaded[name]
	if m == nil then
		local loader = __loaders[name]
		if not loader then return require(name) end
		m = loader()
		__loaded[name] = m
	end
	return m
end

local __pchan = {sig = nil, since = 0, cf = nil, ch = nil, cv = false}

local function __reset_pchan()
	__pchan.sig, __pchan.since = nil, 0
	__pchan.cf, __pchan.ch, __pchan.cv = nil, nil, false
end

local function __hero_channel_like(hero)
	if not hero then return false end
	local f = GlobalVars.GetFrameCount()
	if __pchan.cf == f and __pchan.ch == hero then return __pchan.cv end
	if NPC.IsChannellingAbility(hero) then
		__pchan.sig, __pchan.since = nil, 0
		__pchan.cf, __pchan.ch, __pchan.cv = f, hero, true
		return true
	end
	local PSEUDO_CAP = 6.5
	local names = {}
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local dur = Modifier.GetDuration(m) or 0
		if dur >= 0 and dur <= 10.5 then
			local mn = (Modifier.GetName(m) or ""):lower()
			local is_post_or_buff = mn:find("complete", 1, true) or mn:find("captured", 1, true)
				or mn:find("buff", 1, true) or mn:find("bonus", 1, true) or mn:find("cooldown", 1, true)
				or mn:find("reward", 1, true) or mn:find("aura", 1, true) or mn:find("done", 1, true)
				or mn:find("finished", 1, true) or mn:find("speed", 1, true) or mn:find("damage", 1, true)
				or mn:find("armor", 1, true) or mn:find("regen", 1, true) or mn:find("heal", 1, true)
				or mn:find("affix", 1, true) or mn:find("watcher", 1, true) or mn:find("souvenir", 1, true)
			if not is_post_or_buff then
				if mn:find("channel_outpost", 1, true) or mn:find("channeling", 1, true)
					or mn:find("channelling", 1, true) or mn:find("capturing", 1, true)
					or mn:find("open_chest", 1, true) or mn:find("channel_chest", 1, true)
					or mn:find("teleport_then_delete", 1, true) then
					names[#names + 1] = mn
				end
			end
		end
	end
	local res
	if #names == 0 then
		__pchan.sig, __pchan.since = nil, 0
		res = false
	else
		table.sort(names)
		local sig = table.concat(names, "|")
		local t = os.clock()
		if __pchan.sig ~= sig then
			__pchan.sig, __pchan.since = sig, t
			res = true
		else
			res = (t - (__pchan.since or t)) <= PSEUDO_CAP
		end
	end
	__pchan.cf, __pchan.ch, __pchan.cv = f, hero, res
	return res
end

__loaders["assets.dc_menu"] = function()
local language_setting = Menu.Find("SettingsHidden", "", "", "", "Main", "Language")
local language_name = language_setting and language_setting:List()[language_setting:Get() + 1]
local ru = (language_name and language_name:match("%a+")) == "ru"

local M = {
	main = ru and "Главная" or "Autoplay",
	fight = ru and "Бой" or "Fight",
	shop = ru and "Лавка" or "Shop",
	pick = ru and "Лобби" or "Lobby",
	service = ru and "Выход и сервис" or "Leave & Service",
}

function M.group(page, name)
	return Menu.Create("Miscellaneous", "Other", "Dark Carnival", page, name)
end

function M.find(page, group, widget)
	return Menu.Find("Miscellaneous", "Other", "Dark Carnival", page, group, widget)
end

return M
end

__loaders["assets.dc_shared"] = function()
return {}
end
__loaders["assets.dc_fight"] = function()
local fight = {}

local _dbg_w
local function log(...)
	if (...) == "reactive" then
		local sh = __require("assets.dc_shared")
		if sh and sh.jlog then pcall(sh.jlog, ...) end
	end
	if not (Log and Log.Write) then return end
	if _dbg_w == nil and Menu and Menu.Find then
		_dbg_w = Menu.Find("Miscellaneous", "Other", "Dark Carnival", "Leave & Service", "Compatibility", "Debug Log")
			or Menu.Find("Miscellaneous", "Other", "Dark Carnival", "Выход и сервис", "Compatibility", "Debug Log")
			or false
	end
	if not _dbg_w or not _dbg_w:Get() then return end
	local parts = {"[DC-Fight]"}
	for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
	Log.Write(table.concat(parts, " "))
end

fight.ITEMS = {
	item_blink = {role = "blink"},
	item_arcane_blink = {role = "blink"},
	item_swift_blink = {role = "blink"},
	item_overwhelming_blink = {role = "blink", key = "radius"},

	item_black_king_bar = {role = "buff", when = "big", dodge = true},
	item_manta = {role = "buff", when = "big", dodge = true},
	item_ghost = {role = "buff", when = "hurt", dodge = true},
	item_book_of_shadows = {role = "self", when = "hurt", dodge = true},
	item_dc_force_boots = {role = "buff", when = "chase", dodge = true},
	item_force_boots = {role = "buff", when = "chase", dodge = true},

	item_crimson_guard = {role = "buff", when = "danger"},
	item_pipe = {role = "buff", when = "danger"},
	item_blade_mail = {role = "buff", when = "close_danger"},
	item_glimmerdark_shield = {role = "buff", when = "danger"},
	item_eternal_shroud = {role = "buff", when = "danger"},
	item_oblivions_locket = {role = "buff", when = "hurt"},
	item_disperser = {role = "self", when = "danger"},
	item_lotus_orb = {role = "self", when = "danger"},
	item_pavise = {role = "self", when = "danger"},
	item_medallion_of_courage = {role = "self", when = "danger"},
	item_glimmer_cape = {role = "self", when = "hurt"},
	item_dc_trickster_cloak = {role = "buff", when = "hurt"},
	item_trickster_cloak = {role = "buff", when = "hurt"},
	item_flicker = {role = "buff", when = "hurt"},
	item_mask_of_madness = {role = "buff"},
	item_satanic = {role = "buff", when = "hurt"},
	item_necronomicon = {role = "buff", when = "big"},
	item_necronomicon_2 = {role = "buff", when = "big"},
	item_necronomicon_3 = {role = "buff", when = "big"},
	item_necronomicon_4 = {role = "buff", when = "big"},
	item_pocket_roshan = {role = "buff", when = "big"},
	item_ancient_janggo = {role = "buff", when = "danger"},
	item_boots_of_bearing = {role = "buff", when = "danger"},
	item_dc_boots_of_bearing = {role = "buff", when = "danger"},
	item_phase_boots = {role = "buff", when = "chase"},
	item_spider_legs = {role = "buff", when = "chase"},
	item_dc_mistwoods_striders = {role = "buff", when = "chase"},
	item_slippers_of_the_abyss = {role = "buff", when = "danger"},
	item_silver_edge = {role = "buff", when = "big"},
	item_invis_sword = {role = "buff", when = "big"},
	item_bloodstone = {role = "buff", when = "hurt", skip_mod = "modifier_item_bloodstone_active"},
	item_minotaur_horn = {role = "buff", when = "danger"},
	item_conjurers_catalyst = {role = "buff", when = "big"},
	item_dc_conjurers_catalyst = {role = "buff", when = "big"},
	item_dc_bronze_legion_gauntlets = {role = "buff", when = "danger"},
	item_dc_crusaders_sabatons = {role = "buff", when = "danger"},
	item_dc_demolitionists_boots = {role = "buff", when = "danger"},
	item_dc_tesla_coil = {role = "buff", when = "danger"},
	item_dc_explosive_spring = {role = "buff", when = "danger"},
	item_dc_ofrenda = {role = "buff", when = "big"},
	item_caduceus = {role = "buff", when = "team_hurt"},
	item_bloodslinger = {role = "buff", when = "danger"},
	item_treads_of_ermacor = {role = "buff", when = "danger", min_cd = 3},
	item_wraith_pact = {role = "self", when = "danger"},
	item_mjollnir = {role = "self", when = "danger"},
	item_solar_crest = {role = "self", when = "danger"},

	item_armlet = {role = "toggle"},
	item_berserkers_sabatons = {role = "toggle"},
	item_revenants_brooch = {role = "toggle"},

	item_shivas_guard = {role = "aoe", key = "blast_radius"},
	item_crellas_crozier = {role = "aoe", key = "active_radius"},
	item_veil_of_discord = {role = "aoe", key = "debuff_radius"},
	item_dc_havoc_hammer = {role = "aoe", key = "range"},
	item_havoc_hammer = {role = "aoe", key = "range"},
	item_dc_ogre_seal_totem = {role = "aoe", key = "radius"},
	item_ogre_seal_totem = {role = "aoe", key = "radius"},
	item_dc_pyrebrand = {role = "aoe", key = "radius"},
	item_watchers_gaze = {role = "aoe", key = "radius"},
	item_gungir = {role = "ground", key = "radius"},
	item_dc_cluster_bomb = {role = "ground", key = "radius"},
	item_blood_grenade = {role = "ground", key = "radius"},
	item_fallen_sky = {role = "ground", key = "impact_radius"},
	item_starforge = {role = "ground", key = "area_of_effect"},

	item_rod_of_atos = {role = "disable", when = "big"},
	item_orchid = {role = "disable", when = "big"},
	item_bloodthorn = {role = "disable", when = "big"},
	item_sheepstick = {role = "disable", when = "big"},
	item_abyssal_blade = {role = "disable", when = "big"},
	item_heavens_halberd = {role = "disable", when = "big"},
	item_skypiercer = {role = "disable", when = "big"},
	item_nullifier = {role = "disable", when = "big"},
	item_diffusal_blade = {role = "disable", when = "big"},
	item_dc_minotaur_horn = {role = "disable", when = "danger"},
	item_cyclone = {role = "disable", when = "hero", dodge = true},
	item_wind_waker = {role = "disable", when = "hero", dodge = true},
	item_harpoon = {role = "pull", when = "big"},

	item_dagon = {role = "nuke"},
	item_dagon_2 = {role = "nuke"},
	item_dagon_3 = {role = "nuke"},
	item_dagon_4 = {role = "nuke"},
	item_dagon_5 = {role = "nuke"},
	item_dc_devils_will = {role = "nuke"},
	item_dc_bandits_arbalest = {role = "nuke"},
	item_ethereal_blade = {role = "nuke", when = "big"},
	item_hand_of_midas = {role = "midas"},

	item_refresher = {role = "refresh"},
	item_refresher_shard = {role = "refresh"},
	item_ex_machina = {role = "refresh"},

	item_mekansm = {role = "heal", when = "team_hurt"},
	item_guardian_greaves = {role = "heal", when = "team_hurt"},
	item_dc_tranquil_boots = {role = "heal", when = "sustain_hp"},
	item_tranquil_boots = {role = "heal", when = "sustain_hp"},
	item_dark_carnival_health_potion = {role = "heal", when = "hurt"},
	item_magic_wand = {role = "heal", when = "wand", charges = 6},
	item_magic_stick = {role = "heal", when = "wand", charges = 4},
	item_holy_locket = {role = "heal", when = "wand", charges = 5},
	item_faerie_fire = {role = "heal", when = "low_hp"},
	item_greater_faerie_fire = {role = "heal", when = "low_hp"},
	item_cheese = {role = "heal", when = "low_hp"},
	item_royale_with_cheese = {role = "heal", when = "low_hp"},
	item_bottle = {role = "heal", when = "hurt", charges = 1, skip_mod = "modifier_bottle_regeneration"},
	item_flask = {role = "heal", when = "ooc_hurt", skip_mod = "modifier_flask_healing"},
	item_clarity = {role = "heal", when = "ooc_mana", skip_mod = "modifier_clarity_potion"},
	item_enchanted_mango = {role = "heal", when = "mana"},
	item_dark_carnival_goblins_greed_bag_of_gold = {role = "heal", when = "always"},
	item_wand_of_the_brine = {role = "self", when = "hurt"},
	item_urn_of_shadows = {role = "heal", when = "hurt", charges = 1, skip_mod = "modifier_item_urn_heal"},
	item_spirit_vessel = {role = "heal", when = "hurt", charges = 1, skip_mod = "modifier_item_spirit_vessel_heal"},
	item_essence_distiller = {role = "heal", when = "hurt", charges = 1},
	item_soul_ring = {role = "heal", when = "soul_mana"},
	item_arcane_boots = {role = "heal", when = "team_mana"},
	item_dark_carnival_mana_potion = {role = "heal", when = "mana"},
}

fight.COMBO_ITEMS = {
	"item_sheepstick", "item_abyssal_blade", "item_rod_of_atos", "item_orchid", "item_bloodthorn",
	"item_heavens_halberd", "item_skypiercer", "item_nullifier", "item_diffusal_blade", "item_dc_minotaur_horn", "item_harpoon",
	"item_dagon_5", "item_dagon_4", "item_dagon_3", "item_dagon_2", "item_dagon",
	"item_dc_devils_will", "item_ethereal_blade", "item_gungir", "item_starforge", "item_shivas_guard",
	"item_crellas_crozier", "item_veil_of_discord", "item_dc_havoc_hammer", "item_dc_ogre_seal_totem", "item_watchers_gaze",
	"item_refresher", "item_refresher_shard", "item_hand_of_midas",
	"item_crimson_guard", "item_pipe", "item_blade_mail", "item_lotus_orb", "item_pavise", "item_glimmer_cape",
	"item_dc_trickster_cloak", "item_disperser", "item_wraith_pact", "item_caduceus", "item_bloodslinger", "item_dc_ofrenda",
	"item_mask_of_madness", "item_armlet", "item_berserkers_sabatons", "item_revenants_brooch", "item_satanic", "item_mjollnir", "item_solar_crest",
	"item_bloodstone", "item_silver_edge", "item_invis_sword", "item_necronomicon", "item_necronomicon_2", "item_necronomicon_3", "item_necronomicon_4",
	"item_ancient_janggo", "item_boots_of_bearing", "item_dc_boots_of_bearing", "item_phase_boots", "item_slippers_of_the_abyss",
	"item_black_king_bar", "item_manta", "item_ghost", "item_dc_force_boots", "item_cyclone", "item_wind_waker",
}

local ROLE_RANK = {heal = 0, blink = 1, toggle = 2, buff = 3, self = 3, disable = 4, pull = 4, ground = 5, aoe = 5, nuke = 6, midas = 7, refresh = 9}

local ITEM_TEXTURE = {
	item_dc_boots_of_bearing = "boots_of_bearing", item_dc_tranquil_boots = "tranquil_boots", item_dc_force_boots = "force_boots",
	item_dc_minotaur_horn = "minotaur_horn", item_dc_havoc_hammer = "havoc_hammer", item_necronomicon_4 = "demonicon",
	item_dc_trickster_cloak = "trickster_cloak", item_dc_ogre_seal_totem = "ogre_seal_totem", item_dc_ofrenda = "ofrenda",
	item_dc_devils_will = "dark_carnival_game_mode/devils_will",
	item_dark_carnival_health_potion = "dark_carnival_game_mode/dark_carnival_health_potion",
	item_dark_carnival_mana_potion = "dark_carnival_game_mode/dark_carnival_mana_potion",
}

function fight.item_icon_path(name)
	return "panorama/images/items/" .. (ITEM_TEXTURE[name] or name:sub(6)) .. "_png.vtex_c"
end

function fight.spell_icon_path(name)
	return "panorama/images/spellicons/" .. name:gsub("_dc$", "") .. "_png.vtex_c"
end

local INVULNERABLE = Enum.ModifierState.MODIFIER_STATE_INVULNERABLE
local UNTARGETABLE = Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE
local OUT_OF_GAME = Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME
local MAGIC_IMMUNE = Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE
local SILENCED = Enum.ModifierState.MODIFIER_STATE_SILENCED
local MUTED = Enum.ModifierState.MODIFIER_STATE_MUTED
local HEXED = Enum.ModifierState.MODIFIER_STATE_HEXED

local function disabled(npc)
	return NPC.IsStunned(npc) or NPC.HasState(npc, HEXED)
end

local seen = {}
local seen_n = 0
local sent, chakram_spot = {}, {}
local largo_mem
local _wc = {}

local function cur_frame()
	return GlobalVars.GetFrameCount()
end

function fight.invalidate_world(entity)
	if entity ~= nil then
		_wc.ef = nil
		if not Entity.IsNPC(entity) then return end
	end
	_wc.wf, _wc.ef, _wc.hf, _wc.pf, _wc.enemy_f = nil, nil, nil, nil, nil
end

function fight.world()
	local f = cur_frame()
	if _wc.wf ~= f or not _wc.w then
		_wc.wf = f
		_wc.w = NPCs.GetAll() or {}
	end
	return _wc.w
end

function fight.entities()
	local f = cur_frame()
	if _wc.ef ~= f or not _wc.e then
		_wc.ef = f
		_wc.e = Entities.GetAll() or {}
	end
	return _wc.e
end

function fight.heroes()
	local f = cur_frame()
	if _wc.hf ~= f or not _wc.h then
		_wc.hf = f
		_wc.h = Heroes.GetAll() or {}
	end
	return _wc.h
end

function fight.physical_items()
	local f = cur_frame()
	if _wc.pf ~= f or not _wc.p then
		_wc.pf = f
		_wc.p = (PhysicalItems and PhysicalItems.GetAll and PhysicalItems.GetAll()) or {}
	end
	return _wc.p
end

local function motion(npc, pos, now_t)
	pos = pos or Entity.GetAbsOrigin(npc)
	local now = now_t or GameRules.GetGameTime()
	local key = Entity.GetIndex(npc)
	local s = seen[key]
	if not s then
		if seen_n > 320 then
			local kept = 0
			for k, v in pairs(seen) do
				if now - v.t > 8.0 then
					seen[k] = nil
				else
					kept = kept + 1
				end
			end
			seen_n = kept
		end
		seen[key] = {x = pos.x, y = pos.y, t = now, vx = 0, vy = 0}
		seen_n = seen_n + 1
		return pos.x, pos.y, 0, 0, pos.z
	end
	local dt = now - s.t
	if dt > 0.05 then
		if dt < 0.6 then
			s.vx = s.vx * 0.4 + (pos.x - s.x) / dt * 0.6
			s.vy = s.vy * 0.4 + (pos.y - s.y) / dt * 0.6
		else
			s.vx, s.vy = 0, 0
		end
		s.x, s.y, s.t = pos.x, pos.y, now
	end
	return pos.x, pos.y, s.vx, s.vy, pos.z
end

function fight.forget()
	seen, seen_n = {}, 0
	fight.invalidate_world()
	fight._ecache = nil
	fight._sinfo = nil
	fight._ispec = nil
	fight._skip_cache = nil
	fight._hspells = nil
	fight._combo_order = nil
	sent, chakram_spot = {}, {}
	if largo_mem then largo_mem.in_fight_until, largo_mem.last_hit_fx_t = nil, 0 end
	if fight._reset_brains then fight._reset_brains() end
end

function fight.hittable(npc)
	return Entity.IsAlive(npc) and not Entity.IsDormant(npc) and not NPC.IsWaitingToSpawn(npc)
		and not NPC.HasState(npc, INVULNERABLE) and not NPC.HasState(npc, UNTARGETABLE) and not NPC.HasState(npc, OUT_OF_GAME)
end

fight.brawl = false

local PRIO_DESTROY_SPECS = {
	{"ice_spire", 1400, true},
	{"homing_missile", 1390, true},
	{"nether_ward", 1380, true},
	{"tidehunter_anchor", 1370, true},
	{"weak_man_tonic_vessel", 1360, false},
	{"boss_aghanim_crystal", 1350, true},
	{"undying_clown_tombstone", 1340, true},
	{"broodmother_egg", 1280, false},
	{"plague_ward", 1260, false},
	{"jester_jack_in_the_box", 1220, false},
	{"warcry_orbit_shield", 1180, true},
	{"zealot_mound", 1150, false},
}

local function match_prio_destroy(lname)
	for i = 1, #PRIO_DESTROY_SPECS do
		local sp = PRIO_DESTROY_SPECS[i]
		if lname:find(sp[1], 1, true) then return sp[2], sp[3] end
	end
	return nil, false
end

function fight.enemies(hero, center, radius)
	local f = cur_frame()
	local cx, cy = center.x, center.y
	local all = _wc.enemy_all
	if _wc.enemy_f ~= f or _wc.enemy_hero ~= hero or _wc.enemy_brawl ~= fight.brawl or not all then
		all = {}
		local team = Entity.GetTeamNum(hero)
		local brawl = fight.brawl
		local now_t = GameRules.GetGameTime()
		local world = fight.world()
		for i = 1, #world do
			local npc = world[i]
			if npc ~= hero then
				local nteam = Entity.GetTeamNum(npc)
				local is_foe = nteam ~= team
				local is_hero = false
				if not is_foe and brawl then
					is_hero = NPC.IsHero(npc)
					if is_hero and not NPC.IsIllusion(npc) then is_foe = true end
				end
				if is_foe and fight.hittable(npc) then
					local name = NPC.GetUnitName(npc)
					if name ~= "npc_dota_thinker" and name ~= "npc_dota_crate" and name ~= "npc_dota_vase"
						and name ~= "npc_dota_cogliacci_impalement_dagger" and name ~= "npc_dota_cogliacci_bounce_ball" then
						local x, y, vx, vy, oz = motion(npc, nil, now_t)
						if not is_hero then is_hero = NPC.IsHero(npc) end
						local prio_d, atk_only
						if not brawl then prio_d, atk_only = match_prio_destroy(name:lower()) end
						atk_only = atk_only == true
						local big = not prio_d and (is_hero or NPC.IsBoss(npc) or NPC.IsAncient(npc) or name:find("_automaton$") ~= nil
							or name:find("cogliacci", 1, true) ~= nil)
						local hp, max = Entity.GetHealth(npc), math.max(1, Entity.GetMaxHealth(npc))
						local weight = is_hero and 4 or big and 3 or (prio_d and not atk_only and 2.6 or 1)
						weight = weight + (1 - hp / max) * 0.5
						all[#all + 1] = {npc = npc, name = name, x = x, y = y, z = oz, vx = vx, vy = vy, hero = is_hero, big = big, hp = hp,
							weight = weight, hull = NPC.GetHullRadius(npc) or 24, immune = NPC.HasState(npc, MAGIC_IMMUNE) or atk_only,
							visible = NPC.IsVisible(npc), prio_destroy = prio_d, attack_only = atk_only}
					end
				end
			end
		end
		_wc.enemy_f, _wc.enemy_hero, _wc.enemy_brawl, _wc.enemy_all = f, hero, brawl, all
	end
	local out = {}
	local r2 = radius * radius
	for i = 1, #all do
		local u = all[i]
		local ux, uy = u.x - cx, u.y - cy
		if ux * ux + uy * uy <= r2 then out[#out + 1] = u end
	end
	return out
end

local function origin(hero)
	local p = Entity.GetAbsOrigin(hero)
	return p.x, p.y
end

local function dist(ax, ay, bx, by)
	local dx, dy = ax - bx, ay - by
	return math.sqrt(dx * dx + dy * dy)
end

local RADIUS_KEYS = {"radius", "aoe_radius", "area_of_effect", "impact_radius", "blast_radius", "explosion_radius",
	"damage_radius", "active_radius", "debuff_radius", "light_strike_array_aoe", "hit_radius", "trap_radius",
	"whirling_radius", "starfall_radius", "shock_radius", "torrent_radius", "slow_radius", "burn_radius", "aoe", "radius_tooltip",
	"leap_radius", "freezing_field_radius", "freezing_field_aoe", "freezing_field_damage_radius", "freezing_field_radius_slows"}
local WIDTH_KEYS = {"width", "end_radius", "collision_radius", "start_radius", "arrow_width", "wave_width", "dragon_slave_width_end",
	"spear_width", "blast_width_end", "ghostship_width", "radius_end", "width_end", "hook_width"}
local LENGTH_KEYS = {"distance", "length", "range", "dash_range", "arrow_range", "dragon_slave_distance", "spear_range",
	"travel_distance", "ghostship_distance", "blast_range", "max_distance"}
local SPEED_KEYS = {"speed", "projectile_speed", "arrow_speed", "wave_speed", "dragon_slave_speed", "spear_speed", "travel_speed"}

local SKIP = {"_stop$", "_release$", "_end$", "_cancel$", "^kunkka_return", "return_chakram", "^invoker_quas", "^invoker_wex",
	"^invoker_exort", "^invoker_invoke", "ghost_walk", "^mirana_invis", "switch_weapons", "timber_chain", "minefield_sign",
	"companion_run", "crystal_clone", "^hoodwink_sharpshooter", "switch_stance", "^mirana_leap", "^dark_carnival_respawn$",
	"keeper_of_the_light_recall", "largo_song", "amphibian_rhapsody", "bullbelly", "hotfeet", "island_elixir", "good_vibrations"}
local SAVES = {shallow_grave = true, false_promise = true}

function fight.skipped(name)
	local cache = fight._skip_cache
	if not cache then cache = {}; fight._skip_cache = cache end
	local hit = cache[name]
	if hit ~= nil then return hit end
	local base = name:gsub("_dc$", "")
	for _, pattern in ipairs(SKIP) do
		if base:find(pattern) then
			cache[name] = true
			return true
		end
	end
	cache[name] = false
	return false
end

local function is_save(name)
	local base = name:gsub("_dc$", "")
	for key in pairs(SAVES) do
		if base:find(key, 1, true) then return true end
	end
	return false
end

local B_HIDDEN, B_PASSIVE, B_NO_TARGET, B_UNIT, B_POINT, B_AOE = 1, 2, 4, 8, 16, 32
local B_TOGGLE, B_DIRECTIONAL, B_ATTACK = 512, 1024, 131072
local TEAM_ENEMY_BIT = 2

local function has(flags, bit)
	return flags % (bit * 2) >= bit
end

local function special(ability, keys)
	local level = math.max(1, Ability.GetLevel(ability))
	for _, key in ipairs(keys) do
		local v = Ability.GetLevelSpecialValueFor(ability, key, level)
		if v and v > 0 then return v end
	end
	return 0
end

function fight.spell_info(ability)
	local flags = Ability.GetBehavior(ability, false) or Ability.GetBehavior(ability) or 0
	local idx = Entity.GetIndex(ability)
	local lvl = Ability.GetLevel(ability) or 0
	local now_c = os.clock()
	local sc = fight._sinfo
	if sc then
		local hit = sc[idx]
		if hit and hit.lvl == lvl and hit.flags == flags and now_c < hit.until_t then
			return hit.info or nil
		end
	else
		sc = {}
		fight._sinfo = sc
	end
	local ability_name = (Ability.GetName(ability) or ""):lower()
	local has_active = has(flags, B_NO_TARGET) or has(flags, B_POINT) or has(flags, B_UNIT) or has(flags, B_TOGGLE)
	if (has(flags, B_PASSIVE) or has(flags, B_ATTACK)) and not has_active then
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = false}
		return nil
	end
	local info = {
		radius = special(ability, RADIUS_KEYS),
		width = 0, length = 0,
		speed = special(ability, SPEED_KEYS),
		delay = Ability.GetCastPoint(ability, false) or Ability.GetCastPoint(ability, true) or 0,
		range = Ability.GetCastRange(ability) or 0,
	}
	if ability_name:find("counter_helix", 1, true) and info.radius <= 0 then
		info.radius = 275
	end
	local is_self_transform_ult = ability_name:find("spirit_form", 1, true)
		or ability_name:find("ursa_enrage", 1, true)
		or ability_name:find("gods_strength", 1, true)
		or ability_name:find("chemical_rage", 1, true)
		or ability_name:find("howling_mass", 1, true)
		or ability_name:find("battle_trance", 1, true)
		or ability_name:find("stone_gaze", 1, true)
		or ability_name:find("flak_cannon", 1, true)
	if is_self_transform_ult and has(flags, B_NO_TARGET) then
		info.kind = "buff"
		info.range = ability_name:find("spirit_form", 1, true) and 1150 or 750
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = info}
		return info
	end
	if ability_name:find("chakra_magic", 1, true) then
		info.kind = "chakra"
		if info.range <= 0 then info.range = 900 end
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = info}
		return info
	elseif ability_name:find("illuminate", 1, true) and not ability_name:find("_end$", 1) then
		info.kind = "line"
		info.width = math.max(info.width, 375)
		info.length = math.max(info.length, info.range, 1550)
		info.speed = math.max(info.speed, 900)
		info.delay = math.max(info.delay, 0.75)
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = info}
		return info
	elseif ability_name:find("blinding_light", 1, true) then
		info.kind = "ground"
		info.radius = math.max(info.radius, 600)
		if info.range <= 0 then info.range = 600 end
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = info}
		return info
	elseif ability_name:find("will_o_wisp", 1, true) then
		info.kind = "ground"
		info.radius = math.max(info.radius, 650)
		if info.range <= 0 then info.range = 900 end
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = info}
		return info
	elseif ability_name == "bex_shriek" or ability_name == "bex_shriek_dc" then
		if has(flags, B_NO_TARGET) and not has(flags, B_POINT) then
			info.kind = "around"
			info.radius = math.max(info.radius, 550)
		else
			info.kind = "line"
			info.width = math.max(info.width, 280)
			info.length = math.max(info.length, info.range, 800)
		end
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = info}
		return info
	elseif ability_name:find("fates_edict", 1, true) then
		info.kind = "edict"
		if info.range <= 0 then info.range = 850 end
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = info}
		return info
	elseif ability_name:find("purifying_flames", 1, true) then
		info.kind = "flames"
		if info.range <= 0 then info.range = 850 end
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = info}
		return info
	end
	if info.radius <= 0 and Ability.IsUltimate(ability) then
		info.radius = 750
		log("ult radius fallback:", ability_name, "=> 750")
	end
	local enemy_unit = has(flags, B_UNIT) and has(Ability.GetTargetTeam(ability) or 0, TEAM_ENEMY_BIT)
	if ability_name:find("ion_shell", 1, true) or ability_name:find("bristling_shield", 1, true)
		or ability_name:find("eldritch_grasp", 1, true) then
		info.kind = "shell"
		info.shell_cd = ability_name:find("eldritch_grasp", 1, true) and 9 or 18
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = info}
		return info
	end
	if is_save(ability_name) then
		info.kind = "save"
	elseif has(flags, B_TOGGLE) then
		info.kind = "toggle"
	elseif enemy_unit and has(flags, B_POINT) then
		info.width = special(ability, WIDTH_KEYS)
		if info.width > 0 or (info.speed > 0 and info.radius > 0 and info.radius <= 200) then
			info.kind = "line"
			info.width = math.max(info.width, info.radius * 2)
			info.length = math.max(special(ability, LENGTH_KEYS), info.range)
		elseif info.radius > 0 then
			info.kind = "ground"
		else
			info.kind = "unit"
		end
	elseif enemy_unit then
		info.kind = "unit"
	elseif has(flags, B_UNIT) and not has(flags, B_POINT) then
		info.kind = "self"
	elseif has(flags, B_POINT) then
		info.width = special(ability, WIDTH_KEYS)
		local projectile = info.speed > 0 and info.radius > 0 and info.radius <= 200
		if projectile then info.width = math.max(info.width, info.radius * 2) end
		if has(flags, B_DIRECTIONAL) or projectile or (info.width > 0 and not has(flags, B_AOE)) then
			info.kind = "line"
			info.length = math.max(special(ability, LENGTH_KEYS), info.range)
			if info.width <= 0 then info.width = 150 end
		else
			info.kind = "ground"
		end
	elseif has(flags, B_NO_TARGET) then
		info.kind = info.radius > 0 and "around" or "buff"
	else
		sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = false}
		return nil
	end
	sc[idx] = {lvl = lvl, flags = flags, until_t = now_c + 0.45, info = info}
	return info
end

local function lead(u, fx, fy, delay, speed)
	local t = delay
	if speed and speed > 0 then t = t + dist(fx, fy, u.x, u.y) / speed end
	t = math.min(t, 1.2)
	return u.x + u.vx * t, u.y + u.vy * t
end

local function circle_score(units, cx, cy, radius, delay)
	local score, hits = 0, 0
	local t_lead = delay and (delay > 1.2 and 1.2 or delay) or 0
	for i = 1, #units do
		local u = units[i]
		local px = u.x + u.vx * t_lead
		local py = u.y + u.vy * t_lead
		local dx, dy = px - cx, py - cy
		local lim = radius + u.hull * 0.5
		if dx * dx + dy * dy <= lim * lim then
			score, hits = score + u.weight, hits + 1
		end
	end
	return score, hits
end

function fight.best_circle(hx, hy, units, radius, range, delay, focus)
	local n_all = #units
	if n_all == 0 then return nil, nil, -1, 0 end
	local t_lead = delay and (delay > 1.2 and 1.2 or delay) or 0
	local reach_lim = range + radius + 64
	local reach_lim2 = reach_lim * reach_lim
	local pxs, pys, ws, lim2s = {}, {}, {}, {}
	local m = 0
	for i = 1, n_all do
		local u = units[i]
		local px = u.x + u.vx * t_lead
		local py = u.y + u.vy * t_lead
		local dx, dy = px - hx, py - hy
		if not u.attack_only and dx * dx + dy * dy <= reach_lim2 then
			m = m + 1
			pxs[m], pys[m], ws[m] = px, py, u.weight
			local lim = radius + u.hull * 0.5
			lim2s[m] = lim * lim
		end
	end
	if m == 0 then return nil, nil, -1, 0 end

	local cxs, cys = {}, {}
	local nc = 0
	local step = math.max(36, math.floor(radius * 0.22))
	local seen_c = {}
	local function add_cand(x, y)
		local k = math.floor(x / step) * 65536 + math.floor(y / step)
		if seen_c[k] then return end
		seen_c[k] = true
		nc = nc + 1
		cxs[nc], cys[nc] = x, y
	end

	local r2_pair = (radius * 2) * (radius * 2)
	if m <= 18 then
		for i = 1, m do
			local ax, ay = pxs[i], pys[i]
			add_cand(ax, ay)
			local sx, sy, cnt = 0, 0, 0
			for j = 1, m do
				local bx, by = pxs[j], pys[j]
				local dx, dy = ax - bx, ay - by
				if dx * dx + dy * dy <= r2_pair then
					sx, sy, cnt = sx + bx, sy + by, cnt + 1
					if j > i then add_cand((ax + bx) * 0.5, (ay + by) * 0.5) end
				end
			end
			if cnt > 1 then add_cand(sx / cnt, sy / cnt) end
		end
	else
		local cell = math.max(96, math.floor(radius * 0.55))
		local bmap = {}
		local bxs, bys, bws = {}, {}, {}
		local nb = 0
		for i = 1, m do
			local ax, ay, aw = pxs[i], pys[i], ws[i]
			local bk = math.floor(ax / cell) * 65536 + math.floor(ay / cell)
			local bi = bmap[bk]
			if not bi then
				nb = nb + 1
				bmap[bk] = nb
				bxs[nb], bys[nb], bws[nb] = ax * aw, ay * aw, aw
			else
				bxs[bi], bys[bi], bws[bi] = bxs[bi] + ax * aw, bys[bi] + ay * aw, bws[bi] + aw
			end
			if aw >= 2.5 then add_cand(ax, ay) end
		end
		for i = 1, nb do
			local inv = 1 / bws[i]
			bxs[i], bys[i] = bxs[i] * inv, bys[i] * inv
		end
		for i = 1, nb do
			local ax, ay = bxs[i], bys[i]
			add_cand(ax, ay)
			local sx, sy, sw = 0, 0, 0
			for j = 1, nb do
				local bx, by = bxs[j], bys[j]
				local dx, dy = ax - bx, ay - by
				if dx * dx + dy * dy <= r2_pair then
					local bw = bws[j]
					sx, sy, sw = sx + bx * bw, sy + by * bw, sw + bw
					if j > i then add_cand((ax + bx) * 0.5, (ay + by) * 0.5) end
				end
			end
			if sw > bws[i] then add_cand(sx / sw, sy / sw) end
		end
		if focus then add_cand(focus.x + focus.vx * t_lead, focus.y + focus.vy * t_lead) end
	end

	local best, bx, by, bhits = -1, nil, nil, 0
	local range2 = range * range
	local fr2 = radius * radius
	local fmul = focus and (focus.hero and 0.55 or (focus.big and 0.78 or 0.94)) or 1
	local fx, fy = focus and (focus.x + (focus.vx or 0) * t_lead) or 0, focus and (focus.y + (focus.vy or 0) * t_lead) or 0
	for k = 1, nc do
		local cx, cy = cxs[k], cys[k]
		local hdx, hdy = cx - hx, cy - hy
		local d2 = hdx * hdx + hdy * hdy
		local d = math.sqrt(d2)
		if d2 > range2 and d > 0 then
			local inv = range / d
			cx, cy = hx + hdx * inv, hy + hdy * inv
		end
		local score, hits = 0, 0
		for i = 1, m do
			local dx, dy = pxs[i] - cx, pys[i] - cy
			if dx * dx + dy * dy <= lim2s[i] then
				score, hits = score + ws[i], hits + 1
			end
		end
		if focus then
			local fdx, fdy = fx - cx, fy - cy
			if fdx * fdx + fdy * fdy > fr2 then
				score = score * fmul
			end
		end
		score = score - d * 0.0001
		if score > best then best, bx, by, bhits = score, cx, cy, hits end
	end
	return bx, by, best, bhits
end

function fight.best_line(hx, hy, units, width, length, speed, delay, focus)
	local n_all = #units
	if n_all == 0 then return nil, nil, -1, 0 end
	local half_w = width * 0.5
	local max_u_r = length + half_w + 120
	local max_u_r2 = max_u_r * max_u_r
	local has_spd = speed and speed > 0
	local base_d = delay or 0
	local pxs, pys, ws, hws, is_f = {}, {}, {}, {}, {}
	local m = 0
	for i = 1, n_all do
		local u = units[i]
		local ux, uy = u.x - hx, u.y - hy
		local d2 = ux * ux + uy * uy
		if d2 <= max_u_r2 and not u.attack_only then
			local t = base_d
			if has_spd then t = t + math.sqrt(d2) / speed end
			if t > 1.2 then t = 1.2 end
			m = m + 1
			pxs[m] = u.x + u.vx * t
			pys[m] = u.y + u.vy * t
			ws[m] = u.weight
			hws[m] = half_w + u.hull * 0.5
			is_f[m] = (focus ~= nil and u.npc == focus.npc)
		end
	end
	if m == 0 then return nil, nil, -1, 0 end

	local best, tx, ty, bhits = -1, nil, nil, 0
	local aim_max = length + 100
	local fmul = focus and (focus.hero and 0.78 or (focus.big and 0.88 or 0.95)) or 1
	local seen_bin = {}
	for i = 1, m do
		local ax, ay = pxs[i], pys[i]
		local rdx, rdy = ax - hx, ay - hy
		local d = math.sqrt(rdx * rdx + rdy * rdy)
		if d > 1 and d <= aim_max then
			local bin = math.floor(math.atan(rdy, rdx) * 16)
			if is_f[i] or not seen_bin[bin] then
				seen_bin[bin] = true
				local dx, dy = rdx / d, rdy / d
				local score, hits, hit_focus = 0, 0, false
				for j = 1, m do
					local rx, ry = pxs[j] - hx, pys[j] - hy
					local along = rx * dx + ry * dy
					if along >= 0 and along <= length then
						local side = rx * dy - ry * dx
						if side < 0 then side = -side end
						if side <= hws[j] then
							score, hits = score + ws[j], hits + 1
							if is_f[j] then hit_focus = true end
						end
					end
				end
				if focus and not hit_focus then
					score = score * fmul
				end
				if score > best then best, tx, ty, bhits = score, ax, ay, hits end
			end
		end
	end
	return tx, ty, best, bhits
end

function fight.nearest(x, y, units)
	local best2, pick = math.huge, nil
	for i = 1, #units do
		local u = units[i]
		local dx, dy = x - u.x, y - u.y
		local d2 = dx * dx + dy * dy
		if d2 < best2 then best2, pick = d2, u end
	end
	return pick
end

function fight.best_unit(hx, hy, units, range, radius, focus, magic)
	local reach = range + 150
	local reach2 = reach * reach
	if focus and focus.visible ~= false and not focus.attack_only and not (magic and focus.immune) then
		local fdx, fdy = hx - focus.x, hy - focus.y
		if fdx * fdx + fdy * fdy <= reach2 then return focus end
	end
	local best, pick = -1, nil
	local has_rad = radius and radius > 0
	for i = 1, #units do
		local u = units[i]
		if not (magic and u.immune) and not u.attack_only and u.visible ~= false then
			local dx, dy = hx - u.x, hy - u.y
			local d2 = dx * dx + dy * dy
			local d = math.sqrt(d2)
			local score = has_rad and circle_score(units, u.x, u.y, radius, 0) or u.weight
			if d2 > reach2 then score = score * 0.3 end
			if score - d * 0.0002 > best then
				if disabled(u.npc) then score = score * 0.7 end
				score = score - d * 0.0002
				if score > best then best, pick = score, u end
			end
		end
	end
	return pick
end


function fight.context(hero, units, focus, tag, push)
	local big, heroes = false, 0
	for _, u in ipairs(units) do
		if u.big then big = true end
		if u.hero then heroes = heroes + 1 end
	end
	if #units >= 4 then big = true end
	return {
		hero = hero, player = Players.GetLocal(), units = units, focus = focus, big = big, heroes = heroes,
		hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero)),
		mana = NPC.GetMana(hero) / math.max(1, NPC.GetMaxMana(hero)),
		tag = tag, push = push == true, min_hits = 2,
	}
end


local function mark(ability)
	local idx, t = Entity.GetIndex(ability), GameRules.GetGameTime()
	local last = sent[idx]
	if last and t >= last and t - last < 1.2 and (Ability.GetCooldown(ability) or 0) <= 0 and (Ability.GetCooldownLength(ability) or 0) > 1.2 then
		fight.ab_block = fight.ab_block or {}
		fight.ab_block[idx] = t + 3
	end
	sent[idx] = t
	fight.last_cast_nm = Ability.GetName(ability)
	fight.last_cast_at = t
end

local SINGLE_OK = {"plague_ward", "land_mines", "sticky_bomb", "the_calling", "frogstomp", "shrapnel", "ion_shell", "counter_helix"}

local function single_ok_spell(ability)
	local name = Ability.GetName(ability) or ""
	for _, kw in ipairs(SINGLE_OK) do
		if name:find(kw, 1, true) then return true end
	end
	return false
end

local function ready(hero, ability)
	if not ability or Ability.GetLevel(ability) <= 0 or Ability.IsHidden(ability) then return false end
	local idx = Entity.GetIndex(ability)
	local last = sent[idx]
	if last then
		local dt = GameRules.GetGameTime() - last
		if dt < 0 then
			sent[idx] = nil
		elseif dt < 0.32 + (Ability.GetCastPoint(ability, true) or 0) then
			return false
		end
	end
	return Ability.IsCastable(ability, NPC.GetMana(hero))
end

local CHAKRAMS = {{"shredder_chakram", "shredder_return_chakram"}, {"shredder_chakram_2", "shredder_return_chakram_2"}}

function fight.note_blink(hero, x, y)
	fight.last_blink = {hero = hero, x = x, y = y, at = GameRules.GetGameTime()}
end

local function cast_point(ability, x, y, ctx)
	Ability.CastPosition(ability, Vector(x, y, Entity.GetAbsOrigin(ctx.hero).z), false, ctx.push == true, true, ctx.tag)
	mark(ability)
	local name = Ability.GetName(ability)
	if name:find("^shredder_chakram") then
		chakram_spot[name] = Vector(x, y, Entity.GetAbsOrigin(ctx.hero).z)
		if fight._ch_empty then fight._ch_empty[name] = nil end
	end
	return true
end

local function attack_damage(hero)
	return (NPC.GetMinDamage(hero) or 0) + (NPC.GetBonusDamage(hero) or 0)
end

local SUMMON_KEYS = {"tempest_double", "phantasm", "summon", "golem", "serpent_ward", "exorcism",
	"call_of_the_wild", "spirit_bear", "broodmother_spider", "familiar", "hound", "warlock_golem", "clone",
	"forge_spirit"}
local function clone_spell(ability)
	local n = ability and (Ability.GetName(ability) or ""):lower() or ""
	for _, k in ipairs(SUMMON_KEYS) do
		if n:find(k, 1, true) then return true end
	end
	return false
end

local function hp_in(units, hits_of, hero)
	local total = 0
	for _, u in ipairs(units) do
		if hits_of(u) then total = total + (u.big and math.huge or u.hp) end
	end
	return total - attack_damage(hero) * 1.2
end

DC_COMBAT = {careful = function() return false end}

local function precious(ability)
	if clone_spell(ability) then return false end
	if Ability.IsUltimate(ability) then return true end
	return (Ability.GetCooldownLength(ability) or 0) >= 30
end

local function precious_ok(ctx)
	local careful = DC_COMBAT.careful() == true
	local heavy = 0
	for _, u in ipairs(ctx.units or {}) do
		if u.big or u.hero then return true end
		if (u.hits_to_kill or 99) > (careful and 2.6 or 2.0) then heavy = heavy + 1 end
	end
	return heavy >= (careful and 6 or 3) or (not careful and #(ctx.units or {}) >= 5)
end

local function worth(score, hits, ctx, ability)
	if ability and clone_spell(ability) then return #ctx.units >= 1 end
	if hits <= 0 then return false end
	if ability and precious(ability) then
		if not precious_ok(ctx) then return false end
		local careful = DC_COMBAT.careful() == true
		if hits == 1 then
			return score >= 3.0
		end
		if hits == 2 then
			return score >= 3.5
		end
		return hits >= (careful and 4 or 3)
	end
	local cd = (ability and Ability.GetCooldownLength(ability)) or 0
	if cd > 14 then
		return hits >= 2 or score >= 2.8
	end
	if score >= 3 then return true end
	if hits >= ctx.min_hits then return true end
	if ability and not Ability.IsUltimate(ability) then
		if single_ok_spell(ability) and (ctx.mana >= 0.18 or (Ability.GetManaCost(ability) or 0) <= 0) then return true end
		if cd <= 14 and (ctx.mana >= 0.35 or (ctx.kiting and ctx.mana >= 0.25)) and score >= 1 then
			return true
		end
	end
	return false
end


local function leaves_ult_mana(hero, ability, ctx)
	if not ctx.big then return true end
	for i = 0, 15 do
		local ult = NPC.GetAbilityByIndex(hero, i)
		if ult and ult ~= ability and (not Entity.IsAbility or (pcall(Entity.IsAbility, ult) and Entity.IsAbility(ult)))
			and Ability.IsUltimate(ult) and Ability.GetLevel(ult) > 0 and Ability.GetCooldown(ult) < 3 and not Ability.IsHidden(ult)
			and select(2, pcall(Config.ReadInt, "dc_standalone_combo", "spell:" .. (Ability.GetName(ult) or ""), 1)) ~= 0 then
			if NPC.GetMana(hero) - (Ability.GetManaCost(ability) or 0) < (Ability.GetManaCost(ult) or 0) then return false end
		end
	end
	return true
end

local function fighting_range(ctx)
	return NPC.GetAttackRange(ctx.hero) + NPC.GetAttackRangeBonus(ctx.hero) + 250
end

local function spell_worth(ability, ctx, score, burn)
	if clone_spell(ability) then return true end
	if precious(ability) and not precious_ok(ctx) then return false end
	if burn <= 0 then return false end
	return leaves_ult_mana(ctx.hero, ability, ctx)
end

local function ally_stats(ctx)
	if ctx._ally_done then return ctx._ally_hp, ctx._ally_mana, ctx._ally_unit end
	ctx._ally_done = true
	local hero = ctx.hero
	local hx, hy = origin(hero)
	local min_hp, min_mp, hurt_u = 1, 1, nil
	local team = Entity.GetTeamNum(hero)
	local near = Heroes.InRadius(Vector(hx, hy, 0), 1150, team, Enum.TeamType.TEAM_FRIEND, true, true)
	for _, u in ipairs(near or {}) do
		if u ~= hero and Entity.IsAlive(u) and not NPC.IsIllusion(u) then
			local uhp = Entity.GetHealth(u) / math.max(1, Entity.GetMaxHealth(u))
			if uhp < min_hp then min_hp, hurt_u = uhp, u end
			local mxm = NPC.GetMaxMana(u)
			if mxm and mxm > 0 then
				local ump = NPC.GetMana(u) / mxm
				if ump < min_mp then min_mp = ump end
			end
		end
	end
	ctx._ally_hp, ctx._ally_mana, ctx._ally_unit = min_hp, min_mp, hurt_u
	return min_hp, min_mp, hurt_u
end

local shell_mem = {self_at = -99, ally = {}, last_seen = 0}

function fight.cast_spell(ability, ctx)
	local hero = ctx.hero
	if not ready(hero, ability) or NPC.HasState(hero, SILENCED) or #ctx.units == 0 then return false end
	local info = fight.spell_info(ability)
	if not info and Ability.IsUltimate(ability) then
		local b = (Ability.GetBehavior and (Ability.GetBehavior(ability, true) or Ability.GetBehavior(ability, false))) or 0
		local team = (Ability.GetTargetTeam and Ability.GetTargetTeam(ability)) or 0
		local base = {radius = 300, width = 0, length = 0, speed = 0,
			delay = (Ability.GetCastPoint and Ability.GetCastPoint(ability, false)) or 0,
			range = (Ability.GetCastRange and Ability.GetCastRange(ability)) or 0}
		if has(b, B_UNIT) then
			base.kind = has(team, TEAM_ENEMY_BIT) and "unit" or "self"
		elseif has(b, B_NO_TARGET) then
			base.kind = "around"
		elseif has(b, B_POINT) then
			base.kind = "ground"
		end
		if base.kind then
			log("ult fallback:", Ability.GetName(ability), "=>", base.kind)
			info = base
		end
	end
	if not info then return false end
	local keep_nm = Ability.GetName(ability) or ""
	if (keep_nm:find("ursa_enrage", 1, true) or keep_nm:find("battle_trance", 1, true)) and ctx.hp >= 0.54 and not ctx.big then return false end
	if ctx.max_cast_point and (info.delay or 0) > ctx.max_cast_point then return false end
	local hx, hy = origin(hero)
	local range = info.range + NPC.GetCastRangeBonus(hero)
	local units = ctx.units

	if info.kind == "save" then
		local near = fight.nearest(hx, hy, units)
		if ctx.hp <= 0.30 and near and dist(hx, hy, near.x, near.y) <= 950 then
			Ability.CastTarget(ability, hero, false, ctx.push == true, true, ctx.tag)
			mark(ability)
			return true
		end
		local ahp, _, au = ally_stats(ctx)
		if au and ahp <= 0.28 then
			local ap = Entity.GetAbsOrigin(au)
			if range <= 0 or dist(hx, hy, ap.x, ap.y) <= range + 80 then
				Ability.CastTarget(ability, au, false, ctx.push == true, true, ctx.tag)
				mark(ability)
				return true
			end
		end
		return false
	elseif info.kind == "chakra" then
		local self_need = ctx.mana < 0.78
		if not self_need then
			for i = 0, 5 do
				local oab = NPC.GetAbilityByIndex(hero, i)
				if oab and oab ~= ability and Ability.GetLevel(oab) > 0 and not Ability.IsHidden(oab) then
					local ocd = Ability.GetCooldown(oab) or 0
					if ocd > 1.5 and not Ability.IsUltimate(oab) then self_need = true; break end
				end
			end
		end
		local tgt = self_need and hero or nil
		if not tgt then
			local team = Entity.GetTeamNum(hero)
			local ok_r, allies = pcall(Heroes.InRadius, Vector(hx, hy, 0), math.max(range, 900) + 60, team, Enum.TeamType.TEAM_FRIEND, true, true)
			local best_mp = 0.55
			if ok_r and type(allies) == "table" then
				for _, a in ipairs(allies) do
					if a ~= hero and Entity.IsAlive(a) and not NPC.IsIllusion(a) then
						local mx = NPC.GetMaxMana(a) or 0
						if mx > 0 then
							local mp = (NPC.GetMana(a) or 0) / mx
							if mp < best_mp then best_mp, tgt = mp, a end
						end
					end
				end
			end
		end
		if not tgt then return false end
		Ability.CastTarget(ability, tgt, false, ctx.push == true, true, ctx.tag)
		mark(ability)
		return true
	elseif info.kind == "edict" then
		local u = fight.best_unit(hx, hy, units, math.max(range, 850), 0, ctx.focus, true)
		if not u or not (u.big or u.hero or u.hp > 600) then return false end
		Ability.CastTarget(ability, u.npc, false, ctx.push == true, true, ctx.tag)
		mark(ability)
		return true
	elseif info.kind == "flames" then
		local team = Entity.GetTeamNum(hero)
		local ok_r, allies = pcall(Heroes.InRadius, Vector(hx, hy, 0), math.max(range, 850) + 60, team, Enum.TeamType.TEAM_FRIEND, true, true)
		local heal_t, heal_p = nil, 0.45
		if ok_r and type(allies) == "table" then
			for _, a in ipairs(allies) do
				if Entity.IsAlive(a) and not NPC.IsIllusion(a) then
					local ahp = Entity.GetHealth(a) / math.max(1, Entity.GetMaxHealth(a))
					if NPC.HasModifier(a, "modifier_oracle_false_promise") or NPC.HasModifier(a, "modifier_oracle_false_promise_timer") then
						heal_t = a; break
					elseif ahp < heal_p then
						heal_p, heal_t = ahp, a
					end
				end
			end
		end
		if heal_t then
			Ability.CastTarget(ability, heal_t, false, ctx.push == true, true, ctx.tag)
			mark(ability)
			return true
		end
		local u = fight.best_unit(hx, hy, units, math.max(range, 850), 0, ctx.focus, true)
		if not u then return false end
		Ability.CastTarget(ability, u.npc, false, ctx.push == true, true, ctx.tag)
		mark(ability)
		return true
	elseif info.kind == "shell" then
		local t = GameRules.GetGameTime()
		if (shell_mem.last_seen or 0) > t + 30 then shell_mem.self_at, shell_mem.ally = -99, {} end
		shell_mem.last_seen = t
		local shell_cd = info.shell_cd or 18
		local function enemies_around(px, py)
			local n = 0
			for _, u in ipairs(units) do
				if dist(px, py, u.x, u.y) <= 340 then n = n + 1 end
			end
			return n
		end
		local best, best_n = nil, -1
		if (t - (shell_mem.self_at or -99)) >= shell_cd then
			best, best_n = hero, enemies_around(hx, hy)
		end
		local team = Entity.GetTeamNum(hero)
		local ok_r, allies = pcall(Heroes.InRadius, Vector(hx, hy, 0), math.max(range, 820), team, Enum.TeamType.TEAM_FRIEND, true, true)
		if ok_r and type(allies) == "table" then
			for _, a in ipairs(allies) do
				if a ~= hero and Entity.IsAlive(a) and not NPC.IsIllusion(a) then
					local ai = Entity.GetIndex(a)
					if (t - (shell_mem.ally[ai] or -99)) >= shell_cd then
						local ap = Entity.GetAbsOrigin(a)
						local n = enemies_around(ap.x, ap.y)
						if n > best_n then best, best_n = a, n end
					end
				end
			end
		end
		if not best or (shell_cd <= 10 and best_n <= 0 and not ctx.big) then return false end
		Ability.CastTarget(ability, best, false, ctx.push == true, true, ctx.tag)
		mark(ability)
		if best == hero then
			shell_mem.self_at = t
		else
			shell_mem.ally[Entity.GetIndex(best)] = t
			for k, v in pairs(shell_mem.ally) do if t - v > 30 then shell_mem.ally[k] = nil end end
		end
		return true
	elseif info.kind == "toggle" then
		if Ability.GetToggleState(ability) then return false end
		Ability.Toggle(ability, false, ctx.push == true, true, ctx.tag)
		mark(ability)
		return true
	elseif info.kind == "buff" or info.kind == "self" then
		local near = fight.nearest(hx, hy, units)
		local reach = math.max(fighting_range(ctx), range, (ctx.kiting or ctx.caster) and 920 or 650)
		if not near or dist(hx, hy, near.x, near.y) > reach then return false end
		local burn = hp_in(units, function(u) return dist(hx, hy, u.x, u.y) <= math.max(920, reach) end, hero)
		local need_n = (clone_spell(ability) or ctx.kiting or ctx.hp < 0.65 or (ctx.caster and ctx.mana >= 0.4)) and 1 or 2
		if not (ctx.big or #units >= need_n) or not spell_worth(ability, ctx, near.weight, burn) then return false end
		if info.kind == "self" then
			local tgt = hero
			local ahp, _, au = ally_stats(ctx)
			local kiss = (Ability.GetName(ability) or ""):find("snakekiss", 1, true) ~= nil
			if au then
				local ap = Entity.GetAbsOrigin(au)
				local d = dist(hx, hy, ap.x, ap.y)
				if ((ahp < 0.60 and ctx.hp > ahp + 0.25) or (kiss and ahp < ctx.hp and ahp < 0.65)) and (range <= 0 or d <= range + 80) then tgt = au end
			end
			if kiss then
				local thp = tgt == hero and ctx.hp or ahp
				if thp >= 0.65 or (tgt == hero and thp >= 0.30 and NPC.HasModifier(hero, "modifier_item_bloodstone_active")) then return false end
			end
			Ability.CastTarget(ability, tgt, false, ctx.push == true, true, ctx.tag)
			mark(ability)
		else
			Ability.CastNoTarget(ability, false, ctx.push == true, true, ctx.tag)
			mark(ability)
		end
		return true
	elseif info.kind == "around" then
		local ab_nm = (Ability.GetName(ability) or ""):lower()
		if ab_nm:find("freezing_field", 1, true) and ctx.hp < 0.34 and not NPC.HasState(hero, MAGIC_IMMUNE) then
			return false
		end
		local score, hits = circle_score(units, hx, hy, info.radius, info.delay)
		local burn = hp_in(units, function(u) return dist(hx, hy, u.x, u.y) <= info.radius end, hero)
		if not worth(score, hits, ctx, ability) or not spell_worth(ability, ctx, score, burn) then return false end
		Ability.CastNoTarget(ability, false, ctx.push == true, true, ctx.tag)
		mark(ability)
		return true
	elseif info.kind == "unit" then
		local u = fight.best_unit(hx, hy, units, math.max(range, 150), info.radius, not (precious(ability) and info.radius > 0) and ctx.focus or nil, true)
		if not u then return false end
		if dist(hx, hy, u.x, u.y) > math.max(range, 150) + 150 then return false end
		local area_score, area_hits = 0, 0
		if info.radius > 0 then area_score, area_hits = circle_score(units, u.x, u.y, info.radius, 0) end
		if precious(ability) and not u.big and not u.hero and (area_hits or 0) < 4 and (u.hp or 0) < attack_damage(hero) * 2.5 then
			return false
		end
		local score, burn = u.weight, hp_in({u}, function() return true end, hero)
		if info.radius > 0 then
			score = area_score
			burn = hp_in(units, function(o) return dist(u.x, u.y, o.x, o.y) <= info.radius end, hero)
		end
		if not spell_worth(ability, ctx, score, burn) then return false end
		Ability.CastTarget(ability, u.npc, false, ctx.push == true, true, ctx.tag)
		mark(ability)
		return true
	elseif info.kind == "ground" then
		local radius = math.max(info.radius, 150)
		local x, y, score, hits = fight.best_circle(hx, hy, units, radius, math.max(range, 200), info.delay, ctx.focus)
		if not x or not worth(score, hits, ctx, ability) then return false end
		local burn = hp_in(units, function(u) return dist(x, y, u.x, u.y) <= radius end, hero)
		if not single_ok_spell(ability) and not spell_worth(ability, ctx, score, burn) then return false end
		if single_ok_spell(ability) and not leaves_ult_mana(hero, ability, ctx) then return false end
		return cast_point(ability, x, y, ctx)
	elseif info.kind == "line" then
		local x, y, score, hits = fight.best_line(hx, hy, units, info.width, info.length, info.speed, info.delay, ctx.focus)
		if not x or not worth(score, hits, ctx, ability) then return false end
		if not spell_worth(ability, ctx, score, math.huge) then return false end
		return cast_point(ability, x, y, ctx)
	end
	return false
end

local AUTO_ITEM_SKIP = {
	item_tpscroll = true, item_travel_boots = true, item_travel_boots_2 = true,
	item_power_treads = true, item_vambrace = true, item_dc_vambrace = true,
	item_quelling_blade = true, item_bfury = true, item_branches = true, item_ironwood_tree = true, item_dc_ironwood_tree = true,
	item_ward_observer = true, item_ward_sentry = true, item_ward_dispenser = true,
	item_smoke_of_deceit = true, item_dust = true, item_gem = true, item_rapier = true, item_aegis = true,
	item_tango = true, item_tango_single = true, item_shadow_amulet = true, item_radiance = true,
	item_force_staff = true, item_hurricane_pike = true, item_sphere = true,
	item_moon_shard = true, item_ultimate_scepter = true, item_ultimate_scepter_roshan = true, item_aghanims_shard_roshan = true,
	item_courier = true, item_flying_courier = true, item_tome_of_knowledge = true,
	item_helm_of_the_dominator = true, item_helm_of_the_overlord = true, item_meteor_hammer = true,
	item_ofrenda_shovel = true, item_ofrenda_pledge = true, item_dc_unknown_antique = true,
}

local function item_charges(item)
	local ok, v = pcall(Entity.GetField, item, "m_iCurrentCharges")
	if ok and type(v) == "number" then return v end
	return 0
end

local function item_cd_len(item)
	if Ability.GetCooldownLength then
		local ok, v = pcall(Ability.GetCooldownLength, item)
		if ok and type(v) == "number" and v > 0 then return v end
	end
	return Ability.GetLevelSpecialValueFor(item, "AbilityCooldown", 1) or 0
end

local function item_is_active(item)
	if not item then return false end
	if Ability.IsPassive and Ability.IsPassive(item) then return false end
	if Ability.IsHidden and Ability.IsHidden(item) then return false end
	if Ability.IsActivated and not Ability.IsActivated(item) then return false end
	local beh = Ability.GetBehavior(item, true) or 0
	if has(beh, B_PASSIVE) or has(beh, B_HIDDEN) then return false end
	return true, beh
end

function fight.item_spec(item)
	if not item then return nil end
	local name = Ability.GetName(item)
	if not name or name == "" then return nil end
	local spec = fight.ITEMS[name]
	if spec then return spec, name end
	local idx = Entity.GetIndex(item)
	local now_c = os.clock()
	local ic = fight._ispec
	if ic then
		local hit = ic[idx]
		if hit and hit.name == name and now_c < hit.until_t then
			return hit.spec or nil, name
		end
	else
		ic = {}
		fight._ispec = ic
	end
	if AUTO_ITEM_SKIP[name] or name:find("^item_recipe_") or name:find("^item_dark_carnival_affix_")
		or name:find("^item_dark_carnival_relic_") or name:find("_tome$") then
		ic[idx] = {name = name, until_t = now_c + 2.0, spec = false}
		return nil, name
	end
	local active, beh = item_is_active(item)
	if not active or has(beh, B_TOGGLE) then
		ic[idx] = {name = name, until_t = now_c + 0.5, spec = false}
		return nil, name
	end
	if item_cd_len(item) < 3 then
		ic[idx] = {name = name, until_t = now_c + 0.5, spec = false}
		return nil, name
	end
	local res = false
	if has(beh, B_NO_TARGET) then
		res = {role = "buff", when = "danger", auto = true}
	elseif has(beh, B_POINT) and has(beh, B_AOE) then
		res = {role = "ground", when = "big", auto = true}
	end
	ic[idx] = {name = name, until_t = now_c + 0.5, spec = res}
	return res or nil, name
end

local function gate(spec, ctx, target, item)
	if spec.skip_mod and NPC.HasModifier(ctx.hero, spec.skip_mod) then return false end
	if spec.min_cd and item and item_cd_len(item) < spec.min_cd then return false end
	local ch = spec.charges and item and item_charges(item) or nil
	local when = spec.when
	if when == "always" then return true end
	if when == "wand" then
		if not ch or ch <= 0 then return false end
		if ctx.hp < 0.38 and ch >= 2 then return true end
		return ch >= spec.charges and (ctx.hp < 0.70 or ctx.mana < 0.38)
	end
	if ch ~= nil and ch < spec.charges then return false end
	if when == "big" then return ctx.big end
	if when == "danger" then
		if ctx.big or ctx.hp < 0.78 then return true end
		local ahp = ally_stats(ctx)
		if ahp < 0.74 then return true end
		local hx, hy = origin(ctx.hero)
		local cnt = 0
		for _, u in ipairs(ctx.units) do
			if dist(hx, hy, u.x, u.y) <= 880 then
				cnt = cnt + 1
				if cnt >= 2 then return true end
			end
		end
		return false
	end
	if when == "close_danger" then
		local hx, hy = origin(ctx.hero)
		local cnt = 0
		for _, u in ipairs(ctx.units) do
			local ud = dist(hx, hy, u.x, u.y)
			if ud <= 560 then
				if u.big or u.hero or ctx.hp < 0.78 then return true end
				cnt = cnt + 1
				if cnt >= 2 then return true end
			end
		end
		return false
	end
	if when == "sustain_hp" then
		if ctx.hp < ((#ctx.units > 0) and 0.85 or 0.80) then return true end
		local ahp = ally_stats(ctx)
		return ahp < 0.72
	end
	if when == "team_hurt" then
		if ctx.hp < 0.72 then return true end
		local ahp = ally_stats(ctx)
		return ahp < 0.68
	end
	if when == "team_mana" then
		if ctx.mana < 0.62 then return true end
		local _, amp = ally_stats(ctx)
		return amp < 0.50
	end
	if when == "soul_mana" then
		return ctx.mana < 0.52 and ctx.hp > 0.38
	end
	if when == "hurt" then return ctx.hp < 0.62 end
	if when == "low_hp" then return ctx.hp < 0.36 end
	if when == "ooc_hurt" then return ctx.hp < 0.60 and #ctx.units == 0 end
	if when == "ooc_mana" then return ctx.mana < 0.48 and #ctx.units == 0 end
	if when == "mana" then return ctx.mana < 0.48 end
	if when == "hero" then return target ~= nil and target.hero end
	if when == "chase" then
		local hx, hy = origin(ctx.hero)
		return target ~= nil and dist(hx, hy, target.x, target.y) > fighting_range(ctx)
	end
	return true
end

local function cast_friendly_item(item, beh, ctx, prefer_ally)
	local hero = ctx.hero
	if has(beh, B_NO_TARGET) then
		Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	elseif has(beh, B_UNIT) then
		local tgt = hero
		if prefer_ally then
			local ahp, _, au = ally_stats(ctx)
			if au and ahp < ctx.hp - 0.15 and ahp < 0.68 then
				local hx, hy = origin(hero)
				local ax, ay = origin(au)
				local rng = Ability.GetCastRange(item) + NPC.GetCastRangeBonus(hero)
				if rng <= 0 or dist(hx, hy, ax, ay) <= rng + 60 then tgt = au end
			end
		end
		Ability.CastTarget(item, tgt, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	elseif has(beh, B_POINT) then
		local hx, hy = origin(hero)
		return cast_point(item, hx, hy, ctx)
	end
	return false
end


largo_mem = {
	next_beat = 0, on = false, leave_at = nil, last_seen = 0,
	toggled_on_at = 0, last_toggle = 0, song_since = nil,
	ult_mode = nil, pending_toggle = nil,
	beat_t0 = nil, last_beat_idx = 0, last_prev_tick = 0, last_strum_at = 0, last_hit_fx_t = 0, using_pt = false,
	phase_off = -0.05, phase_locked = false, phase_seq_idx = 1,
	phase_seq = {-0.05, 0.00, -0.10, 0.05, -0.15, 0.11, -0.20, 0.18, 0.30, 0.44, 0.58, 0.72},
	last_groovin_stacks = 0, last_groovin_die = 0, check_hit_at = 0, miss_streak = 0,
}

local function largo_kit(hero)
	local tc = os.clock()
	local kc = largo_mem._kit
	if kc and kc.h == hero and tc < kc.t then
		return kc[1], kc[2], kc[3], kc[4], kc[5], kc[6], kc[7]
	end
	local ult, blitz, hustle, elixir, frog, lick, croak
	for i = 0, 25 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab then
			local n = (Ability.GetName(ab) or ""):lower()
			if n ~= "" and not n:find("^special_bonus") then
				if not ult and (n:find("amphibian", 1, true) or n:find("rhapsody", 1, true)) then
					ult = ab
				elseif not blitz and (n:find("bullbelly", 1, true) or n:find("blitz", 1, true) or n:find("fight_song", 1, true) or (n:find("largo", 1, true) and n:find("song_1", 1, true))) then
					blitz = ab
				elseif not hustle and (n:find("hotfeet", 1, true) or n:find("hustle", 1, true) or n:find("speed_song", 1, true) or n:find("double_time", 1, true) or (n:find("largo", 1, true) and n:find("song_2", 1, true))) then
					hustle = ab
				elseif not elixir and (n:find("island", 1, true) or n:find("elixir", 1, true) or n:find("good_vibrations", 1, true) or n:find("vibrat", 1, true) or n:find("healing_song", 1, true) or n:find("heal_song", 1, true) or (n:find("largo", 1, true) and n:find("song_3", 1, true))) then
					elixir = ab
				elseif not frog and n:find("frogstomp", 1, true) then
					frog = ab
				elseif not lick and (n:find("catchy_lick", 1, true) or (n:find("largo", 1, true) and n:find("lick", 1, true))) then
					lick = ab
				elseif not croak and (n:find("croak_of_genius", 1, true) or (n:find("largo", 1, true) and n:find("croak", 1, true))) then
					croak = ab
				end
			end
		end
	end
	if not blitz or not hustle or not elixir then
		local q, w, e = NPC.GetAbilityByIndex(hero, 0), NPC.GetAbilityByIndex(hero, 1), NPC.GetAbilityByIndex(hero, 2)
		local function is_song_slot(ab)
			if not ab or Ability.IsHidden(ab) then return false end
			local n = (Ability.GetName(ab) or ""):lower()
			return n:find("song", 1, true) ~= nil or (n:find("largo", 1, true) ~= nil
				and not n:find("frogstomp", 1, true) and not n:find("lick", 1, true)
				and not n:find("croak", 1, true) and not n:find("amphibian", 1, true) and not n:find("rhapsody", 1, true))
		end
		if not blitz and is_song_slot(q) then blitz = q end
		if not hustle and is_song_slot(w) then hustle = w end
		if not elixir and is_song_slot(e) then elixir = e end
	end
	if ult and not blitz and not hustle and not elixir and not largo_mem.diag and Log and Log.Write then
		largo_mem.diag = true
		for i = 0, 25 do
			local ab = NPC.GetAbilityByIndex(hero, i)
			if ab then
				local n = Ability.GetName(ab) or "?"
				if n:lower():find("largo", 1, true) then Log.Write("[DC-Largo] способность: " .. n) end
			end
		end
	end
	largo_mem._kit = {ult, blitz, hustle, elixir, frog, lick, croak, h = hero, t = tc + 0.1}
	return ult, blitz, hustle, elixir, frog, lick, croak
end

local function largo_log(fmt, ...)
	if Log and Log.Write then Log.Write("[DC-Largo] " .. string.format(fmt, ...)) end
end

local function largo_rhapsody_mod(hero, since_t)
	local best, best_ct = nil, -1
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		if (mn:find("amphibian_rhapsody", 1, true) or mn:find("largo_rhapsody", 1, true))
			and not mn:find("cooldown", 1, true) and not mn:find("groovin", 1, true)
			and not mn:find("passive", 1, true)
			and not mn:find("intrinsic", 1, true) and not mn:find("aura", 1, true) then
			local ct = Modifier.GetCreationTime(m) or 0
			if (not since_t or since_t <= 0 or ct >= since_t - 2.0) and ct > best_ct then
				best, best_ct = m, ct
			end
		end
	end
	return best
end

local function largo_groovin_state(hero)
	local stacks, die, applied = 0, 0, 0
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		if mn:find("groovin", 1, true) or mn:find("fight_song", 1, true) or mn:find("bullbelly", 1, true)
			or mn:find("healing_song", 1, true) or mn:find("island_elixir", 1, true)
			or mn:find("good_vibrations", 1, true) or mn:find("vibrat", 1, true)
			or mn:find("double_time", 1, true) or mn:find("hotfeet", 1, true) then
			local sc = Modifier.GetStackCount(m) or 0
			local dt = Modifier.GetDieTime(m) or 0
			local ap = (Modifier.GetLastAppliedTime and Modifier.GetLastAppliedTime(m)) or 0
			if sc > stacks then stacks = sc end
			if dt > die then die = dt end
			if ap > applied then applied = ap end
		end
	end
	return stacks, die, applied
end

local function largo_is_singing(hero, ult, blitz, hustle, elixir, t, frog, lick, croak)
	for _, s in ipairs({blitz, hustle, elixir}) do
		if s and not Ability.IsHidden(s) then
			return true
		end
	end
	if ult then
		local ok_ts, tv = pcall(Ability.GetToggleState, ult)
		if ok_ts and tv == true then return true end
	end
	for _, b in ipairs({frog, lick, croak}) do
		if b and not Ability.IsHidden(b) then
			return false
		end
	end
	if largo_mem.toggled_on_at and (t - largo_mem.toggled_on_at) < 0.35 then
		return true
	end
	return false
end

local function largo_beat_interval(hero, ult, rmod)
	if rmod and Modifier.GetThinkInterval then
		local ok_ti, ti = pcall(Modifier.GetThinkInterval, rmod)
		if ok_ti and type(ti) == "number" and ti >= 0.45 and ti <= 2.0 then
			return ti
		end
	end
	if ult then
		local lvl = Ability.GetLevel(ult)
		if lvl and lvl > 0 then
			for _, k in ipairs({"rhythm_interval", "beat_interval", "song_interval", "beat_period", "rhythm_period", "interval", "tempo"}) do
				local ok, v = pcall(Ability.GetLevelSpecialValueFor, ult, k)
				if ok and type(v) == "number" and v >= 0.45 and v <= 2.0 then
					return v
				end
			end
		end
	end
	return 1.00
end

local function largo_switch_ult(hero, ult, push, tag, want_on, t)
	local target_ab = ult
	if not want_on then
		for i = 0, 25 do
			local ab = NPC.GetAbilityByIndex(hero, i)
			if ab and ab ~= ult and not Ability.IsHidden(ab) and Ability.IsActivated(ab) then
				local n = (Ability.GetName(ab) or ""):lower()
				if (n:find("rhapsody", 1, true) or n:find("amphibian", 1, true))
					and (n:find("end", 1, true) or n:find("stop", 1, true) or n:find("cancel", 1, true) or n:find("off", 1, true)) then
					target_ab = ab
					break
				end
			end
		end
	end
	local uflags = Ability.GetBehavior(target_ab, false) or Ability.GetBehavior(target_ab, true) or 0
	if not largo_mem.ult_mode then
		largo_mem.ult_mode = has(uflags, B_TOGGLE) and "toggle" or "cast"
	end
	local mode = (target_ab ~= ult) and "cast" or largo_mem.ult_mode
	local ok_c, err_c
	if mode == "toggle" then
		ok_c, err_c = pcall(Ability.Toggle, target_ab, false, false, true, tag)
	else
		ok_c, err_c = pcall(Ability.CastNoTarget, target_ab, false, false, true, tag)
	end
	if not ok_c then
		largo_log("ошибка переключения ульта (%s): %s", mode, tostring(err_c))
	end
	mark(target_ab)
	largo_mem.last_toggle = t
	local sh = __require("assets.dc_shared") or {}
	largo_mem.pending_toggle = {want = want_on, at = t, mode = mode, uflags = uflags, name = Ability.GetName(target_ab) or "?",
		clean = not (NPC.IsStunned(hero) or NPC.HasState(hero, SILENCED) or NPC.HasState(hero, HEXED) or t < (sh.dodge_until or 0) or t < (sh.cog_until or 0))}
	if want_on then largo_mem.last_on_mode, largo_mem.last_on_at = mode, t end
end

local function largo_note_ready(hero, s)
	if not s or Ability.IsHidden(s) then return false end
	local idx = Entity.GetIndex(s)
	local last = sent[idx]
	if last then
		local dt = GameRules.GetGameTime() - last
		if dt < 0 then sent[idx] = nil elseif dt < 0.22 then return false end
	end
	local mana = NPC.GetMana(hero) or 0
	if Ability.IsCastable(s, mana) then return true end
	if Ability.IsActivated(s) and (Ability.GetCooldown(s) or 0) <= 0.05 and mana >= (Ability.GetManaCost(s) or 0) then
		return true
	end
	return false
end

local function largo_has_buff(hero, pats)
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		for _, p in ipairs(pats) do
			if mn:find(p, 1, true) then return true end
		end
	end
	return false
end

function fight.largo_on_particle(data)
	if not data or not data.name then return end
	local nm = data.name:lower()
	if not (nm:find("largo", 1, true) or nm:find("rhapsody", 1, true)) then return end
	local hero = Heroes.GetLocal()
	if not hero or not Entity.IsAlive(hero) then return end
	if data.entity and data.entity ~= hero and data.entityForModifiers and data.entityForModifiers ~= hero then return end
	if largo_mem.on then
		local t = GameRules.GetGameTime()
		if nm:find("aoe", 1, true) or nm:find("buff_caster", 1, true) or nm:find("fightsong", 1, true)
			or nm:find("double_time", 1, true) or nm:find("good_vibrations", 1, true)
			or nm:find("vibrat", 1, true) or nm:find("heal", 1, true) or nm:find("speed", 1, true) then
			largo_mem.last_hit_fx_t = t
		end
		if nm:find("beat", 1, true) or nm:find("rhythm", 1, true) or nm:find("pulse", 1, true) or nm:find("tempo", 1, true) or nm:find("ring", 1, true) then
			if largo_mem.last_beat_fx and (t - largo_mem.last_beat_fx) >= 0.45 and (t - largo_mem.last_beat_fx) <= 2.0 then
				largo_mem.fx_beat_interval = t - largo_mem.last_beat_fx
			end
			largo_mem.last_beat_fx = t
		end
		largo_mem.fx_seen = largo_mem.fx_seen or {}
		if not largo_mem.fx_seen[nm] and (largo_mem.fx_seen_n or 0) < 4 then
			largo_mem.fx_seen[nm] = true
			largo_mem.fx_seen_n = (largo_mem.fx_seen_n or 0) + 1
			largo_log("fx: %s (dt=%.2f)", nm, t - (largo_mem.beat_t0 or t))
		end
	end
end

function largo_mem.heal_need(hero, elixir)
	local heal_r = 780
	if elixir and Ability.GetSpecialValueFor then
		for _, k in ipairs({"radius", "aoe_radius", "song_radius", "aura_radius"}) do
			local ok_v, v = pcall(Ability.GetSpecialValueFor, elixir, k)
			if ok_v and type(v) == "number" and v >= 450 and v <= 1050 then
				heal_r = v
				break
			end
		end
	end
	local hx, hy = origin(hero)
	local near = Heroes.InRadius(Vector(hx, hy, 0), heal_r, Entity.GetTeamNum(hero), Enum.TeamType.TEAM_FRIEND, true, true)
	local min_hp = 1.0
	for _, u in ipairs(near or {}) do
		if u ~= hero and Entity.IsAlive(u) and not Entity.IsDormant(u) and not NPC.IsIllusion(u) then
			local is_td = false
			if NPC.IsTempestDouble then
				local ok_td, v_td = pcall(NPC.IsTempestDouble, u)
				is_td = ok_td and v_td == true
			end
			if not is_td and (NPC.HasModifier(u, "modifier_arc_warden_tempest_double") or NPC.HasModifier(u, "modifier_arc_warden_tempest_double_dc")) then is_td = true end
			if not is_td then
				local uhp = Entity.GetHealth(u) / math.max(1, Entity.GetMaxHealth(u))
				if uhp < min_hp then min_hp = uhp end
			end
		end
	end
	return min_hp
end

local function largo_strum_on_beat(hero, ult, blitz, hustle, elixir, ctx, t)
	if NPC.IsStunned(hero) or NPC.HasState(hero, SILENCED) or NPC.HasState(hero, HEXED) then return false end
	local rmod = largo_rhapsody_mod(hero, largo_mem.song_since or t)
	local beat = largo_mem.fx_beat_interval or largo_beat_interval(hero, ult, rmod)

	if largo_mem.check_hit_at and largo_mem.check_hit_at > 0 and t >= largo_mem.check_hit_at then
		largo_mem.check_hit_at = 0
		local st_now, die_now, app_now = largo_groovin_state(hero)
		local prev_st = largo_mem.last_groovin_stacks or 0
		local prev_die = largo_mem.last_groovin_die or 0
		local prev_app = largo_mem.last_groovin_app or 0
		local lost_stack = prev_st > 0 and st_now < prev_st
		local fx_hit = (largo_mem.last_hit_fx_t or 0) >= (largo_mem.last_strum_at or 0) - 0.02
		local hit = (st_now > prev_st)
			or fx_hit
			or (die_now > prev_die + 0.10)
			or (app_now > prev_app + 0.10)
			or (not lost_stack and prev_st >= 3 and st_now >= prev_st)
		if (largo_mem.strum_logs or 0) < 8 then
			largo_mem.strum_logs = (largo_mem.strum_logs or 0) + 1
			largo_log("нота %s #%d -> %s (st=%d->%d die=%.2f->%.2f fx=%s off=%.2f)",
				tostring(largo_mem.last_note_name or "?"), largo_mem.last_beat_idx or 0,
				hit and "HIT" or "MISS", prev_st, st_now, prev_die, die_now, tostring(fx_hit), largo_mem.phase_off or 0)
		end
		if hit then
			largo_mem.phase_locked = true
			largo_mem.miss_streak = 0
		else
			largo_mem.miss_streak = (largo_mem.miss_streak or 0) + 1
			local real_miss = lost_stack or (st_now == 0)
			if (not largo_mem.phase_locked and largo_mem.miss_streak >= 1)
				or (real_miss and largo_mem.miss_streak >= 2) then
				largo_mem.miss_streak = 0
				largo_mem.phase_locked = false
				local seq = largo_mem.phase_seq
				largo_mem.phase_seq_idx = ((largo_mem.phase_seq_idx or 1) % #seq) + 1
				largo_mem.phase_off = seq[largo_mem.phase_seq_idx]
				largo_mem.last_beat_idx = math.max(0, math.floor(((t - (largo_mem.beat_t0 or t) - largo_mem.phase_off) - 0.12) / beat))
			end
		end
	end

	local server_pt = 0
	if rmod and Modifier.GetPreviousTick and Modifier.GetThinkInterval then
		local ok_ti, ti = pcall(Modifier.GetThinkInterval, rmod)
		if ok_ti and type(ti) == "number" and ti >= 0.45 and ti <= 2.0 then
			local ok_pt, pt = pcall(Modifier.GetPreviousTick, rmod)
			if ok_pt and type(pt) == "number" and pt > 0 and (t - pt) >= -0.05 and (t - pt) <= beat * 1.5 then
				server_pt = pt
			end
		end
	end
	local fallback_t0 = (rmod and Modifier.GetCreationTime(rmod))
		or largo_mem.beat_t0
		or ((largo_mem.song_since and largo_mem.song_since > 0) and largo_mem.song_since or nil)
		or t
	local t0 = largo_mem.using_pt and (largo_mem.beat_t0 or fallback_t0) or fallback_t0
	if server_pt > 0 and math.abs(server_pt - (largo_mem.last_prev_tick or 0)) > 0.25 then
		local cur_t0 = largo_mem.beat_t0 or fallback_t0
		local k = math.max(0, math.floor((server_pt - cur_t0) / beat + 0.5))
		t0 = server_pt - k * beat
		largo_mem.last_prev_tick = server_pt
		largo_mem.using_pt = true
	end
	local off = largo_mem.phase_off or -0.05
	if not largo_mem.beat_t0 or math.abs(t0 - largo_mem.beat_t0) > 0.02 then
		largo_mem.beat_t0 = t0
		largo_mem.last_beat_idx = math.max(0, math.floor((t - t0 - off - 0.14) / beat))
	end
	local elapsed = t - largo_mem.beat_t0 - off
	if elapsed < beat * 0.72 then return false end
	local beat_idx = math.floor((elapsed + 0.05) / beat)
	if beat_idx < 1 or beat_idx <= (largo_mem.last_beat_idx or 0) then return false end
	local beat_t = largo_mem.beat_t0 + off + beat_idx * beat
	if t < beat_t - 0.015 then return false end
	if t > beat_t + 0.22 then
		largo_mem.last_beat_idx = beat_idx
		return false
	end

	local min_hp = math.min(ctx.hp or 1, largo_mem.heal_need(hero, elixir))
	local hx, hy = origin(hero)
	local close_press = largo_mem.last_close_press == true
	if ctx.units and #ctx.units > 0 then
		close_press = false
		for _, u in ipairs(ctx.units) do
			if dist(hx, hy, u.x, u.y) <= 360 then close_press = true; break end
		end
	end
	local want_kite = ctx.kiting == true or largo_mem.last_kiting == true
	local need_speed_buff = hustle ~= nil and not largo_has_buff(hero, {"hotfeet", "hustle", "speed_song", "double_time"})
	local last_kind = largo_mem.last_song_kind
	local hstreak = largo_mem.heal_streak or 0
	local pref
	if min_hp < 0.46 then
		if hstreak >= 3 and min_hp >= 0.30 then
			pref = (want_kite or close_press) and {hustle, blitz, elixir} or {blitz, hustle, elixir}
		else
			pref = {elixir, hustle, blitz}
		end
	elseif min_hp < 0.72 then
		if last_kind == "elixir" then
			pref = (want_kite or close_press or need_speed_buff) and {hustle, blitz, elixir} or {blitz, hustle, elixir}
		else
			pref = {elixir, blitz, hustle}
		end
	elseif want_kite or (ctx.hp < 0.66 and close_press) or (need_speed_buff and (beat_idx % 3 == 2)) then
		pref = {hustle, blitz, elixir}
	else
		pref = {blitz, hustle, elixir}
	end
	local note = nil
	for _, s in ipairs(pref) do
		if largo_note_ready(hero, s) then note = s; break end
	end
	if not note then
		return false
	end

	largo_mem.last_groovin_stacks, largo_mem.last_groovin_die, largo_mem.last_groovin_app = largo_groovin_state(hero)
	largo_mem.last_note_name = Ability.GetName(note) or "?"
	largo_mem.last_song_kind = (note == elixir and "elixir") or (note == hustle and "hustle") or "blitz"
	largo_mem.heal_streak = (note == elixir) and (hstreak + 1) or 0
	local function cast_song_ab(ab)
		local flags = Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab, true) or 0
		if has(flags, B_NO_TARGET) then
			Ability.CastNoTarget(ab, false, false, true, ctx.tag)
		elseif has(flags, B_POINT) then
			Ability.CastPosition(ab, Vector(hx, hy, Entity.GetAbsOrigin(hero).z), false, false, true, ctx.tag)
		elseif has(flags, B_UNIT) then
			Ability.CastTarget(ab, hero, false, false, true, ctx.tag)
		else
			Ability.CastNoTarget(ab, false, false, true, ctx.tag)
		end
		mark(ab)
	end
	cast_song_ab(note)
	local has_scepter = (NPC.HasScepter and NPC.HasScepter(hero))
		or NPC.HasModifier(hero, "modifier_item_ultimate_scepter_consumed")
	if has_scepter then
		for _, s2 in ipairs(pref) do
			if s2 and s2 ~= note and largo_note_ready(hero, s2) then
				cast_song_ab(s2)
				break
			end
		end
	end
	largo_mem.last_beat_idx = beat_idx
	largo_mem.last_strum_at = t
	largo_mem.check_hit_at = t + math.min(0.38, beat * 0.45)
	return true
end

function fight.largo_step(hero, ctx)
	local ult, blitz, hustle, elixir, frog, lick, croak = largo_kit(hero)
	if not ult and not frog and not lick and not croak then return nil end
	local t = GameRules.GetGameTime()
	if (largo_mem.last_seen or 0) > t + 30 then
		largo_mem.next_beat, largo_mem.on, largo_mem.leave_at, largo_mem.diag = 0, false, nil, false
		largo_mem.toggled_on_at, largo_mem.last_toggle, largo_mem.song_since = 0, 0, nil
		largo_mem.ult_mode, largo_mem.pending_toggle, largo_mem.ult_mode_ok, largo_mem.toggle_fail, largo_mem.last_on_at = nil, nil, false, 0, nil
		largo_mem.beat_t0, largo_mem.last_beat_idx, largo_mem.last_prev_tick, largo_mem.last_strum_at, largo_mem.using_pt = nil, 0, 0, 0, false
		largo_mem.phase_off, largo_mem.phase_locked, largo_mem.phase_seq_idx = -0.05, false, 1
		largo_mem.check_hit_at, largo_mem.miss_streak = 0, 0
	end
	largo_mem.last_seen = t

	local in_song = largo_is_singing(hero, ult, blitz, hustle, elixir, t, frog, lick, croak)
	if largo_mem.pending_toggle and (t - largo_mem.pending_toggle.at) >= 0.45 then
		if in_song ~= largo_mem.pending_toggle.want and largo_mem.pending_toggle.clean then
			largo_mem.toggle_fail = (largo_mem.toggle_fail or 0) + 1
		elseif in_song == largo_mem.pending_toggle.want then
			largo_mem.toggle_fail = 0
			if in_song and largo_mem.pending_toggle.mode == largo_mem.ult_mode then largo_mem.ult_mode_ok = true end
		end
		if in_song ~= largo_mem.pending_toggle.want and not largo_mem.ult_mode_ok and (largo_mem.toggle_fail or 0) >= 2 then
			largo_mem.toggle_fail = 0
			largo_mem.ult_mode = (largo_mem.pending_toggle.mode == "toggle") and "cast" or "toggle"
			local ok_ts, tv = pcall(Ability.GetToggleState, ult)
			largo_log("переключили режим ульта -> %s (ab=%s fl=%s ts=%s want=%s in=%s)",
				largo_mem.ult_mode, tostring(largo_mem.pending_toggle.name),
				tostring(largo_mem.pending_toggle.uflags), tostring(ok_ts and tv or "?"),
				tostring(largo_mem.pending_toggle.want), tostring(in_song))
		end
		largo_mem.pending_toggle = nil
	end
	local server_singing = false
	for _, s in ipairs({blitz, hustle, elixir}) do
		if s and not Ability.IsHidden(s) then server_singing = true; break end
	end
	if not server_singing and ult then
		local ok_ts, tv = pcall(Ability.GetToggleState, ult)
		if ok_ts and tv == true then server_singing = true end
	end
	if server_singing and not largo_mem.on then
		if largo_mem.last_on_at and t - largo_mem.last_on_at >= 0 and t - largo_mem.last_on_at < 1.5 then
			largo_mem.ult_mode, largo_mem.ult_mode_ok, largo_mem.toggle_fail = largo_mem.last_on_mode or largo_mem.ult_mode, true, 0
		end
		largo_mem.song_since = t
		local rmod = largo_rhapsody_mod(hero, t)
		largo_mem.beat_t0 = (rmod and Modifier.GetCreationTime(rmod)) or t
		largo_mem.last_beat_idx = 0
		largo_mem.last_prev_tick = 0
		largo_mem.using_pt = false
		largo_mem.check_hit_at = 0
		largo_mem.miss_streak = 0
	elseif not in_song then
		largo_mem.song_since = nil
		largo_mem.leave_at = nil
		largo_mem.beat_t0 = nil
		largo_mem.last_beat_idx = 0
		largo_mem.last_prev_tick = 0
		largo_mem.using_pt = false
		largo_mem.check_hit_at = 0
		largo_mem.miss_streak = 0
	end
	largo_mem.on = server_singing

	local bossish, heavy = false, 0
	local hx, hy = origin(hero)
	local close_p = false
	for _, u in ipairs(ctx.units) do
		if u.big or u.hero then
			bossish = true
		elseif (u.hits_to_kill or 99) > 1.4 then
			heavy = heavy + 1
		end
		if dist(hx, hy, u.x, u.y) <= 360 then close_p = true end
	end
	largo_mem.last_kiting = ctx.kiting == true
	largo_mem.last_close_press = close_p
	largo_mem.in_fight_until = (#ctx.units > 0) and (t + 2.0) or largo_mem.in_fight_until
	local ahp = largo_mem.heal_need(hero, elixir)
	local hurt_team = ctx.hp < 0.72 or ahp < 0.72
	local urgent_heal = ctx.hp < 0.48 or ahp < 0.48
	local has_songs = (blitz or hustle or elixir) ~= nil
	local silenced = NPC.HasState(hero, SILENCED)
	local cr_bonus = NPC.GetCastRangeBonus(hero) or 0
	local TEAM_FRIEND = Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_FRIENDLY

	local function spell_range(ab, fallback)
		local r = (Ability.GetCastRange(ab) or 0)
		if r <= 0 then return fallback or 900 end
		return r + cr_bonus
	end

	local function best_enemy_for(ab, fallback_r)
		local rng = spell_range(ab, fallback_r)
		local best_u, best_w = nil, -1
		for _, u in ipairs(ctx.units) do
			if not u.immune and u.visible ~= false then
				local d = dist(hx, hy, u.x, u.y)
				if d <= rng + (u.hull or 24) + 25 then
					local w = (u.weight or 1) + (u.hero and 20 or u.big and 10 or 0) - d * 0.001
					if ctx.focus and u.npc == ctx.focus.npc then w = w + 1.5 end
					if w > best_w then best_u, best_w = u, w end
				end
			end
		end
		return best_u
	end

	local function has_croak_buff(unit)
		for _, m in ipairs(NPC.GetModifiers(unit) or {}) do
			local mn = (Modifier.GetName(m) or ""):lower()
			if mn:find("croak", 1, true) then return true end
		end
		return false
	end

	if not in_song then
		if not ctx.dodge_only and not silenced and #ctx.units > 0 and not (urgent_heal and has_songs and ult and ready(hero, ult) and ctx.mana >= 0.22 and (t - (largo_mem.last_toggle or 0)) >= 1.8) then
			if croak and ready(hero, croak) then
				local cflags = Ability.GetBehavior(croak, false) or Ability.GetBehavior(croak, true) or 0
				local cteam = Ability.GetTargetTeam(croak, false) or Ability.GetTargetTeam(croak, true) or 0
				local cp = Ability.GetCastPoint(croak, false) or Ability.GetCastPoint(croak, true) or 0.2
				local c_enemy_only = has(cteam, TEAM_ENEMY_BIT) and not has(cteam, TEAM_FRIEND)
				if has(cflags, B_NO_TARGET) then
					Ability.CastNoTarget(croak, false, ctx.push == true, true, ctx.tag)
					mark(croak)
					return "basic", cp
				elseif has(cflags, B_UNIT) and not c_enemy_only then
					local rng = spell_range(croak, 800)
					local ally_tgt = nil
					if not has_croak_buff(hero) then
						ally_tgt = hero
					else
						local team = Entity.GetTeamNum(hero)
						local best_ad = math.huge
						for _, a in ipairs(Heroes.InRadius(Entity.GetAbsOrigin(hero), rng + 40, team, Enum.TeamType.TEAM_FRIEND, true, true) or {}) do
							if a ~= hero and Entity.IsAlive(a) and not NPC.IsIllusion(a) and not has_croak_buff(a) then
								local ax, ay = origin(a)
								local ad = dist(hx, hy, ax, ay)
								if ad < best_ad then ally_tgt, best_ad = a, ad end
							end
						end
					end
					if ally_tgt then
						Ability.CastTarget(croak, ally_tgt, false, ctx.push == true, true, ctx.tag)
						mark(croak)
						return "basic", cp
					end
				elseif has(cflags, B_UNIT) and c_enemy_only then
					local et = best_enemy_for(croak, 900)
					if et then
						Ability.CastTarget(croak, et.npc, false, ctx.push == true, true, ctx.tag)
						mark(croak)
						return "basic", cp
					end
				elseif has(cflags, B_POINT) then
					local et = best_enemy_for(croak, 900)
					if et then
						cast_point(croak, et.x, et.y, ctx)
						return "basic", cp
					end
				end
			end

			if frog and ready(hero, frog) then
				local fflags = Ability.GetBehavior(frog, false) or Ability.GetBehavior(frog, true) or 0
				local cp = Ability.GetCastPoint(frog, false) or Ability.GetCastPoint(frog, true) or 0.25
				local radius = special(frog, RADIUS_KEYS) or 0
				if radius <= 0 then radius = 260 end
				if has(fflags, B_POINT) then
					local range = spell_range(frog, 950)
					local bx, by, score, hits = fight.best_circle(hx, hy, ctx.units, radius, range, cp, ctx.focus)
					if bx and hits >= 1 then
						cast_point(frog, bx, by, ctx)
						return "basic", cp
					end
					local ft = best_enemy_for(frog, 950)
					if ft then
						cast_point(frog, ft.x, ft.y, ctx)
						return "basic", cp
					end
				elseif has(fflags, B_NO_TARGET) then
					local near_f = 0
					for _, u in ipairs(ctx.units) do
						if not u.immune and dist(hx, hy, u.x, u.y) <= radius + (u.hull or 24) + 80 then
							near_f = near_f + 1
						end
					end
					if near_f >= 1 then
						Ability.CastNoTarget(frog, false, ctx.push == true, true, ctx.tag)
						mark(frog)
						return "basic", cp
					end
				elseif has(fflags, B_UNIT) then
					local ft = best_enemy_for(frog, 950)
					if ft then
						Ability.CastTarget(frog, ft.npc, false, ctx.push == true, true, ctx.tag)
						mark(frog)
						return "basic", cp
					end
				end
			end

			if lick and ready(hero, lick) then
				local lflags = Ability.GetBehavior(lick, false) or Ability.GetBehavior(lick, true) or 0
				local cp = Ability.GetCastPoint(lick, false) or Ability.GetCastPoint(lick, true) or 0.25
				local lt = best_enemy_for(lick, 750)
				if lt then
					if has(lflags, B_UNIT) then
						Ability.CastTarget(lick, lt.npc, false, ctx.push == true, true, ctx.tag)
					elseif has(lflags, B_POINT) then
						cast_point(lick, lt.x, lt.y, ctx)
					else
						Ability.CastNoTarget(lick, false, ctx.push == true, true, ctx.tag)
					end
					mark(lick)
					return "basic", cp
				end
			end
		end

		local want_song = ((not ctx.dodge_only and (bossish or hurt_team or (#ctx.units >= 3 and heavy >= 2)))
			or (ctx.dodge_only and urgent_heal)) and ctx.mana >= (urgent_heal and 0.22 or 0.30)
		if want_song and has_songs and ult and Ability.GetLevel(ult) > 0 and ready(hero, ult)
			and (t - (largo_mem.last_toggle or 0)) >= 1.8 then
			largo_switch_ult(hero, ult, ctx.push, ctx.tag, true, t)
			largo_mem.toggled_on_at = t
			largo_mem.leave_at = nil
			largo_log("врубили ноты [r5] (boss=%s hp=%.2f ahp=%.2f)", tostring(bossish), ctx.hp, ahp)
			return "song"
		end
		return nil
	end

	local can_toggle_off = ult and Ability.GetLevel(ult) > 0 and not Ability.IsHidden(ult)
		and (Ability.GetCooldown(ult) or 0) <= 0 and (t - (largo_mem.last_toggle or 0)) >= 1.8
	if #ctx.units == 0 and ctx.hp > 0.78 and ahp > 0.78 then
		largo_mem.leave_at = largo_mem.leave_at or t
		if t - largo_mem.leave_at >= 1.2 and can_toggle_off then
			largo_switch_ult(hero, ult, ctx.push, ctx.tag, false, t)
			largo_mem.toggled_on_at = 0
			largo_mem.leave_at = nil
			largo_mem.check_hit_at = 0
			largo_mem.miss_streak = 0
			largo_log("ноты выключены (бой закончен)")
			return "song"
		end
		return "songmode"
	end
	largo_mem.leave_at = nil

	if not server_singing then
		return "songmode"
	end

	if largo_strum_on_beat(hero, ult, blitz, hustle, elixir, ctx, t) then
		return "song"
	end

	local basic_back = ((frog and Ability.GetLevel(frog) > 0 and (Ability.GetCooldown(frog) or 99) <= 0.1)
		or (croak and Ability.GetLevel(croak) > 0 and (Ability.GetCooldown(croak) or 99) <= 0.1 and frog and (Ability.GetCooldown(frog) or 99) <= 1.5))
	local since_strum = t - (largo_mem.last_strum_at or 0)
	local clean_exit_win = (since_strum >= 0.08 and since_strum <= 0.45) or since_strum > 2.5
	local cycle_out = basic_back and #ctx.units > 0 and not hurt_team and clean_exit_win
		and (t - (largo_mem.song_since or t)) >= 12.0 and ctx.mana >= 0.22
	if can_toggle_off and (ctx.mana < 0.15 or cycle_out) then
		largo_switch_ult(hero, ult, ctx.push, ctx.tag, false, t)
		largo_mem.toggled_on_at = 0
		largo_mem.check_hit_at = 0
		largo_mem.miss_streak = 0
		largo_log(ctx.mana < 0.15 and "ноты выключены (мало маны)" or "выход из нот под Frogstomp/Croak")
		return "song"
	end
	return "songmode"
end

function fight.largo_beat_tick(hero, tag, push)
	if not hero or not Entity.IsAlive(hero) then return false end
	local ult, blitz, hustle, elixir, frog, lick, croak = largo_kit(hero)
	if not ult or not (blitz or hustle or elixir) then return false end
	local t = GameRules.GetGameTime()
	if (largo_mem.last_seen or 0) > t + 30 then
		largo_mem.on, largo_mem.song_since, largo_mem.beat_t0, largo_mem.last_beat_idx = false, nil, nil, 0
		largo_mem.last_prev_tick, largo_mem.last_strum_at, largo_mem.check_hit_at, largo_mem.miss_streak, largo_mem.using_pt = 0, 0, 0, 0, false
		largo_mem.phase_off, largo_mem.phase_locked, largo_mem.phase_seq_idx, largo_mem.diag_song = -0.05, false, 1, false
		largo_mem.ult_mode_ok, largo_mem.toggle_fail, largo_mem.last_on_at = false, 0, nil
	end
	local in_song = false
	for _, s in ipairs({blitz, hustle, elixir}) do
		if s and not Ability.IsHidden(s) then in_song = true; break end
	end
	if not in_song and ult then
		local ok_ts, tv = pcall(Ability.GetToggleState, ult)
		if ok_ts and tv == true then in_song = true end
	end
	if in_song and not largo_mem.on then
		largo_mem.on = true
		largo_mem.song_since = t
		local rmod = largo_rhapsody_mod(hero, t)
		largo_mem.beat_t0 = (rmod and Modifier.GetCreationTime(rmod)) or t
		largo_mem.last_beat_idx = 0
		largo_mem.last_prev_tick = 0
		largo_mem.using_pt = false
		largo_mem.check_hit_at = 0
		largo_mem.miss_streak = 0
	elseif not in_song then
		if largo_mem.on then
			largo_mem.on, largo_mem.song_since, largo_mem.beat_t0, largo_mem.last_beat_idx = false, nil, nil, 0
			largo_mem.last_prev_tick, largo_mem.check_hit_at, largo_mem.miss_streak, largo_mem.using_pt = 0, 0, 0, false
		end
		return false
	end
	local in_fight = largo_mem.in_fight_until and t <= largo_mem.in_fight_until
	local units = {}
	if not in_fight and os.clock() >= (largo_mem.quiet_until or 0) then
		largo_mem.quiet_until = os.clock() + 0.1
		units = fight.enemies(hero, Entity.GetAbsOrigin(hero), 1100)
		if #units > 0 then
			largo_mem.in_fight_until = t + 2.0
			in_fight = true
		end
	end
	local ctx = fight.context(hero, units, nil, tag, push)
	local ahp = largo_mem.heal_need(hero, elixir)
	if not in_fight and ctx.hp >= 0.78 and ahp >= 0.78 then return false end
	return largo_strum_on_beat(hero, ult, blitz, hustle, elixir, ctx, t)
end

function fight.largo_idle(hero, tag, push)
	local ult, blitz, hustle, elixir, frog, lick, croak = largo_kit(hero)
	if not ult then return false end
	local t = GameRules.GetGameTime()
	if not largo_is_singing(hero, ult, blitz, hustle, elixir, t, frog, lick, croak) then
		largo_mem.on = false
		return false
	end
	if largo_mem.in_fight_until and t <= largo_mem.in_fight_until then
		return false
	end
	if #fight.enemies(hero, Entity.GetAbsOrigin(hero), 1200) > 0 then
		largo_mem.in_fight_until = t + 2.0
		return false
	end
	local ctx = fight.context(hero, {}, nil, tag, push)
	return fight.largo_step(hero, ctx) == "song"
end

local invoker_mem = {
	hero = 0, want = nil, presses = nil, idx = 1, next_at = 0, invoked_at = nil,
	orbs_done_at = nil, retries = 0, pending_since = 0, last_seen = 0,
	meteor_at = -99, tornado_at = -99, last_invoke_ok = -99, last_orb_at = -99,
	wex_burst_until = 0, wall_turn_until = 0, forge_micro_at = 0, dumped = false,
	cast_at = {}, cd_until = {}, fail_until = {}, cast_broken = {}, ab_cache = nil, ab_cache_t = 0, ab_cache_h = 0,
	scepter_done = false, scepter_tries = 0, scepter_next_t = 0, shard_done = false, shard_tries = 0, shard_next_t = 0,
}

local INVOKER_DEFAULT_CD = {
	invoker_chaos_meteor    = 45,
	invoker_deafening_blast = 36,
	invoker_tornado         = 27,
	invoker_emp             = 27,
	invoker_sun_strike      = 24,
	invoker_ice_wall        = 23,
	invoker_cold_snap       = 18,
	invoker_alacrity        = 15,
	invoker_forge_spirit    = 27,
	invoker_ghost_walk      = 32,
}

local INVOKER_ORBS = { Q = "invoker_quas", W = "invoker_wex", E = "invoker_exort" }
local INVOKER_ORB_MODS = {
	Q = "modifier_invoker_quas_instance",
	W = "modifier_invoker_wex_instance",
	E = "modifier_invoker_exort_instance",
}
local INVOKER_SPELLS = {
	invoker_chaos_meteor    = { "E", "E", "W" },
	invoker_deafening_blast = { "Q", "W", "E" },
	invoker_tornado         = { "W", "W", "Q" },
	invoker_emp             = { "W", "W", "W" },
	invoker_sun_strike      = { "E", "E", "E" },
	invoker_ice_wall        = { "Q", "Q", "E" },
	invoker_cold_snap       = { "Q", "Q", "Q" },
	invoker_alacrity        = { "W", "W", "E" },
	invoker_forge_spirit    = { "E", "E", "Q" },
	invoker_ghost_walk      = { "Q", "Q", "W" },
}
fight.INVOKER_ALL_SPELLS = {
	"invoker_chaos_meteor", "invoker_deafening_blast", "invoker_tornado", "invoker_emp",
	"invoker_sun_strike", "invoker_ice_wall", "invoker_cold_snap", "invoker_alacrity",
	"invoker_forge_spirit", "invoker_ghost_walk",
}

local function inv_reset_mem(hidx)
	invoker_mem.hero = hidx or 0
	invoker_mem.want, invoker_mem.presses, invoker_mem.idx = nil, nil, 1
	invoker_mem.next_at, invoker_mem.invoked_at, invoker_mem.orbs_done_at = 0, nil, nil
	invoker_mem.retries, invoker_mem.pending_since = 0, 0
	invoker_mem.meteor_at, invoker_mem.tornado_at = -99, -99
	invoker_mem.last_invoke_ok, invoker_mem.last_orb_at = -99, -99
	invoker_mem.wex_burst_until, invoker_mem.wall_turn_until, invoker_mem.forge_micro_at = 0, 0, 0
	invoker_mem.cast_at = {}
	invoker_mem.cd_until = {}
	invoker_mem.fail_until = {}
	invoker_mem.cast_broken = {}
	invoker_mem.dumped = false
	invoker_mem.ab_cache, invoker_mem.ab_cache_t, invoker_mem.ab_cache_h = nil, 0, 0
	invoker_mem.scepter_done, invoker_mem.scepter_tries, invoker_mem.scepter_next_t = false, 0, 0
	invoker_mem.shard_done, invoker_mem.shard_tries, invoker_mem.shard_next_t = false, 0, 0
end

local function inv_ab_name(ab)
	if not ab then return nil end
	local ok, nm = pcall(Ability.GetName, ab)
	if ok and type(nm) == "string" and nm ~= "" then return nm end
	if Entity.GetUnitName then
		local ok2, nm2 = pcall(Entity.GetUnitName, ab)
		if ok2 and type(nm2) == "string" and nm2 ~= "" then return nm2 end
	end
	if Entity.GetClassName then
		local ok3, nm3 = pcall(Entity.GetClassName, ab)
		if ok3 and type(nm3) == "string" and nm3 ~= "" then return nm3 end
	end
	return nil
end

local function inv_safe_cast_pos(hero, ab, pos, push, tag)
	local ok = pcall(Ability.CastPosition, ab, pos, false, push, true, tag)
	if ok then return true end
	local player = Players.GetLocal()
	if not player then return false end
	return pcall(Player.PrepareUnitOrders, player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, pos, ab,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, false, false, push, true, tag)
end

local function inv_safe_cast_target(hero, ab, target, push, tag)
	local ok = pcall(Ability.CastTarget, ab, target, false, push, true, tag)
	if ok then return true end
	local player = Players.GetLocal()
	if not player then return false end
	return pcall(Player.PrepareUnitOrders, player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, target, Vector(0, 0, 0), ab,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, false, false, push, true, tag)
end


local function inv_valid_ab(ab)
	if not ab then return false end
	if Entity.IsAbility then
		local ok, res = pcall(Entity.IsAbility, ab)
		if not (ok and res) then return false end
	end
	local ok_c = pcall(Ability.GetCooldown, ab)
	return ok_c
end

local function inv_record_cast(canon, ab, t)
	invoker_mem.cast_at[canon] = t
	local cd_len = INVOKER_DEFAULT_CD[canon] or 20
	if inv_valid_ab(ab) then
		local ok, v = pcall(Ability.GetCooldownLength, ab)
		if ok and type(v) == "number" and v > 0 then cd_len = v end
	end
	invoker_mem.cd_until[canon] = t + math.max(1.5, cd_len * 0.72)
end

local function inv_get_invoke(hero)
	local ab = NPC.GetAbility(hero, "invoker_invoke") or NPC.GetAbility(hero, "invoker_invoke_dc")
	if inv_valid_ab(ab) then return ab end
	ab = NPC.GetAbilityByIndex(hero, 5)
	if inv_valid_ab(ab) then
		local nm = (Ability.GetName(ab) or ""):lower()
		if nm:find("invoke", 1, true) then return ab end
	end
	return nil
end

local function inv_canon(name)
	if not name or name == "" then return nil end
	return name:lower():gsub("_dc$", "")
end

local function inv_latency()
	if NetChannel and NetChannel.GetAvgLatency then
		local ok, v = pcall(NetChannel.GetAvgLatency)
		if ok and type(v) == "number" and v >= 0 and v < 0.6 then return v end
	end
	return 0.045
end

local function invoker_bar(hero)
	local mods = NPC.GetModifiers(hero) or {}
	local entries = {}
	for i = 1, #mods do
		local m = mods[i]
		local mn = (Modifier.GetName(m) or ""):lower()
		local letter
		if mn == INVOKER_ORB_MODS.Q then letter = "Q"
		elseif mn == INVOKER_ORB_MODS.W then letter = "W"
		elseif mn == INVOKER_ORB_MODS.E then letter = "E" end
		if letter then
			local ok_ct, ct = pcall(Modifier.GetCreationTime, m)
			entries[#entries + 1] = { l = letter, ct = (ok_ct and type(ct) == "number") and ct or i, idx = i }
		end
	end
	if #entries > 1 then
		table.sort(entries, function(a, b)
			if a.ct ~= b.ct then return a.ct < b.ct end
			return a.idx < b.idx
		end)
	end
	local list = {}
	local start_i = math.max(1, #entries - 2)
	for i = start_i, #entries do
		list[#list + 1] = entries[i].l
	end
	return list
end

local function invoker_bar_matches(bar, recipe)
	if not bar or #bar < 3 or not recipe then return false end
	local c = { Q = 0, W = 0, E = 0 }
	for i = #bar - 2, #bar do
		local o = bar[i]
		if o and c[o] ~= nil then c[o] = c[o] + 1 end
	end
	local r = { Q = 0, W = 0, E = 0 }
	for i = 1, 3 do r[recipe[i]] = r[recipe[i]] + 1 end
	return c.Q == r.Q and c.W == r.W and c.E == r.E
end

local function invoker_presses_full(recipe)
	local a, b, c = recipe[1], recipe[2], recipe[3]
	if a == b and b ~= c then return { a, c, b } end
	if b == c and a ~= b then return { b, a, c } end
	return { a, b, c }
end

local function invoker_minimal_orbs(cur, recipe)
	local need = { Q = 0, W = 0, E = 0 }
	for i = 1, 3 do need[recipe[i]] = need[recipe[i]] + 1 end
	local match_tail = 0
	for k = 3, 1, -1 do
		if k <= #cur then
			local tc = { Q = 0, W = 0, E = 0 }
			local ok = true
			for i = #cur - k + 1, #cur do
				local o = cur[i]
				if not o or not tc[o] then ok = false; break end
				tc[o] = tc[o] + 1
				if tc[o] > need[o] then ok = false; break end
			end
			if ok then match_tail = k; break end
		end
	end
	if match_tail == 0 then return invoker_presses_full(recipe) end
	local rem = { Q = need.Q, W = need.W, E = need.E }
	for i = #cur - match_tail + 1, #cur do
		local o = cur[i]
		rem[o] = rem[o] - 1
	end
	local presses = {}
	for i = 1, 3 do
		local o = recipe[i]
		if rem[o] > 0 then
			presses[#presses + 1] = o
			rem[o] = rem[o] - 1
		end
	end
	return presses
end

local function inv_orb_info(hero)
	local orbs, lv = {}, { Q = 0, W = 0, E = 0 }
	for letter, aname in pairs(INVOKER_ORBS) do
		local ab = NPC.GetAbility(hero, aname) or NPC.GetAbility(hero, aname .. "_dc")
		if inv_valid_ab(ab) then
			orbs[letter] = ab
			lv[letter] = Ability.GetLevel(ab) or 0
		end
	end
	return orbs, lv
end

local function inv_recipe_learned(recipe, lv)
	for i = 1, 3 do
		if (lv[recipe[i]] or 0) <= 0 then return false end
	end
	return true
end

local function inv_slots(hero)
	local d_ab, f_ab = NPC.GetAbilityByIndex(hero, 3), NPC.GetAbilityByIndex(hero, 4)
	local d_c = d_ab and inv_canon(inv_ab_name(d_ab)) or nil
	local f_c = f_ab and inv_canon(inv_ab_name(f_ab)) or nil
	if not (d_c and INVOKER_SPELLS[d_c]) or not (f_c and INVOKER_SPELLS[f_c]) then
		for i = 0, 23 do
			if i ~= 3 and i ~= 4 then
				local a = NPC.GetAbilityByIndex(hero, i)
				if a then
					local ok_h, hid = pcall(Ability.IsHidden, a)
					if not (ok_h and hid) then
						local c = inv_canon(inv_ab_name(a))
						if c and INVOKER_SPELLS[c] and c ~= d_c and c ~= f_c then
							if not (d_c and INVOKER_SPELLS[d_c]) then
								d_c, d_ab = c, a
							elseif not (f_c and INVOKER_SPELLS[f_c]) then
								f_c, f_ab = c, a
							end
						end
					end
				end
			end
		end
	end
	return d_c, f_c, d_ab, f_ab
end

local function inv_find_ability(hero, canon)
	local d_c, f_c, d_ab, f_ab = inv_slots(hero)
	if d_c == canon and d_ab then return d_ab, true, 3 end
	if f_c == canon and f_ab then return f_ab, true, 4 end
	local ab = NPC.GetAbility(hero, canon) or NPC.GetAbility(hero, canon .. "_dc")
	if inv_valid_ab(ab) then return ab, false, nil end
	local hidx = Entity.GetIndex(hero)
	local tc = os.clock()
	if invoker_mem.ab_cache_h ~= hidx or tc >= invoker_mem.ab_cache_t then
		local map = {}
		for i = 0, 23 do
			local a = NPC.GetAbilityByIndex(hero, i)
			if inv_valid_ab(a) then
				local c = inv_canon(Ability.GetName(a))
				if c and INVOKER_SPELLS[c] then map[c] = a end
			end
		end
		if Abilities and Abilities.GetAll then
			local ok_all, all_abs = pcall(Abilities.GetAll)
			if ok_all and type(all_abs) == "table" then
				for i = 1, #all_abs do
					local a = all_abs[i]
					if a and Entity.GetOwner(a) == hero and inv_valid_ab(a) then
						local c = inv_canon(inv_ab_name(a))
						if c and INVOKER_SPELLS[c] and not map[c] then
							map[c] = a
						end
					end
				end
			end
		end
		invoker_mem.ab_cache, invoker_mem.ab_cache_t, invoker_mem.ab_cache_h = map, tc + 1.5, hidx
	end
	local cached = invoker_mem.ab_cache and invoker_mem.ab_cache[canon] or nil
	if inv_valid_ab(cached) then return cached, false, nil end
	return nil, false, nil
end

local function inv_spell_cd(canon, ab, t)
	if ab and inv_valid_ab(ab) then
		local ok, cd = pcall(Ability.GetCooldown, ab)
		if ok and type(cd) == "number" then
			if cd > 0.15 then
				invoker_mem.cd_until[canon] = t + cd
			elseif cd <= 0.05 and t - (invoker_mem.cast_at[canon] or -99) > 1.0 then
				invoker_mem.cd_until[canon] = 0
			end
			return cd
		end
	end
	return math.max(0, (invoker_mem.cd_until[canon] or 0) - t)
end

local function inv_spell_allowed(canon, allow_fn)
	if allow_fn then
		if allow_fn(canon) == false then return false end
		return true
	end
	local ok1, v1 = pcall(Config.ReadInt, "dc_standalone_combo", "spell:" .. canon, 1)
	if ok1 and v1 == 0 then return false end
	local ok2, v2 = pcall(Config.ReadInt, "dc_standalone_combo", "spell:" .. canon .. "_dc", 1)
	if ok2 and v2 == 0 then return false end
	return true
end

local function inv_is_invis(hero)
	return NPC.HasModifier(hero, "modifier_invoker_ghost_walk_self")
		or NPC.HasState(hero, Enum.ModifierState.MODIFIER_STATE_INVISIBLE)
end

local function inv_has_quas_scepter(hero, iw_ab)
	if not hero or not NPC.HasScepter(hero) then return false end
	if iw_ab then
		local vcr = Ability.GetLevelSpecialValueFor(iw_ab, "vector_cast_range", 1) or 0
		if vcr > 0 then return true end
		local ok_b, beh = pcall(Ability.GetBehavior, iw_ab, false)
		local vb = Enum and Enum.AbilityBehavior and Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING
		if ok_b and type(beh) == "number" and type(vb) == "number" and vb > 0 and has(beh, vb) then
			return true
		end
	end
	return false
end

local function inv_has_cataclysm(hero, ss_ab)
	if not hero or not NPC.HasScepter(hero) or not ss_ab then return false end
	if (Ability.GetLevelSpecialValueFor(ss_ab, "cataclysm_count", 1) or 0) > 0 then return true end
	local beh = Ability.GetBehavior(ss_ab, false) or Ability.GetBehavior(ss_ab) or 0
	return has(beh, B_UNIT)
end

local function inv_hero_forward(hero)
	local ok, rot = pcall(Entity.GetRotation, hero)
	if ok and rot and rot.GetForward then
		local ok_f, fwd = pcall(rot.GetForward, rot)
		if ok_f and fwd then
			local len = math.sqrt(fwd.x * fwd.x + fwd.y * fwd.y)
			if len > 0.001 then return fwd.x / len, fwd.y / len end
		end
	end
	return nil, nil
end

local function inv_clamp_pos(hx, hy, tx, ty, max_r, z)
	local dx, dy = tx - hx, ty - hy
	local d = math.sqrt(dx * dx + dy * dy)
	if max_r > 0 and d > max_r and d > 1 then
		return Vector(hx + dx / d * max_r, hy + dy / d * max_r, z)
	end
	return Vector(tx, ty, z)
end

local function inv_count_forged(hero)
	local team = Entity.GetTeamNum(hero)
	local list = {}
	for _, npc in ipairs(fight.world()) do
		if npc ~= hero and Entity.IsAlive(npc) and Entity.GetTeamNum(npc) == team then
			local nm = (NPC.GetUnitName(npc) or ""):lower()
			if nm:find("forged_spirit", 1, true) then
				list[#list + 1] = npc
			end
		end
	end
	return list
end

local function inv_micro_forges(hero, ctx, t)
	if not ctx.focus or t < (invoker_mem.forge_micro_at or 0) then return end
	invoker_mem.forge_micro_at = t + 0.55
	local forges = inv_count_forged(hero)
	if #forges == 0 then return end
	local player = ctx.player or Players.GetLocal()
	if not player then return end
	local tgt = ctx.focus.npc
	for i = 1, #forges do
		local f = forges[i]
		if not NPC.IsAttacking(f) then
			pcall(Player.AttackTarget, player, f, tgt, false, false, true, ctx.tag)
		end
	end
end

local function inv_eval_cast(hero, canon, ab, ctx, do_cast)
	local t = GameRules.GetGameTime()
	local hx, hy = origin(hero)
	local hz = Entity.GetAbsOrigin(hero).z
	local units = ctx.units or {}
	local bonus = NPC.GetCastRangeBonus(hero) or 0
	local push = ctx.push == true

	if canon == "invoker_ghost_walk" then
		if inv_is_invis(hero) then return false, 0 end
		local near = fight.nearest(hx, hy, units)
		if (ctx.hp or 1) > 0.30 or not near or dist(hx, hy, near.x, near.y) > 580 then return false, 0 end
		if do_cast and ab then
			Ability.CastNoTarget(ab, false, push, true, ctx.tag)
			mark(ab)
			inv_record_cast(canon, ab, t)
			invoker_mem.wex_burst_until = t + 0.95
			return true, 0.05
		end
		return true, 1000
	end

	if #units == 0 then return false, 0 end
	local near = fight.nearest(hx, hy, units)
	local near_d = near and dist(hx, hy, near.x, near.y) or 9999

	if canon == "invoker_forge_spirit" then
		if near_d > 1600 then return false, 0 end
		local forges = inv_count_forged(hero)
		local _, lv = inv_orb_info(hero)
		local cap = (lv.Q >= 4 and lv.E >= 4) and 2 or 1
		if #forges >= cap then return false, 0 end
		if do_cast and ab then
			Ability.CastNoTarget(ab, false, push, true, ctx.tag)
			mark(ab)
			inv_record_cast(canon, ab, t)
			return true, 0.05
		end
		return true, (#forges == 0 and 92 or 66)
	elseif canon == "invoker_alacrity" then
		if near_d > 1600 then return false, 0 end
		local tgt = nil
		if not NPC.HasModifier(hero, "modifier_invoker_alacrity") then
			tgt = hero
		else
			local team = Entity.GetTeamNum(hero)
			local ok_a, allies = pcall(Heroes.InRadius, Vector(hx, hy, hz), 650 + bonus, team, Enum.TeamType.TEAM_FRIEND, true, true)
			if ok_a and type(allies) == "table" then
				for i = 1, #allies do
					local a = allies[i]
					if a ~= hero and Entity.IsAlive(a) and not NPC.IsIllusion(a) and not NPC.HasModifier(a, "modifier_invoker_alacrity") then
						tgt = a; break
					end
				end
			end
		end
		if not tgt then return false, 0 end
		if do_cast and ab then
			Ability.CastTarget(ab, tgt, false, push, true, ctx.tag)
			mark(ab)
			inv_record_cast(canon, ab, t)
			return true, 0.05
		end
		return true, (tgt == hero and 94 or 74)
	elseif canon == "invoker_chaos_meteor" then
		local range = math.max(ab and Ability.GetCastRange(ab) or 700, 700) + bonus
		local x, y, score, hits = fight.best_line(hx, hy, units, 275, math.min(range + 500, 1250), 300, 1.15, ctx.focus)
		if not x or hits <= 0 then
			x, y, score, hits = fight.best_circle(hx, hy, units, 275, range, 1.15, ctx.focus)
		end
		if not x or hits <= 0 then return false, 0 end
		if hits < 2 and score < 2.0 and not ctx.big and (ctx.mana or 1) < 0.25 then return false, 0 end
		if do_cast and ab then
			local cp = inv_clamp_pos(hx, hy, x, y, math.max(300, range - 25), hz)
			Ability.CastPosition(ab, cp, false, push, true, ctx.tag)
			mark(ab)
			inv_record_cast(canon, ab, t)
			invoker_mem.meteor_at = t
			return true, 0.05
		end
		local prio = 88 + math.min(18, hits * 3) + ((t - (invoker_mem.tornado_at or -99) <= 2.3) and 14 or 0)
		return true, prio
	elseif canon == "invoker_deafening_blast" then
		local range = math.max(ab and Ability.GetCastRange(ab) or 1000, 950) + bonus
		local x, y, score, hits = fight.best_line(hx, hy, units, 250, math.min(range, 1100), 1100, 0.15, ctx.focus)
		if not x or hits <= 0 then return false, 0 end
		local post_meteor = (t - (invoker_mem.meteor_at or -99)) <= 2.4
		local close_n = 0
		for i = 1, #units do
			if dist(hx, hy, units[i].x, units[i].y) <= 460 then close_n = close_n + 1 end
		end
		local peel = close_n >= 2 or ((ctx.hp or 1) < 0.55 and close_n >= 1)
		if not post_meteor and not peel and hits < 2 and score < 2.0 and not ctx.big and (ctx.mana or 1) < 0.25 then return false, 0 end
		if do_cast and ab then
			local cp = inv_clamp_pos(hx, hy, x, y, math.max(300, range - 25), hz)
			Ability.CastPosition(ab, cp, false, push, true, ctx.tag)
			mark(ab)
			inv_record_cast(canon, ab, t)
			return true, 0.05
		end
		local prio = post_meteor and 112 or (peel and 85 or (70 + math.min(14, hits * 2)))
		return true, prio
	elseif canon == "invoker_emp" then
		local ok_r, cr = false, 0
		if ab then ok_r, cr = pcall(Ability.GetCastRange, ab) end
		local range = math.max((ok_r and cr) or 950, 950) + bonus
		local x, y, score, hits = fight.best_circle(hx, hy, units, 600, range, 1.35, ctx.focus)
		if not x or hits <= 0 then return false, 0 end
		local post_torn = (t - (invoker_mem.tornado_at or -99)) <= 2.2
		if not post_torn and hits < 2 and score < 2.2 and (ctx.mana or 1) > 0.72 and not ctx.big then return false, 0 end
		if do_cast and ab then
			local cp = inv_clamp_pos(hx, hy, x, y, math.max(400, range - 20), hz)
			if inv_safe_cast_pos(hero, ab, cp, push, ctx.tag) then
				pcall(mark, ab)
				inv_record_cast(canon, ab, t)
				return true, 0.05
			end
			invoker_mem.cast_broken[canon] = true
			return false, 0
		end
		local prio = post_torn and 98 or (74 + math.min(16, hits * 2) + ((ctx.mana or 1) < 0.55 and 12 or 0))
		return true, prio
	elseif canon == "invoker_tornado" then
		local meteor_hot = (t - (invoker_mem.meteor_at or -99)) < 2.2
		if meteor_hot and (ctx.hp or 1) > 0.38 then return false, 0 end
		local ok_r, cr = false, 0
		if ab then ok_r, cr = pcall(Ability.GetCastRange, ab) end
		local range = math.max((ok_r and cr) or 1400, 1200) + bonus
		local eff_len = math.min(2000, range)
		local x, y, score, hits = fight.best_line(hx, hy, units, 200, eff_len, 1000, 0.15, ctx.focus)
		if not x or (hits < 2 and score < 2.2 and not ctx.big and (ctx.hp or 1) > 0.45) then return false, 0 end
		if do_cast and ab then
			local cp = inv_clamp_pos(hx, hy, x, y, math.max(400, eff_len - 80), hz)
			if inv_safe_cast_pos(hero, ab, cp, push, ctx.tag) then
				pcall(mark, ab)
				inv_record_cast(canon, ab, t)
				invoker_mem.tornado_at = t
				return true, 0.05
			end
			invoker_mem.cast_broken[canon] = true
			return false, 0
		end
		local prio = ((ctx.hp or 1) < 0.45 and near_d < 420) and 92 or (72 + math.min(14, hits * 2))
		return true, prio
	elseif canon == "invoker_sun_strike" then
		local is_cata = ab and inv_has_cataclysm(hero, ab) and (ctx.heroes or 0) >= 1
		if is_cata then
			if do_cast and ab then
				Ability.CastTarget(ab, hero, false, push, true, ctx.tag)
				mark(ab)
				inv_record_cast(canon, ab, t)
				return true, 0.05
			end
			return true, 96
		end
		local best_u, best_sc = nil, -1
		for i = 1, #units do
			local u = units[i]
			local spd = math.sqrt((u.vx or 0) ^ 2 + (u.vy or 0) ^ 2)
			local sc = u.weight + (u.big and 3 or 0) + (spd < 85 and 2.2 or 0)
			if disabled(u.npc) or NPC.HasModifier(u.npc, "modifier_invoker_tornado") or NPC.HasModifier(u.npc, "modifier_invoker_ice_wall_slow_debuff") then
				sc = sc + 4.5
			end
			if sc > best_sc then best_sc, best_u = sc, u end
		end
		local x, y, score, hits = fight.best_circle(hx, hy, units, 180, 2000, 1.35, best_u or ctx.focus)
		if not x or hits <= 0 then return false, 0 end
		if not ctx.big and hits < 2 and score < 1.8 and (ctx.mana or 1) < 0.45 then return false, 0 end
		if do_cast and ab then
			if inv_safe_cast_pos(hero, ab, Vector(x, y, hz), push, ctx.tag) then
				pcall(mark, ab)
				inv_record_cast(canon, ab, t)
				return true, 0.05
			end
			invoker_mem.cast_broken[canon] = true
			return false, 0
		end
		local post_torn = (t - (invoker_mem.tornado_at or -99)) <= 2.3
		return true, (post_torn and 88 or (68 + (ctx.big and 10 or 0)))
	elseif canon == "invoker_ice_wall" then
		if ab and inv_has_quas_scepter(hero, ab) then
			local vcr = math.max(Ability.GetLevelSpecialValueFor(ab, "vector_cast_range", 1) or 900, 700) + bonus
			local x, y, score, hits = fight.best_circle(hx, hy, units, 260, vcr, 0.25, ctx.focus)
			if not x or (hits < 2 and score < 2.5 and not ctx.big) then return false, 0 end
			if do_cast then
				local player = ctx.player or Players.GetLocal()
				if not player then return false, 0 end
				local sp = inv_clamp_pos(hx, hy, x, y, vcr - 30, hz)
				local dx, dy = sp.x - hx, sp.y - hy
				local dl = math.sqrt(dx * dx + dy * dy)
				if dl < 1 then dx, dy, dl = 1, 0, 1 end
				local ep = Vector(sp.x + dx / dl * 550, sp.y + dy / dl * 550, hz)
				Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION, nil, ep, ab,
					Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, false, false, push, true, ctx.tag)
				Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, sp, ab,
					Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, false, false, push, true, ctx.tag)
				mark(ab)
				inv_record_cast(canon, ab, t)
				return true, 0.05
			end
			return true, 76
		end
		local close_n, cx, cy, tw = 0, 0, 0, 0
		for i = 1, #units do
			local u = units[i]
			local d = dist(hx, hy, u.x, u.y)
			if d <= 520 then
				close_n = close_n + 1
				cx, cy = cx + u.x * u.weight, cy + u.y * u.weight
				tw = tw + u.weight
			end
		end
		if close_n == 0 then return false, 0 end
		cx, cy = cx / math.max(0.01, tw), cy / math.max(0.01, tw)
		if not do_cast then
			return true, (84 + math.min(18, close_n * 3))
		end
		if not ab then return false, 0 end
		local fx, fy = inv_hero_forward(hero)
		local dx, dy = cx - hx, cy - hy
		local dl = math.sqrt(dx * dx + dy * dy)
		local facing_ok = true
		if fx and dl > 10 then
			facing_ok = (fx * (dx / dl) + fy * (dy / dl)) >= 0.45
		end
		if not facing_ok and not ctx.kiting and t >= (invoker_mem.wall_turn_until or 0) then
			local player = ctx.player or Players.GetLocal()
			if player then
				local step_p = Vector(hx + dx / dl * 55, hy + dy / dl * 55, hz)
				Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, step_p, nil,
					Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, false, false, push, true, ctx.tag)
				invoker_mem.wall_turn_until = t + 0.16
				return true, 0.09
			end
		end
		Ability.CastNoTarget(ab, false, push, true, ctx.tag)
		mark(ab)
		inv_record_cast(canon, ab, t)
		return true, 0.05
	elseif canon == "invoker_cold_snap" then
		local ok_r, cr = false, 0
		if ab then ok_r, cr = pcall(Ability.GetCastRange, ab) end
		local range = math.max((ok_r and cr) or 1000, 950) + bonus
		local u = fight.best_unit(hx, hy, units, range, 0, ctx.focus, true)
		if not u or (not u.big and not u.hero and u.hp < attack_damage(hero) * 1.2) then return false, 0 end
		if do_cast and ab then
			if inv_safe_cast_target(hero, ab, u.npc, push, ctx.tag) then
				pcall(mark, ab)
				inv_record_cast(canon, ab, t)
				return true, 0.05
			end
			invoker_mem.cast_broken[canon] = true
			return false, 0
		end
		return true, ((u.big or u.hero) and 90 or 76)
	end
	return false, 0
end

function fight.invoker_auto_orbs(hero, tag, push)
	if not hero or not Entity.IsAlive(hero) then return false end
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if not hname:find("invoker", 1, true) then return false end
	if invoker_mem.want or __hero_channel_like(hero) or NPC.HasState(hero, SILENCED) then return false end
	local t = GameRules.GetGameTime()
	if t - (invoker_mem.last_invoke_ok or -99) < 0.45 then return false end
	local orbs, lv = inv_orb_info(hero)
	local d_c, f_c, d_ab, f_ab = inv_slots(hero)
	local d_need = (not d_c) or d_c:find("empty", 1, true) ~= nil or (d_ab and inv_spell_cd(d_c, d_ab, t) > 2.0)
	local f_need = (not f_c) or f_c:find("empty", 1, true) ~= nil or (f_ab and inv_spell_cd(f_c, f_ab, t) > 2.0)
	if (d_need or f_need) and not inv_is_invis(hero) then
		local invoke_ab = inv_get_invoke(hero)
		if invoke_ab then
			local ok_cd, icd = pcall(Ability.GetCooldown, invoke_ab)
			local ok_ca, ica = pcall(Ability.IsCastable, invoke_ab, NPC.GetMana(hero) or 0)
			if ok_cd and (icd or 0) <= 0.05 and ok_ca and ica and not Ability.IsHidden(invoke_ab) then
				local PRE_ORDER = { "invoker_chaos_meteor", "invoker_deafening_blast", "invoker_alacrity", "invoker_forge_spirit", "invoker_ice_wall", "invoker_cold_snap", "invoker_tornado", "invoker_emp", "invoker_sun_strike" }
				for i = 1, #PRE_ORDER do
					local cand = PRE_ORDER[i]
					local cand_ab = inv_find_ability(hero, cand)
					if cand ~= d_c and cand ~= f_c and cand_ab and not invoker_mem.cast_broken[cand]
						and inv_spell_cd(cand, cand_ab, t) <= 0.15
						and t >= (invoker_mem.fail_until[cand] or 0)
						and inv_recipe_learned(INVOKER_SPELLS[cand], lv) and inv_spell_allowed(cand, nil) then
						local cur = invoker_bar(hero)
						invoker_mem.want = cand
						invoker_mem.presses = invoker_minimal_orbs(cur, INVOKER_SPELLS[cand])
						invoker_mem.idx = 1
						invoker_mem.invoked_at = nil
						invoker_mem.orbs_done_at = nil
						invoker_mem.retries = 0
						invoker_mem.pending_since = t
						invoker_mem.next_at = t
						fight.invoker_fast_tick(hero, tag, false)
						return true
					end
				end
			end
		end
	end
	if t - (invoker_mem.last_orb_at or -99) < 0.07 then return false end
	local desired
	local hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
	if t < (invoker_mem.wex_burst_until or 0) and lv.W > 0 then
		desired = "W"
	elseif inv_is_invis(hero) then
		if lv.W > 0 then desired = "W" end
	elseif NPC.IsAttacking(hero) and lv.E > 0 then
		desired = "E"
	elseif hp < 0.65 and lv.Q > 0 then
		desired = "Q"
	elseif NPC.IsRunning(hero) and lv.W > 0 then
		desired = "W"
	elseif lv.E > 0 then
		desired = "E"
	elseif lv.W > 0 then
		desired = "W"
	elseif lv.Q > 0 then
		desired = "Q"
	end
	if not desired or not orbs[desired] then return false end
	local cur = invoker_bar(hero)
	local same = 0
	for i = 1, #cur do if cur[i] == desired then same = same + 1 end end
	if same >= 3 then return false end
	if Ability.IsCastable(orbs[desired], NPC.GetMana(hero)) then
		Ability.CastNoTarget(orbs[desired], false, false, true, tag or "dc_inv_orb")
		invoker_mem.last_orb_at = t
		return true
	end
	return false
end

function fight.invoker_fast_tick(hero, tag, push)
	if not hero or not Entity.IsAlive(hero) then return false end
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if not hname:find("invoker", 1, true) then return false end
	local t = GameRules.GetGameTime()
	local hidx = Entity.GetIndex(hero)
	if invoker_mem.last_seen > t + 30 or invoker_mem.hero ~= hidx then
		inv_reset_mem(hidx)
	end
	invoker_mem.last_seen = t
	local want = invoker_mem.want
	if not want then return false end
	local function fail_want(reason)
		local d_c, f_c = inv_slots(hero)
		local iab = inv_get_invoke(hero)
		local inm = iab and Ability.GetName(iab) or "nil"
		local ok_cd, icd = false, -1
		local ok_ca, ica = false, false
		if iab then
			ok_cd, icd = pcall(Ability.GetCooldown, iab)
			ok_ca, ica = pcall(Ability.IsCastable, iab, NPC.GetMana(hero) or 0)
		end
		local bar_s = table.concat(invoker_bar(hero), "")
		log("invoker invoke FAIL:", want:gsub("^invoker_", ""), "why=" .. tostring(reason),
			"d=" .. tostring(d_c), "f=" .. tostring(f_c), "inv=" .. tostring(inm),
			"cd=" .. string.format("%.1f", ok_cd and (icd or 0) or -1), "cast=" .. tostring(ok_ca and ica), "bar=" .. bar_s)
		if reason == "slot_timeout" and ok_cd and (icd or 0) > 0.5 and d_c == nil then
			invoker_mem.cast_broken[want] = true
		end
		invoker_mem.fail_until[want] = t + 6.0
		invoker_mem.want, invoker_mem.presses, invoker_mem.idx, invoker_mem.invoked_at, invoker_mem.orbs_done_at = nil, nil, 1, nil, nil
		invoker_mem.retries = 0
		return false
	end
	if NPC.HasState(hero, SILENCED) or NPC.IsStunned(hero) or NPC.HasState(hero, HEXED) then
		invoker_mem.want = nil
		return false
	end
	local d_c, f_c = inv_slots(hero)
	if d_c == want or f_c == want then
		invoker_mem.want, invoker_mem.presses, invoker_mem.idx, invoker_mem.invoked_at, invoker_mem.orbs_done_at = nil, nil, 1, nil, nil
		invoker_mem.retries = 0
		invoker_mem.fail_until[want] = nil
		invoker_mem.last_invoke_ok = t
		return false
	end
	if t - (invoker_mem.pending_since or 0) > 1.45 then
		return fail_want("deadline")
	end
	if t < (invoker_mem.next_at or 0) then return true end
	local orbs, lv = inv_orb_info(hero)
	local recipe = INVOKER_SPELLS[want]
	if not recipe or not inv_recipe_learned(recipe, lv) then
		invoker_mem.want = nil
		return false
	end
	local lat = inv_latency()
	if not invoker_mem.invoked_at then
		if invoker_mem.presses and invoker_mem.idx <= #invoker_mem.presses then
			local letter = invoker_mem.presses[invoker_mem.idx]
			local orb = orbs[letter]
			if orb and Ability.IsCastable(orb, NPC.GetMana(hero)) then
				Ability.CastNoTarget(orb, false, false, true, tag or "dc_inv_orb")
				invoker_mem.last_orb_at = t
				local is_last = (invoker_mem.idx == #invoker_mem.presses)
				local same_next = (not is_last) and (invoker_mem.presses[invoker_mem.idx + 1] == letter)
				invoker_mem.idx = invoker_mem.idx + 1
				invoker_mem.next_at = t + (is_last and 0.025 or (same_next and 0.036 or 0.018))
			else
				invoker_mem.next_at = t + 0.04
			end
			return true
		end
		if not invoker_bar_matches(invoker_bar(hero), recipe) then
			if not invoker_mem.orbs_done_at then
				invoker_mem.orbs_done_at = t
			end
			if t < invoker_mem.orbs_done_at + math.max(0.085, lat + 0.055) then
				return true
			end
			if (invoker_mem.retries or 0) < 2 then
				invoker_mem.retries = (invoker_mem.retries or 0) + 1
				invoker_mem.presses = invoker_presses_full(recipe)
				invoker_mem.idx = 1
				invoker_mem.orbs_done_at = nil
				invoker_mem.next_at = t
				return true
			end
			return fail_want("bar_mismatch")
		end
		local invoke_ab = inv_get_invoke(hero)
		local ok_cd, icd = false, 99
		local ok_ca, ica = false, false
		if invoke_ab then
			ok_cd, icd = pcall(Ability.GetCooldown, invoke_ab)
			ok_ca, ica = pcall(Ability.IsCastable, invoke_ab, NPC.GetMana(hero) or 0)
		end
		if not invoke_ab or not ok_cd or (icd or 0) > 0.05 or not (ok_ca and ica) then
			return fail_want("inv_uncastable")
		end
		Ability.CastNoTarget(invoke_ab, false, false, true, tag or "dc_inv")
		mark(invoke_ab)
		invoker_mem.invoked_at = t
		invoker_mem.next_at = t + math.max(0.08, lat + 0.05)
		return true
	end
	if t >= invoker_mem.invoked_at + math.max(0.32, lat * 2.5 + 0.18) then
		return fail_want("slot_timeout")
	end
	return true
end

function fight.invoker_step(hero, ctx, allow_fn)
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if not hname:find("invoker", 1, true) then return false end
	if NPC.HasState(hero, SILENCED) or NPC.IsStunned(hero) or NPC.HasState(hero, HEXED) then return false end
	local t = GameRules.GetGameTime()
	local hidx = Entity.GetIndex(hero)
	if invoker_mem.last_seen > t + 30 or invoker_mem.hero ~= hidx then
		inv_reset_mem(hidx)
	end
	invoker_mem.last_seen = t

	if invoker_mem.want and ctx.dodge_only and ctx.hp < 0.40 and invoker_mem.want ~= "invoker_ghost_walk" then
		invoker_mem.want, invoker_mem.presses, invoker_mem.idx, invoker_mem.invoked_at, invoker_mem.orbs_done_at = nil, nil, 1, nil, nil
	end
	if invoker_mem.want then
		if fight.invoker_fast_tick(hero, ctx.tag, ctx.push) then
			return "invoke", 0.03
		end
	end

	if not ctx.dodge_only then
		inv_micro_forges(hero, ctx, t)
	end

	local _, lv = inv_orb_info(hero)
	local invoke_ab = inv_get_invoke(hero)
	local mana = NPC.GetMana(hero) or 0
	local inv_ready = false
	local inv_mana = 0
	if invoke_ab then
		local ok_cd, icd = pcall(Ability.GetCooldown, invoke_ab)
		local ok_mc, imc = pcall(Ability.GetManaCost, invoke_ab)
		local ok_ca, ica = pcall(Ability.IsCastable, invoke_ab, mana)
		inv_ready = ok_cd and (icd or 0) <= 0.05 and ok_ca and ica and not Ability.IsHidden(invoke_ab)
		inv_mana = (ok_mc and imc) or 0
	end

	local candidates = ctx.dodge_only and { "invoker_ghost_walk" } or fight.INVOKER_ALL_SPELLS
	local best_canon, best_ab, best_in_slot, best_score = nil, nil, false, -1

	for i = 1, #candidates do
		local canon = candidates[i]
		local recipe = INVOKER_SPELLS[canon]
		if recipe and not invoker_mem.cast_broken[canon] and inv_recipe_learned(recipe, lv) and inv_spell_allowed(canon, allow_fn) then
			if t - (invoker_mem.cast_at[canon] or -99) >= 0.45 then
				local ab, in_slot = inv_find_ability(hero, canon)
				local can_use = false
				if in_slot and ab then
					local ok_r, rdy = pcall(ready, hero, ab)
					if ok_r then
						can_use = rdy == true
					else
						can_use = t >= (invoker_mem.cd_until[canon] or 0) and mana >= 100
					end
				elseif inv_ready and t >= (invoker_mem.fail_until[canon] or 0) then
					if ab then
						local cd = inv_spell_cd(canon, ab, t)
						local ok_mc, mc = pcall(Ability.GetManaCost, ab)
						can_use = cd <= 0.15 and mana >= (((ok_mc and mc) or 0) + inv_mana)
					else
						can_use = false
					end
				end
				if can_use then
					local ok_eval, sc = inv_eval_cast(hero, canon, ab, ctx, false)
					if ok_eval and sc > 0 then
						local total = sc + (in_slot and 38 or 0)
						if total > best_score then
							best_canon, best_ab, best_in_slot, best_score = canon, ab, in_slot, total
						end
					end
				end
			end
		end
	end

	if not best_canon then
		if not ctx.dodge_only then
			fight.invoker_auto_orbs(hero, ctx.tag, ctx.push)
		end
		return false
	end

	if best_in_slot and best_ab then
		local fired, cp = inv_eval_cast(hero, best_canon, best_ab, ctx, true)
		if fired then
			log("invoker cast:", best_canon:gsub("^invoker_", ""))
			return "cast", cp or 0.05
		end
		return false
	end

	local recipe = INVOKER_SPELLS[best_canon]
	local cur = invoker_bar(hero)
	local presses = invoker_minimal_orbs(cur, recipe)
	invoker_mem.want = best_canon
	invoker_mem.presses = presses
	invoker_mem.idx = 1
	invoker_mem.invoked_at = nil
	invoker_mem.orbs_done_at = nil
	invoker_mem.retries = 0
	invoker_mem.pending_since = t
	invoker_mem.next_at = t
	log("invoker invoke:", best_canon:gsub("^invoker_", ""), "orbs=" .. tostring(#presses))
	fight.invoker_fast_tick(hero, ctx.tag, ctx.push)
	return "invoke", 0.03
end

function fight.kotl_check_release(hero, units, tag, push, danger_fn)
	if not hero or not Entity.IsAlive(hero) then return false end
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if not hname:find("keeper_of_the_light", 1, true) then return false end
	if not NPC.IsChannellingAbility(hero) then return false end
	local rel = NPC.GetAbility(hero, "keeper_of_the_light_illuminate_end")
		or NPC.GetAbility(hero, "keeper_of_the_light_spirit_form_illuminate_end")
	if not rel or Ability.IsHidden(rel) or not ready(hero, rel) then return false end
	local hx, hy = origin(hero)
	local hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
	local in_hazard = danger_fn and (danger_fn(hx, hy) or 0) > 0
	local swarmed = false
	if hp < 0.58 and units then
		for i = 1, #units do
			if dist(hx, hy, units[i].x, units[i].y) <= 270 then swarmed = true; break end
		end
	end
	if in_hazard or swarmed then
		Ability.CastNoTarget(rel, false, push == true, true, tag or "dc_kotl")
		mark(rel)
		return true
	end
	return false
end

local bex_mem = { last_seen = 0, engorge_spit_at = 0, shriek_t = 0, shriek_dx = 0, shriek_dy = 0, shriek_mass = false }

local function bex_is_boss(u)
	if not u then return false end
	if u.hero then return true end
	if NPC.IsBoss and NPC.IsBoss(u.npc) then return true end
	local un = u.name
	if un and (un:find("_automaton$") or un:find("cogliacci", 1, true) or un:find("_boss_", 1, true)) then
		return true
	end
	return false
end

local function bex_get_ab(hero, base)
	return NPC.GetAbility(hero, base) or NPC.GetAbility(hero, base .. "_dc")
end

local function bex_in_mass(hero)
	local eng = bex_get_ab(hero, "bex_engorge")
	if eng and (Ability.GetLevel(eng) or 0) > 0 and not Ability.IsHidden(eng) then
		return true
	end
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		if mn:find("howling", 1, true) then return true end
	end
	return false
end

local function bex_is_mad(npc)
	return NPC.HasModifier(npc, "modifier_bex_madness_mad")
		or NPC.HasModifier(npc, "modifier_bex_mad")
		or NPC.HasModifier(npc, "modifier_bex_mouth_of_madness_mad")
end

local function bex_allowed(ab, base, allow_fn)
	local nm = ab and Ability.GetName(ab) or base
	if allow_fn then
		if allow_fn(nm) == false or allow_fn(base) == false then return false end
		return true
	end
	local ok1, v1 = pcall(Config.ReadInt, "dc_standalone_combo", "spell:" .. nm, 1)
	if ok1 and v1 == 0 then return false end
	if nm ~= base then
		local ok2, v2 = pcall(Config.ReadInt, "dc_standalone_combo", "spell:" .. base, 1)
		if ok2 and v2 == 0 then return false end
	end
	return true
end

function fight.bex_check_shriek_stop(hero, units, tag, push, danger_fn)
	if not hero or not Entity.IsAlive(hero) then return false end
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if not hname:find("bex", 1, true) then return false end
	if not NPC.IsChannellingAbility(hero) then return false end
	local stop = bex_get_ab(hero, "bex_shriek_stop")
	if not stop or Ability.IsHidden(stop) or not ready(hero, stop) then return false end
	local hx, hy = origin(hero)
	local hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
	local in_hazard = danger_fn and (danger_fn(hx, hy) or 0) > 0
	if hp <= 0.26 or in_hazard then
		Ability.CastNoTarget(stop, false, push == true, true, tag or "dc_bex")
		mark(stop)
		log("bex: shriek_stop (danger/low hp=" .. string.format("%.0f%%", hp * 100) .. ")")
		return true
	end
	local dt = GameRules.GetGameTime() - (bex_mem.shriek_t or 0)
	if dt >= 0 and dt < 0.35 then return false end
	local mass_now = bex_in_mass(hero) or bex_mem.shriek_mass
	local cnt = 0
	if units then
		if mass_now then
			for i = 1, #units do
				local u = units[i]
				if not u.immune and dist(hx, hy, u.x, u.y) <= 570 then cnt = cnt + 1 end
			end
		else
			local fdx, fdy = 0, 0
			local ok_r, rot = pcall(Entity.GetRotation, hero)
			if ok_r and rot and rot.GetForward then
				local ok_f, fwd = pcall(rot.GetForward, rot)
				if ok_f and fwd then
					local fl = math.sqrt((fwd.x or 0) * (fwd.x or 0) + (fwd.y or 0) * (fwd.y or 0))
					if fl > 0.01 then fdx, fdy = fwd.x / fl, fwd.y / fl end
				end
			end
			if fdx == 0 and fdy == 0 then
				fdx, fdy = bex_mem.shriek_dx or 0, bex_mem.shriek_dy or 0
			end
			local has_dir = (fdx ~= 0 or fdy ~= 0)
			for i = 1, #units do
				local u = units[i]
				if not u.immune then
					local rx, ry = u.x - hx, u.y - hy
					local d = math.sqrt(rx * rx + ry * ry)
					if d <= 880 then
						if not has_dir or d <= 220 then
							cnt = cnt + 1
						else
							local along = rx * fdx + ry * fdy
							local side = math.abs(rx * fdy - ry * fdx)
							if along >= -40 and along <= 880 and side <= 260 + (u.hull or 24) * 0.5 then
								cnt = cnt + 1
							end
						end
					end
				end
			end
		end
	end
	if cnt == 0 then
		Ability.CastNoTarget(stop, false, push == true, true, tag or "dc_bex")
		mark(stop)
		log("bex: shriek_stop (cnt=0 hp=" .. string.format("%.0f%%", hp * 100) .. ")")
		return true
	end
	return false
end

function fight.bex_step(hero, ctx, allow_fn)
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if not hname:find("bex", 1, true) then return false end
	if ctx.dodge_only or not ctx.units or #ctx.units == 0 then return false end
	if NPC.HasState(hero, SILENCED) or NPC.IsStunned(hero) or NPC.HasState(hero, HEXED) then return false end
	local t = GameRules.GetGameTime()
	if bex_mem.last_seen > t + 30 then
		bex_mem.engorge_spit_at, bex_mem.shriek_t, bex_mem.shriek_dx, bex_mem.shriek_dy, bex_mem.shriek_mass = 0, 0, 0, 0, false
	end
	bex_mem.last_seen = t

	local hx, hy = origin(hero)
	local hz = Entity.GetAbsOrigin(hero).z
	local units = ctx.units
	local bonus = NPC.GetCastRangeBonus(hero) or 0
	local push = ctx.push == true
	local mass = bex_in_mass(hero)
	local cp_cap = ctx.max_cast_point
	local ready = function(h, ab)
		return ready(h, ab) and not (cp_cap and (Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0) > cp_cap)
	end

	local function count_in(px, py, rad)
		local n, score = 0, 0
		for i = 1, #units do
			if dist(px, py, units[i].x, units[i].y) <= rad then
				n = n + 1
				score = score + (units[i].weight or 1)
			end
		end
		return n, score
	end

	local grasp = bex_get_ab(hero, "bex_eldritch_grasp")
	if grasp and bex_allowed(grasp, "bex_eldritch_grasp", allow_fn) and ready(hero, grasp) then
		local glvl = math.max(1, math.min(4, Ability.GetLevel(grasp) or 1))
		local grab_r = ({425, 475, 525, 575})[glvl] or 575
		local cr = math.max(Ability.GetCastRange(grasp) or 700, 700) + bonus
		local anchor, best_n, best_sc = hero, count_in(hx, hy, grab_r)
		local team = Entity.GetTeamNum(hero)
		local ok_r, allies = pcall(Heroes.InRadius, Vector(hx, hy, hz), cr + 25, team, Enum.TeamType.TEAM_FRIEND, true, true)
		if ok_r and type(allies) == "table" then
			for i = 1, #allies do
				local a = allies[i]
				if a ~= hero and Entity.IsAlive(a) and not NPC.IsIllusion(a) then
					local ap = Entity.GetAbsOrigin(a)
					if dist(hx, hy, ap.x, ap.y) <= cr + 25 then
						local n, sc = count_in(ap.x, ap.y, grab_r)
						if sc > best_sc then anchor, best_n, best_sc = a, n, sc end
					end
				end
			end
		end
		if best_n >= 2 or best_sc >= 2.5 or (best_n >= 1 and ctx.big) then
			Ability.CastTarget(grasp, anchor, false, push, true, ctx.tag)
			mark(grasp)
			return "cast", (Ability.GetCastPoint(grasp, true) or 0.2)
		end
	end

	local tendril = bex_get_ab(hero, "bex_tendril")
	if tendril and bex_allowed(tendril, "bex_tendril", allow_fn) and ready(hero, tendril) then
		local tr = math.max(Ability.GetCastRange(tendril) or 900, 900) + bonus
		local u = fight.best_unit(hx, hy, units, tr, 0, ctx.focus, true)
		if u and dist(hx, hy, u.x, u.y) <= tr + 40 then
			local b = Ability.GetBehavior(tendril, false) or Ability.GetBehavior(tendril) or 0
			if has(b, B_POINT) and not has(b, B_NO_TARGET) then
				Ability.CastPosition(tendril, Vector(u.x, u.y, u.z or hz), false, push, true, ctx.tag)
			elseif has(b, B_UNIT) and not has(b, B_NO_TARGET) then
				Ability.CastTarget(tendril, u.npc, false, push, true, ctx.tag)
			else
				Ability.CastNoTarget(tendril, false, push, true, ctx.tag)
			end
			mark(tendril)
			return "cast", (Ability.GetCastPoint(tendril, true) or 0.2)
		end
	end

	local horrors = bex_get_ab(hero, "bex_cosmic_horrors")
	if horrors and bex_allowed(horrors, "bex_cosmic_horrors", allow_fn) and ready(hero, horrors) then
		local hr = math.max(Ability.GetCastRange(horrors) or 800, 750) + bonus
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 275, hr, Ability.GetCastPoint(horrors, false) or 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or (hits >= 1 and (ctx.big or ctx.mana >= 0.35))) then
			Ability.CastPosition(horrors, Vector(x, y, hz), false, push, true, ctx.tag)
			mark(horrors)
			return "cast", (Ability.GetCastPoint(horrors, true) or 0.2)
		end
	end

	if not mass then
		local ult = bex_get_ab(hero, "bex_howling_mass")
		if ult and bex_allowed(ult, "bex_howling_mass", allow_fn) and ready(hero, ult) then
			local n_ult, sc_ult = count_in(hx, hy, 650)
			if (n_ult >= 3 or (n_ult >= 1 and (ctx.heroes or 0) >= 1) or (n_ult >= 1 and sc_ult >= 3.0)) and precious_ok(ctx) then
				Ability.CastNoTarget(ult, false, push, true, ctx.tag)
				mark(ult)
				return "cast", (Ability.GetCastPoint(ult, true) or 0.2) + 0.45
			end
		end
	end

	local shriek = bex_get_ab(hero, "bex_shriek")
	if shriek and bex_allowed(shriek, "bex_shriek", allow_fn) and ready(hero, shriek) then
		local b = Ability.GetBehavior(shriek, false) or Ability.GetBehavior(shriek) or 0
		if mass or (has(b, B_NO_TARGET) and not has(b, B_POINT)) then
			local cnt, solid, bosses, elites, max_elite_hp = 0, 0, 0, 0, 0
			for i = 1, #units do
				local u = units[i]
				if not u.immune and dist(hx, hy, u.x, u.y) <= 540 then
					local uhp = u.hp or 0
					local umax = math.max(1, Entity.GetMaxHealth(u.npc) or 1)
					local upct = uhp / umax
					local is_b = bex_is_boss(u)
					cnt = cnt + 1
					if is_b or uhp >= 220 or upct >= 0.35 then solid = solid + 1 end
					if is_b and (uhp >= 350 or upct >= 0.15) then
						bosses = bosses + 1
					elseif u.big and not is_b and (uhp >= 450 or upct >= 0.25) then
						elites = elites + 1
						if uhp > max_elite_hp then max_elite_hp = uhp end
					end
				end
			end
			local ok_mass = bosses >= 1
				or (cnt >= 3 and solid >= 2)
				or (elites >= 1 and (cnt >= 2 or max_elite_hp >= 1200))
			if ok_mass then
				bex_mem.shriek_t = t
				bex_mem.shriek_dx, bex_mem.shriek_dy = 0, 0
				bex_mem.shriek_mass = true
				Ability.CastNoTarget(shriek, false, push, true, ctx.tag)
				mark(shriek)
				return "cast", (Ability.GetCastPoint(shriek, true) or 0.2)
			end
		else
			local my_hp = ctx.hp or 1
			if my_hp > 0.28 and (my_hp > 0.36 or not ctx.kiting) then
				local sr = math.min(math.max(Ability.GetCastRange(shriek) or 800, 750) + bonus, 860)
				local eff_len = sr - 60
				local half_w = 140
				local lead = 0.35
				local max_r2 = (eff_len + 100) * (eff_len + 100)
				local pxs, pys, hws, u_solid, u_boss, u_elite, u_locked = {}, {}, {}, {}, {}, {}, {}
				local m, cx, cy = 0, 0, 0
				for i = 1, #units do
					local u = units[i]
					if not u.immune then
						local ux, uy = u.x - hx, u.y - hy
						if (ux * ux + uy * uy) <= max_r2 then
							local px = u.x + (u.vx or 0) * lead
							local py = u.y + (u.vy or 0) * lead
							local uhp = u.hp or 0
							local umax = math.max(1, Entity.GetMaxHealth(u.npc) or 1)
							local upct = uhp / umax
							local is_b = bex_is_boss(u)
							m = m + 1
							pxs[m], pys[m] = px, py
							hws[m] = half_w + (u.hull or 24) * 0.5
							u_solid[m] = is_b or uhp >= 220 or upct >= 0.35
							u_boss[m] = is_b and (uhp >= 350 or upct >= 0.15)
							u_elite[m] = (not is_b) and u.big and (uhp >= 450 or upct >= 0.25)
							u_locked[m] = disabled(u.npc) or bex_is_mad(u.npc)
							cx, cy = cx + px, cy + py
						end
					end
				end
				if m > 0 then
					local cands = m
					if m >= 2 then
						cands = m + 1
						pxs[cands], pys[cands] = cx / m, cy / m
					end
					local best_sc, best_dx, best_dy = -1, 0, 0
					local best_hits, best_solid, best_bosses, best_elites = 0, 0, 0, 0
					local seen_bin = {}
					for i = 1, cands do
						local rdx, rdy = pxs[i] - hx, pys[i] - hy
						local d = math.sqrt(rdx * rdx + rdy * rdy)
						if d > 1 and d <= sr then
							local bin = math.floor(math.atan(rdy, rdx) * 18)
							if i == cands or not seen_bin[bin] then
								seen_bin[bin] = true
								local dx, dy = rdx / d, rdy / d
								local sc, hits, solid, bosses, elites = 0, 0, 0, 0, 0
								for j = 1, m do
									local rx, ry = pxs[j] - hx, pys[j] - hy
									local along = rx * dx + ry * dy
									if along >= 0 and along <= eff_len then
										local side = math.abs(rx * dy - ry * dx)
										local hw = hws[j]
										if side <= hw then
											hits = hits + 1
											local w = u_solid[j] and 2.0 or 0.4
											if u_solid[j] then solid = solid + 1 end
											if u_boss[j] then
												bosses = bosses + 1
												w = w + 5.0
											elseif u_elite[j] then
												elites = elites + 1
												w = w + 2.0
											end
											w = w + (1 - side / hw) * 0.45
											if along <= eff_len * 0.82 then w = w + 0.35 end
											if u_locked[j] then w = w + 0.6 end
											sc = sc + w
										end
									end
								end
								if sc > best_sc then
									best_sc, best_dx, best_dy = sc, dx, dy
									best_hits, best_solid, best_bosses, best_elites = hits, solid, bosses, elites
								end
							end
						end
					end
					local ok_beam = best_bosses >= 1
						or (best_hits >= 4 and best_solid >= 2)
						or (best_hits >= 3 and best_solid >= 3)
						or (best_elites >= 1 and best_hits >= 2 and best_solid >= 2)
					if ok_beam and best_sc > 0 then
						local aim_d = math.min(500, eff_len)
						bex_mem.shriek_t = t
						bex_mem.shriek_dx, bex_mem.shriek_dy = best_dx, best_dy
						bex_mem.shriek_mass = false
						Ability.CastPosition(shriek, Vector(hx + best_dx * aim_d, hy + best_dy * aim_d, hz), false, push, true, ctx.tag)
						mark(shriek)
						return "cast", (Ability.GetCastPoint(shriek, true) or 0.2)
					end
				end
			end
		end
	end

	if mass then
		local eng = bex_get_ab(hero, "bex_engorge")
		if eng and bex_allowed(eng, "bex_engorge", allow_fn) and ready(hero, eng) then
			local near_e = {}
			for i = 1, #units do
				if dist(hx, hy, units[i].x, units[i].y) <= 360 then
					near_e[#near_e + 1] = units[i]
				end
			end
			local ok_eat = #near_e >= 2
			if #near_e == 1 then
				local u = near_e[1]
				local uhp_pct = (u.hp or 0) / math.max(1, Entity.GetMaxHealth(u.npc) or 1)
				ok_eat = (u.hero or u.big) and uhp_pct > 0.22
			end
			if ok_eat then
				Ability.CastNoTarget(eng, false, push, true, ctx.tag)
				mark(eng)
				return "cast", (Ability.GetCastPoint(eng, true) or 0.15)
			end
		end
	end

	return false
end

fight.bex_is_mad = bex_is_mad

fight._reset_brains = function()
	inv_reset_mem(0)
	bex_mem.last_seen, bex_mem.engorge_spit_at, bex_mem.shriek_t, bex_mem.shriek_dx, bex_mem.shriek_dy, bex_mem.shriek_mass = 0, 0, 0, 0, 0, false
	shell_mem.self_at, shell_mem.ally, shell_mem.last_seen = -99, {}, 0
end

local function refresh_worth(hero)
	for i = 0, 5 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and Ability.IsUltimate(ab) and Ability.GetLevel(ab) > 0 and Ability.GetCooldown(ab) > 10 then return true end
	end
	return false
end

local PANIC_DMG_KEYS = {"damage", "total_damage", "blast_damage", "impact_damage", "stun_damage", "base_damage", "wave_damage", "explosion_damage", "nova_damage", "damage_min"}

local function panic_damage(ab)
	local ok, v = pcall(Ability.GetDamage, ab)
	local d = (ok and type(v) == "number") and v or 0
	if d <= 0 then d = special(ab, PANIC_DMG_KEYS) end
	return d
end

local function panic_mult(dtype, npc)
	if dtype == 4 then return 1 end
	if dtype == 1 then return NPC.GetArmorDamageMultiplier(npc) or 1 end
	return NPC.GetMagicalArmorDamageMultiplier(npc) or 1
end

local function seg_dist(px, py, ax, ay, bx, by)
	local vx, vy = bx - ax, by - ay
	local l2 = vx * vx + vy * vy
	if l2 < 1 then return dist(px, py, ax, ay) end
	local k = ((px - ax) * vx + (py - ay) * vy) / l2
	k = k < 0 and 0 or (k > 1 and 1 or k)
	return dist(px, py, ax + vx * k, ay + vy * k)
end
fight.seg_dist = seg_dist

local function panic_eval(units, hit, dmg, dtype, hx, hy, ex, ey, delay)
	local t_lead = math.min(delay or 0, 1.2)
	local kills, hits, lane, lane_kills, victims = 0, 0, 0, 0, nil
	for i = 1, #units do
		local u = units[i]
		local px, py = u.x + (u.vx or 0) * t_lead, u.y + (u.vy or 0) * t_lead
		if hit(px, py, u) then
			hits = hits + 1
			local in_lane = ex ~= nil and seg_dist(u.x, u.y, hx, hy, ex, ey) < 280
			if in_lane then lane = lane + 1 end
			local shielded = u.immune and dtype ~= 1 and dtype ~= 4
			if dmg > 0 and not shielded and (u.hp or math.huge) <= dmg * panic_mult(dtype, u.npc) then
				kills = kills + 1
				victims = victims or {}
				victims[u.npc] = true
				if in_lane then lane_kills = lane_kills + 1 end
			end
		end
	end
	return lane_kills * 5 + kills * 3 + lane * 1.2 + hits * 0.6, kills, hits, victims
end

function fight.panic_plan(ability, ctx, ex, ey)
	local hero = ctx.hero
	if NPC.HasState(hero, SILENCED) or not ready(hero, ability) then return nil end
	local info = fight.spell_info(ability)
	if not info then return nil end
	local kind = info.kind
	if kind ~= "around" and kind ~= "ground" and kind ~= "line" then return nil end
	local units = ctx.units
	if #units == 0 then return nil end
	local hx, hy = origin(hero)
	local dmg = panic_damage(ability)
	local ok_t, dtype = pcall(Ability.GetDamageType, ability)
	dtype = (ok_t and type(dtype) == "number") and dtype or 2
	local delay = info.delay or 0
	local best
	local mhp0 = Entity.GetMaxHealth(hero) or 0
	local low = mhp0 > 0 and (Entity.GetHealth(hero) or 0) / mhp0 < 0.3
	local function try(score, kills, hits, victims, x, y)
		if hits > 0 and not (low and (kills or 0) < 1) and (not best or score > best.score) then
			best = {score = score, kills = kills, hits = hits, victims = victims, x = x, y = y, kind = kind, ab = ability}
		end
	end
	if kind == "around" then
		local r = math.max(info.radius or 0, 150)
		local s, k, h, victims = panic_eval(units, function(px, py, u) return dist(px, py, hx, hy) <= r + (u.hull or 24) * 0.5 end, dmg, dtype, hx, hy, ex, ey, delay)
		try(s, k, h, victims, hx, hy)
	elseif kind == "ground" then
		local r = math.max(info.radius or 0, 150)
		local rng = math.max((info.range or 0) + (NPC.GetCastRangeBonus(hero) or 0), 200)
		local cands = {}
		local bx, by = fight.best_circle(hx, hy, units, r, rng, delay, ctx.focus)
		if bx then cands[#cands + 1] = {bx, by} end
		for i = 1, math.min(#units, 24) do
			local u = units[i]
			local d = dist(hx, hy, u.x, u.y)
			if d <= rng + r and d > 1 then
				local k = d > rng and rng / d or 1
				cands[#cands + 1] = {hx + (u.x - hx) * k, hy + (u.y - hy) * k}
			end
		end
		if ex then
			local d = dist(hx, hy, ex, ey)
			if d > 1 then
				local k = math.min(rng, d, r + 120) / d
				cands[#cands + 1] = {hx + (ex - hx) * k, hy + (ey - hy) * k}
			end
		end
		for _, c in ipairs(cands) do
			local cx, cy = c[1], c[2]
			local s, k, h, victims = panic_eval(units, function(px, py, u) return dist(px, py, cx, cy) <= r + (u.hull or 24) * 0.5 end, dmg, dtype, hx, hy, ex, ey, delay)
			try(s, k, h, victims, cx, cy)
		end
	else
		local w = math.max(info.width or 0, 100)
		local len = math.max(info.length or 0, info.range or 0, 400)
		local cr = math.max((info.range or 0) + (NPC.GetCastRangeBonus(hero) or 0), 200)
		local dirs = {}
		for i = 1, math.min(#units, 24) do
			local u = units[i]
			if dist(hx, hy, u.x, u.y) <= len + 100 then dirs[#dirs + 1] = math.atan(u.y - hy, u.x - hx) end
		end
		if ex then dirs[#dirs + 1] = math.atan(ey - hy, ex - hx) end
		for _, ang in ipairs(dirs) do
			local ca, sa = math.cos(ang), math.sin(ang)
			local tx, ty = hx + ca * len, hy + sa * len
			local s, k, h, victims = panic_eval(units, function(px, py, u) return seg_dist(px, py, hx, hy, tx, ty) <= w * 0.5 + (u.hull or 24) * 0.5 end, dmg, dtype, hx, hy, ex, ey, delay)
			local reach = math.min(cr, len)
			try(s, k, h, victims, hx + ca * reach, hy + sa * reach)
		end
	end
	return best
end

function fight.panic_fire(plan, ctx)
	local ab = plan.ab
	if plan.kind == "around" then
		Ability.CastNoTarget(ab, false, ctx.push == true, true, ctx.tag)
		mark(ab)
		return true
	end
	return cast_point(ab, plan.x, plan.y, ctx)
end

function fight.use_item(item, ctx)
	local hero = ctx.hero
	local spec = fight.item_spec(item)
	if not spec or NPC.HasState(hero, MUTED) or not Ability.IsCastable(item, NPC.GetMana(hero)) then return false end
	local active, beh = item_is_active(item)
	if not active then return false end
	local idx = Entity.GetIndex(item)
	local last = sent[idx]
	if last then
		local dt = GameRules.GetGameTime() - last
		if dt < 0 then sent[idx] = nil elseif dt < 0.5 then return false end
	end
	if spec.role == "heal" then
		if not gate(spec, ctx, nil, item) then return false end
		return cast_friendly_item(item, beh, ctx, spec.when == "sustain_hp" or spec.when == "team_hurt")
	end
	if #ctx.units == 0 then return false end
	local hx, hy = origin(hero)
	local target = ctx.focus or fight.best_unit(hx, hy, ctx.units, 99999, 0, nil, false)
	if not gate(spec, ctx, target, item) then return false end
	local role = spec.role
	local range = Ability.GetCastRange(item) + NPC.GetCastRangeBonus(hero)

	if role == "blink" then
		local escape_mode = (ctx.kiting == true) or (ctx.hp or 1) <= 0.30
		if not escape_mode then return false end
		local sx, sy, sc = 0, 0, 0
		for _, u in ipairs(ctx.units) do
			local d2 = dist(hx, hy, u.x, u.y)
			if d2 < 950 then sx, sy, sc = sx + u.x, sy + u.y, sc + 1 end
		end
		if sc == 0 then return false end
		local cx, cy = sx / sc, sy / sc
		local away = math.atan(hy - cy, hx - cx)
		local blink_range = math.max(Ability.GetLevelSpecialValueFor(item, "blink_range", 1), 1200)
		local hop = math.min(blink_range, 1150)
		local x, y = hx + math.cos(away) * hop, hy + math.sin(away) * hop
		local contested = 0
		for _, u in ipairs(ctx.units) do
			if dist(x, y, u.x, u.y) < 550 then contested = contested + 1 end
		end
		if contested >= 2 then return false end
		fight.note_blink(hero, x, y)
		return cast_point(item, x, y, ctx)
	elseif role == "toggle" then
		if Ability.GetToggleState(item) then return false end
		if Ability.GetName(item) == "item_armlet" and #fight.enemies(hero, Entity.GetAbsOrigin(hero), 1150) == 0 then return false end
		Ability.Toggle(item, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	elseif role == "buff" or role == "self" then
		local max_d = (spec.when == "hurt" or ctx.hp < 0.65) and 1200 or math.max(fighting_range(ctx), 950)
		if not target or dist(hx, hy, target.x, target.y) > max_d then return false end
		return cast_friendly_item(item, beh, ctx, role == "self" and (spec.when == "hurt" or spec.when == "danger"))
	elseif role == "aoe" then
		local radius = spec.key and Ability.GetLevelSpecialValueFor(item, spec.key, 1) or 0
		if radius <= 0 then radius = 500 end
		local score, hits = circle_score(ctx.units, hx, hy, radius, 0)
		if not worth(score, hits, ctx) then return false end
		if has(beh, B_POINT) and not has(beh, B_NO_TARGET) then
			local x, y = fight.best_circle(hx, hy, ctx.units, math.max(radius, 180), math.max(range, 250), 0, ctx.focus)
			return x ~= nil and cast_point(item, x, y, ctx)
		end
		Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	elseif role == "ground" then
		local radius = math.max((spec.key and Ability.GetLevelSpecialValueFor(item, spec.key, 1)) or special(item, {"radius", "area_of_effect", "impact_radius"}), 180)
		local x, y, score, hits = fight.best_circle(hx, hy, ctx.units, radius, math.max(range, 250), 0, ctx.focus)
		if not x or not worth(score, hits, ctx) then return false end
		return cast_point(item, x, y, ctx)
	elseif role == "midas" then
		local best_u, best_hp = nil, -1
		local lim = math.max(range, 550) + 120
		for _, c in ipairs(ctx.units) do
			if not c.big and not c.hero and not c.immune and dist(hx, hy, c.x, c.y) <= lim and (c.hp or 0) > best_hp then
				best_u, best_hp = c, c.hp or 0
			end
		end
		if not best_u then return false end
		Ability.CastTarget(item, best_u.npc, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	elseif role == "disable" or role == "nuke" or role == "pull" then
		if has(beh, B_NO_TARGET) and not has(beh, B_UNIT) then
			if not target or dist(hx, hy, target.x, target.y) > math.max(fighting_range(ctx), 950) then return false end
			Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
			mark(item)
			return true
		end
		local u = target
		if role ~= "nuke" and not (u and (u.big or u.hero) and not u.immune and dist(hx, hy, u.x, u.y) <= range + 150 and not (role == "disable" and disabled(u.npc))) then
			u = nil
			for _, c in ipairs(ctx.units) do
				if c.big and not c.immune and dist(hx, hy, c.x, c.y) <= range + 150 and not (role == "disable" and disabled(c.npc)) and (not u or c.weight > u.weight) then u = c end
			end
		end
		if not u or u.immune or dist(hx, hy, u.x, u.y) > range + 150 then return false end
		if role == "disable" and (disabled(u.npc) or (u.hero and bex_is_mad(u.npc))) then return false end
		if role == "nuke" and not u.big and u.hp <= attack_damage(hero) * 1.2 then return false end
		if role == "pull" and dist(hx, hy, u.x, u.y) <= fighting_range(ctx) then return false end
		Ability.CastTarget(item, u.npc, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	elseif role == "refresh" then
		if not ctx.big or not refresh_worth(hero) then return false end
		Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	end
	return false
end

function fight.items_in_order(hero, allowed)
	local list = {}
	for slot = 0, 5 do
		local item = NPC.GetItemByIndex(hero, slot)
		if item then
			local spec, name = fight.item_spec(item)
			if spec and name and allowed(name, spec) then
				list[#list + 1] = {item = item, rank = ROLE_RANK[spec.role] or 5, slot = slot}
			end
		end
	end
	table.sort(list, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		return a.slot < b.slot
	end)
	local out = {}
	for i, e in ipairs(list) do out[i] = e.item end
	return out
end

function fight.combo_order(hero)
	local idx = Entity.GetIndex(hero)
	local tc = os.clock()
	local c = fight._combo_order
	if c and c.idx == idx and tc < c.until_t then return c.out end
	local raw = fight.hero_spells(hero)
	local scored = {}
	for i, ab in ipairs(raw) do
		local summon = clone_spell(ab)
		local info = fight.spell_info(ab)
		local kind = info and info.kind or nil
		local phase
		if summon then
			phase = 2
		elseif kind == "save" or kind == "self" or kind == "buff" or kind == "shell" or kind == "toggle" or kind == "chakra" then
			phase = 3
		elseif kind == "unit" or kind == "edict" or kind == "flames" then
			phase = 5
		elseif kind == "around" or kind == "ground" or kind == "line" then
			phase = 6
		else
			phase = 4
		end
		local ab_nm = (Ability.GetName(ab) or ""):lower()
		if Ability.IsUltimate(ab) and not summon and kind ~= "buff" then phase = phase + 2 end
		if ab_nm:find("radiant_bind", 1, true) or ab_nm:find("cosmic_horrors", 1, true) then phase = 4 end
		scored[#scored + 1] = {ab = ab, phase = phase, i = i}
	end
	table.sort(scored, function(a, b)
		if a.phase ~= b.phase then return a.phase < b.phase end
		return a.i < b.i
	end)
	local flat = {}
	for _, e in ipairs(scored) do flat[#flat + 1] = e.ab end
	fight._combo_order = {idx = idx, until_t = tc + 0.5, out = flat}
	return flat
end

function fight.hero_spells(hero)
	local idx = Entity.GetIndex(hero)
	local tc = os.clock()
	local c = fight._hspells
	if c and c.idx == idx and tc < c.until_t then return c.out end
	local out = {}
	for i = 0, 23 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and (not Entity.IsAbility or (pcall(Entity.IsAbility, ab) and Entity.IsAbility(ab))) then
			local ok_n, name = pcall(Ability.GetName, ab)
			if ok_n and type(name) == "string" and not name:find("^special_bonus") and not name:find("^seasonal_") and not Ability.IsAttributes(ab) and not fight.skipped(name)
				and not (Ability.IsInnate(ab) and Ability.IsHidden(ab)) then
				local dflags = Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab) or 0
				local has_active = has(dflags, B_NO_TARGET) or has(dflags, B_POINT) or has(dflags, B_UNIT) or has(dflags, B_TOGGLE)
				local is_pass = Ability.IsPassive(ab, false) and not has_active
				if not is_pass and (not has(dflags, B_HIDDEN) or not Ability.IsHidden(ab)) then
					out[#out + 1] = ab
				end
			end
		end
	end
	fight._hspells = {idx = idx, until_t = tc + 0.2, out = out}
	return out
end


function fight.recall_chakram(hero, tag, push)
	for _, pair in ipairs(CHAKRAMS) do
		local spot = chakram_spot[pair[1]]
		local back = spot and NPC.GetAbility(hero, pair[2])
		if back and not Ability.IsHidden(back) and ready(hero, back) then
			local hx, hy = origin(hero)
			local t_now = GameRules.GetGameTime()
			local thr = NPC.GetAbility(hero, pair[1])
			local thrown = thr and sent[Entity.GetIndex(thr)]
			fight._ch_empty = fight._ch_empty or {}
			local e_since = fight._ch_empty[pair[1]]
			if #fight.enemies(hero, spot, 300) > 0 or (e_since and t_now < e_since) then
				e_since = nil
			elseif not e_since then
				e_since = t_now
			end
			fight._ch_empty[pair[1]] = e_since
			local landed = not thrown or t_now < thrown or t_now - thrown >= 1.6
			local empty = e_since ~= nil and t_now - e_since >= 1.0 and landed
			local far = dist(hx, hy, spot.x, spot.y) > 1600
			local dry = NPC.GetMana(hero) < NPC.GetMaxMana(hero) * 0.15
			if empty or far or dry then
				Ability.CastNoTarget(back, false, push == true, true, tag)
				mark(back)
				chakram_spot[pair[1]] = nil
				fight._ch_empty[pair[1]] = nil
				return true
			end
		elseif back and Ability.IsHidden(back) then
			local throw = NPC.GetAbility(hero, pair[1])
			local thrown = throw and sent[Entity.GetIndex(throw)]
			local t_now = GameRules.GetGameTime()
			if not thrown or t_now < thrown or t_now - thrown > 3 then chakram_spot[pair[1]] = nil end
		end
	end
	return false
end

function fight.busy(hero)
	if __hero_channel_like(hero) then return true end
	if NPC.HasModifier(hero, "modifier_spirit_breaker_charge_of_darkness") then return true end
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and (not Entity.IsAbility or (pcall(Entity.IsAbility, ab) and Entity.IsAbility(ab))) and Ability.IsInAbilityPhase(ab) then return true end
	end
	return false
end

fight.dist = dist
fight.origin = origin
fight.motion = motion

local rd = {
	shared = __require("assets.dc_shared"),
	ROOTED = Enum.ModifierState.MODIFIER_STATE_ROOTED,
	DISARMED = Enum.ModifierState.MODIFIER_STATE_DISARMED,
	STUNNED = Enum.ModifierState.MODIFIER_STATE_STUNNED,
	ATTACK_IMMUNE = Enum.ModifierState.MODIFIER_STATE_ATTACK_IMMUNE,
	WINDOW = 0.45,
	CAP = 32,
	MIN_DT = 0.032,
	last_t = -99,
	airlock_t = -99,
	armlet_toggle_t = -99,
	ext_armlet_next = 0,
	ext_armlet_cb = false,
	hist = {},
	spell_c = nil,
}

rd.DISPEL_SPELLS = {"press_the_attack", "aphotic_shield", "fortunes_end"}
rd.SELF_SAVE_SPELLS = {
	"shallow_grave", "false_promise", "time_lapse", "enrage",
	"shadow_dance", "fates_edict", "press_the_attack", "frost_shield",
	"shadow_wave", "snakekiss", "reactive_tazer", "windrun",
	"resonant_pulse", "blade_fury", "blur", "guardian_angel", "cold_embrace",
}
rd.TEAM_SAVE_SPELLS = {
	"shallow_grave", "false_promise", "fates_edict", "frost_shield",
	"press_the_attack", "shadow_wave", "snakekiss", "reactive_tazer",
	"battle_hunger", "cold_embrace", "guardian_angel", "bodyguard",
	"voodoo_restoration", "solar_guardian",
}

function rd.reset()
	rd.last_t = -99
	rd.armlet_toggle_t = -99
	rd.ext_armlet_next = 0
	rd.ext_armlet_cb = false
	rd.hist = {}
	rd.spell_c = nil
end

function rd.ext_armlet_active(iname, t)
	local sh = rd.shared
	if sh and sh.ext_toggle_at and sh.ext_toggle_at[iname] then return true end
	if iname ~= "item_armlet" then return false end
	if t >= rd.ext_armlet_next then
		rd.ext_armlet_next = t + 3.0
		local found = false
		local cm = CallbacksManager
		if type(cm) == "table" and type(cm.callbacks_identifiers) == "table" then
			local ok, res = pcall(function()
				for _, slot in pairs(cm.callbacks_identifiers) do
					if type(slot) == "table" then
						for k in pairs(slot) do
							if type(k) == "string" and k:lower():find("armlet", 1, true) then
								return true
							end
						end
					end
				end
				return false
			end)
			if ok and res == true then found = true end
		end
		rd.ext_armlet_cb = found
	end
	return rd.ext_armlet_cb
end

function fight.ext_armlet_active(iname)
	return rd.ext_armlet_active(iname, GameRules.GetGameTime())
end

function rd.sample(idx, t, hp_frac, ignore_burst)
	local b = rd.hist[idx]
	if not b then
		b = {t = {}, hp = {}, head = 0, count = 0}
		rd.hist[idx] = b
	end
	local head = (b.head % rd.CAP) + 1
	b.head = head
	b.t[head] = t
	b.hp[head] = hp_frac
	if b.count < rd.CAP then b.count = b.count + 1 end
	if ignore_burst then return 0, 99.0 end

	local peak_hp, peak_t = hp_frac, t
	local n = b.count
	for i = 1, n do
		local st = b.t[i]
		local dt = t - st
		if dt >= 0.005 and dt <= rd.WINDOW then
			local shp = b.hp[i]
			if shp > peak_hp + 0.0001 or (shp >= peak_hp - 0.0001 and st < peak_t) then
				peak_hp, peak_t = shp, st
			end
		end
	end
	local burst = peak_hp - hp_frac
	if burst <= 0.001 then return 0, 99.0 end
	local dt_drop = math.max(0.05, t - peak_t)
	local dps = burst / dt_drop
	local ttk = (dps > 0.02) and (hp_frac / dps) or 99.0
	return burst, ttk
end

function rd.scan_inv(hero)
	local inv = {}
	for slot = 0, 5 do
		local it = NPC.GetItemByIndex(hero, slot)
		if it and Entities.Contains(it) then
			local ok_n, name = pcall(Ability.GetName, it)
			if ok_n and type(name) == "string" and name ~= "" and not inv[name] and (not fight.brain_item_enabled or fight.brain_item_enabled(name)) and not (fight.ITEMS[name] and fight.ITEMS[name].dodge) then
				inv[name] = it
			end
		end
	end
	local neut = NPC.GetItemByIndex(hero, 16)
	if neut and Entities.Contains(neut) then
		local ok_n, name = pcall(Ability.GetName, neut)
		if ok_n and type(name) == "string" and name ~= "" and not inv[name] and (not fight.brain_item_enabled or fight.brain_item_enabled(name)) and not (fight.ITEMS[name] and fight.ITEMS[name].dodge) then
			inv[name] = neut
		end
	end
	return inv
end

function rd.get_spells(hero)
	local idx = Entity.GetIndex(hero)
	local tc = os.clock()
	local sc = rd.spell_c
	if sc and sc.idx == idx and tc < sc.until_t then return sc.list end
	local list = {}
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and Entities.Contains(ab) and (not Entity.IsAbility or (pcall(Entity.IsAbility, ab) and Entity.IsAbility(ab))) then
			local ok_n, name = pcall(Ability.GetName, ab)
			if ok_n and type(name) == "string" and name ~= "" and not name:find("^special_bonus") then
				list[#list + 1] = {ab = ab, name = name:lower()}
			end
		end
	end
	rd.spell_c = {idx = idx, until_t = tc + 0.45, list = list}
	return list
end

function rd.find_spell(spells, kw)
	for i = 1, #spells do
		local e = spells[i]
		if e.name:find(kw, 1, true) then
			local ab = e.ab
			if ab and Entities.Contains(ab) and (not Entity.IsAbility or Entity.IsAbility(ab)) and (not rd.allow_spell or rd.allow_spell(ab)) then
				return ab, e.name
			end
		end
	end
	return nil, nil
end

function rd.item_ready(hero, it, t, mana, min_charges)
	if not it or not Entities.Contains(it) then return false end
	local ok_e = not Entity.IsAbility or (pcall(Entity.IsAbility, it) and Entity.IsAbility(it))
	if not ok_e then return false end
	local idx = Entity.GetIndex(it)
	local last = sent[idx]
	if last then
		local dt = t - last
		if dt < 0 then sent[idx] = nil elseif dt < 0.35 then return false end
	end
	local active, beh = item_is_active(it)
	if not active then return false end
	if not Ability.IsCastable(it, mana) then return false end
	if min_charges and item_charges(it) < min_charges then return false end
	return true, beh
end

function rd.cast_item(hero, it, beh, target, tag, push)
	if target and target ~= hero then
		if has(beh, B_UNIT) then
			Ability.CastTarget(it, target, false, push, true, tag)
			mark(it)
			return true
		end
		return false
	end
	if has(beh, B_NO_TARGET) then
		Ability.CastNoTarget(it, false, push, true, tag)
		mark(it)
		return true
	elseif has(beh, B_UNIT) then
		Ability.CastTarget(it, hero, false, push, true, tag)
		mark(it)
		return true
	elseif has(beh, B_POINT) then
		Ability.CastPosition(it, Entity.GetAbsOrigin(hero), false, push, true, tag)
		mark(it)
		return true
	end
	return false
end

function rd.cast_spell_on(hero, ab, target, max_dist, cur_dist, tag, push)
	if not ready(hero, ab) then return false end
	local beh = Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab) or 0
	if has(beh, B_TOGGLE) then return false end
	if has(beh, B_NO_TARGET) and not has(beh, B_UNIT) then
		if max_dist and cur_dist and cur_dist > max_dist then return false end
		Ability.CastNoTarget(ab, false, push, true, tag)
		mark(ab)
		return true
	elseif has(beh, B_UNIT) then
		local base_rng = Ability.GetCastRange(ab) or 0
		local rng = base_rng > 0 and (base_rng + (NPC.GetCastRangeBonus(hero) or 0)) or 0
		if target ~= hero and rng > 0 and cur_dist and cur_dist > rng then return false end
		Ability.CastTarget(ab, target, false, push, true, tag)
		mark(ab)
		return true
	elseif has(beh, B_POINT) then
		local base_rng = Ability.GetCastRange(ab) or 0
		local rng = base_rng > 0 and (base_rng + (NPC.GetCastRangeBonus(hero) or 0)) or 0
		if target ~= hero and rng > 0 and cur_dist and cur_dist > rng then return false end
		Ability.CastPosition(ab, Entity.GetAbsOrigin(target), false, push, true, tag)
		mark(ab)
		return true
	end
	return false
end

function rd.try_item_self(hero, inv, name, t, mana, tag, push, reason, min_charges)
	local it = inv[name]
	if not it or not Entities.Contains(it) then return false end
	local ok, beh = rd.item_ready(hero, it, t, mana, min_charges)
	if not ok then return false end
	if rd.cast_item(hero, it, beh, hero, tag, push) then
		log("reactive", reason, name)
		if rd.shared and rd.shared.think_log then
			rd.shared.think_log("SAVE", "self:" .. name, string.format("60Hz Сейв %s | %s", name:gsub("^item_", ""), tostring(reason)), 1.0)
		end
		return true
	end
	return false
end

function rd.try_item_ally(hero, inv, name, ally, t, mana, tag, push, reason)
	local it = inv[name]
	if not it or not Entities.Contains(it) then return false end
	local ok, beh = rd.item_ready(hero, it, t, mana)
	if not ok or not has(beh, B_UNIT) then return false end
	local base_rng = Ability.GetCastRange(it) or 0
	local rng = base_rng > 0 and (base_rng + (NPC.GetCastRangeBonus(hero) or 0)) or 0
	if rng > 0 and ally.d > rng then return false end
	if rd.cast_item(hero, it, beh, ally.npc, tag, push) then
		log("reactive", reason, name, string.format("ally_hp=%.2f", ally.hp))
		if rd.shared and rd.shared.think_log then
			rd.shared.think_log("SAVE", "ally:" .. name, string.format("60Hz Сейв союзника (hp=%d%%) -> %s", math.floor(ally.hp * 100), name:gsub("^item_", "")), 1.0)
		end
		return true
	end
	return false
end

function fight.reactive_defense_tick(hero, tag, push, opts)
	if not hero or not Entities.Contains(hero) or not Entity.IsAlive(hero) or Entity.IsDormant(hero) then return false end
	local t = GameRules.GetGameTime()
	if t < rd.last_t then rd.reset() end
	if t - rd.last_t < rd.MIN_DT then return false end
	rd.last_t = t

	if NPC.HasModifier(hero, "modifier_dark_carnival_mystery_box_in_box") then return false end
	push = push == true
	rd.allow_spell = opts and opts.allow_spell
	local allow_items = (opts == nil or opts.items ~= false)
	local in_airlock = (opts ~= nil and opts.in_airlock == true)
	local self_only = (opts ~= nil and opts.self_only == true)
	if in_airlock then
		if t - (rd.airlock_t or -99) < 0.45 then return false end
		rd.airlock_t = t
		if allow_items and not NPC.IsStunned(hero) and not NPC.HasState(hero, HEXED) and not NPC.HasState(hero, MUTED) then
			local inv_al = rd.scan_inv(hero)
			local arm_al = inv_al.item_armlet or inv_al.item_berserkers_sabatons
			if arm_al and Ability.GetToggleState(arm_al) and not rd.ext_armlet_active(Ability.GetName(arm_al), t) then
				local hp_al = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
				if hp_al < 0.90 then
					Ability.Toggle(arm_al, false, push, true, tag)
					rd.armlet_toggle_t = t
					return true
				end
			end
		end
		return false
	end

	local hidx = Entity.GetIndex(hero)
	local self_hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
	local mana = NPC.GetMana(hero) or 0
	local mana_frac = mana / math.max(1, NPC.GetMaxMana(hero) or 1)
	local ext_arm_t = (rd.shared and rd.shared.ext_armlet_t) or -99
	local self_burst, self_ttk = rd.sample(hidx, t, self_hp,
		(t - rd.armlet_toggle_t) < 0.18 or (t - ext_arm_t) < 0.25)

	local pos = Entity.GetAbsOrigin(hero)
	local hx, hy = pos.x, pos.y
	local team = Entity.GetTeamNum(hero)

	local allies = {}
	local min_ally_hp = 1.0
	local any_ally_panic, any_ally_cc = false, false
	local all_heroes = fight.heroes()
	for i = 1, #all_heroes do
		local a = all_heroes[i]
		if a ~= hero and Entities.Contains(a) and Entity.IsAlive(a) and not Entity.IsDormant(a) and not NPC.IsIllusion(a)
			and Entity.GetTeamNum(a) == team then
			local ap = Entity.GetAbsOrigin(a)
			local d = dist(hx, hy, ap.x, ap.y)
			if d <= 1150 then
				local aidx = Entity.GetIndex(a)
				local ahp = Entity.GetHealth(a) / math.max(1, Entity.GetMaxHealth(a))
				local aburst, attk = rd.sample(aidx, t, ahp, false)
				if ahp < min_ally_hp then min_ally_hp = ahp end
				local astun = NPC.IsStunned(a)
				local ahex = NPC.HasState(a, HEXED)
				local aroot = NPC.HasState(a, rd.ROOTED)
				local asil = NPC.HasState(a, SILENCED)
				local apanic = (ahp < 0.34 or aburst >= 0.22)
				local acc = (d <= 950) and (astun or ahex or aroot or asil)
				if apanic then any_ally_panic = true end
				if acc then any_ally_cc = true end
				allies[#allies + 1] = {
					npc = a, idx = aidx, d = d, hp = ahp, burst = aburst, ttk = attk,
					stunned = astun, hexed = ahex, rooted = aroot, silenced = asil,
					panic = apanic, cc = acc,
				}
			end
		end
	end

	local units = fight.enemies(hero, pos, 1150)
	local enemies_950, adj_threat, melee_hitting = 0, 0, 0
	for i = 1, #units do
		local u = units[i]
		local d = dist(hx, hy, u.x, u.y)
		if d <= 950 then
			enemies_950 = enemies_950 + 1
			if d <= 320 then melee_hitting = melee_hitting + 1 end
			if d <= 420 or (u.big and d <= 650) then
				adj_threat = adj_threat + (u.big and 2 or 1)
			end
		end
	end

	local self_stun = NPC.IsStunned(hero)
	local self_hex = NPC.HasState(hero, HEXED)
	local self_sil = NPC.HasState(hero, SILENCED)
	local self_muted = NPC.HasState(hero, MUTED)
	local self_invuln = NPC.HasState(hero, INVULNERABLE) or NPC.HasState(hero, OUT_OF_GAME)

	local inv = nil
	if allow_items and not self_muted and not self_stun and not self_hex then
		inv = rd.scan_inv(hero)
		local arm = inv["item_armlet"] or inv["item_berserkers_sabatons"]
		if arm and (t - rd.armlet_toggle_t) >= 0.60 and Ability.GetToggleState(arm) then
			local aname = Ability.GetName(arm) or ""
			local ext_owned = rd.ext_armlet_active(aname, t)
			local last_ext = (rd.shared and rd.shared.ext_toggle_at and rd.shared.ext_toggle_at[aname]) or -99
			local want_off = false
			if ext_owned then
				want_off = (#units == 0 and self_hp < 0.85 and (in_airlock or (t - last_ext) >= 2.5))
			else
				want_off = (#units == 0 and self_hp < 0.85) or (self_hp < 0.16 and melee_hitting == 0 and self_burst < 0.08)
			end
			if want_off then
				Ability.Toggle(arm, false, push, true, tag)
				mark(arm)
				rd.armlet_toggle_t = t
				log("reactive", "toggle_off", aname, string.format("hp=%.2f units=%d ext=%s", self_hp, #units, tostring(ext_owned)))
				return true
			end
		end
		local brooch = inv["item_revenants_brooch"]
		if brooch and Ability.GetToggleState(brooch) and (#units == 0 or mana_frac < 0.12) then
			local last_b = sent[Entity.GetIndex(brooch)]
			if not last_b or t - last_b >= 0.5 then
				Ability.Toggle(brooch, false, push, true, tag)
				mark(brooch)
				return true
			end
		end
	end
	if not self_stun and not self_hex and not self_sil and ((#units == 0 and self_hp > 0.92 and min_ally_hp > 0.90) or mana_frac < 0.08) then
		local spells_v = rd.get_spells(hero)
		local voodoo = rd.find_spell(spells_v, "voodoo_restoration")
		if voodoo and Ability.GetLevel(voodoo) > 0 and Ability.GetToggleState(voodoo) then
			local last_v = sent[Entity.GetIndex(voodoo)]
			if not last_v or t - last_v >= 0.5 then
				Ability.Toggle(voodoo, false, push, true, tag)
				mark(voodoo)
				return true
			end
		end
	end

	if in_airlock then return false end

	local self_root = NPC.HasState(hero, rd.ROOTED)
	local self_disarm = NPC.HasState(hero, rd.DISARMED)
	local self_cc = (enemies_950 >= 1) and (self_root or self_sil or (self_disarm and (self_hp < 0.72 or adj_threat >= 2)))
	local in_fight = (enemies_950 > 0) or (self_burst >= 0.14)
	local self_panic = in_fight and not self_invuln and (
		(self_hp < 0.42 and (self_burst >= 0.18 or self_ttk < 1.8 or adj_threat >= 2))
		or self_hp < 0.28
		or (self_hp < 0.55 and (self_burst >= 0.30 or self_ttk < 0.9))
		or (opts and opts.burst_guard and self_hp < 0.66 and self_burst >= 0.18 and self_ttk <= 1.5)
	)
	local ally_need_save = any_ally_panic and not self_only
	local ally_need_cc = any_ally_cc and (enemies_950 >= 1) and not self_only

	if not self_cc and not self_panic and not ally_need_save and not ally_need_cc then
		return false
	end

	local spells = rd.get_spells(hero)
	if allow_items and not inv and not self_muted then inv = rd.scan_inv(hero) end

	if self_stun or self_hex then
		if self_panic and not self_sil and NPC.HasScepter(hero) then
			local enr = rd.find_spell(spells, "enrage")
			if enr and rd.cast_spell_on(hero, enr, hero, nil, 0, tag, push) then
				log("reactive", "stun_enrage", string.format("hp=%.2f burst=%.2f", self_hp, self_burst))
				return true
			end
		end
		return false
	end

	local channeling = __hero_channel_like(hero)
	local magic_imm = NPC.HasState(hero, MAGIC_IMMUNE)
	local atk_imm = NPC.HasState(hero, rd.ATTACK_IMMUNE)
	local untarget = NPC.HasState(hero, UNTARGETABLE)

	if self_cc then
		if not self_sil and not channeling then
			for i = 1, #rd.DISPEL_SPELLS do
				local ab = rd.find_spell(spells, rd.DISPEL_SPELLS[i])
				if ab and rd.cast_spell_on(hero, ab, hero, nil, 0, tag, push) then
					log("reactive", "self_dispel_spell", Ability.GetName(ab))
					return true
				end
			end
		end
		if allow_items and inv and not self_muted then
			if rd.try_item_self(hero, inv, "item_lotus_orb", t, mana, tag, push, "self_dispel") then return true end
			if rd.try_item_self(hero, inv, "item_disperser", t, mana, tag, push, "self_dispel") then return true end
			if rd.try_item_self(hero, inv, "item_guardian_greaves", t, mana, tag, push, "self_dispel") then return true end
			if rd.try_item_self(hero, inv, "item_manta", t, mana, tag, push, "self_dispel") then return true end
			if not self_only and rd.try_item_self(hero, inv, "item_dc_force_boots", t, mana, tag, push, "self_dispel") then return true end
			if not self_only and rd.try_item_self(hero, inv, "item_force_boots", t, mana, tag, push, "self_dispel") then return true end
			if not magic_imm and (self_hp < 0.58 or adj_threat >= 2 or self_burst >= 0.15) then
				if rd.try_item_self(hero, inv, "item_black_king_bar", t, mana, tag, push, "self_dispel_bkb") then return true end
			end
		end
	end

	if ally_need_cc then
		table.sort(allies, function(a, b) return a.hp < b.hp end)
		for _, a in ipairs(allies) do
			if a.cc then
				if not self_sil and not channeling then
					for i = 1, #rd.DISPEL_SPELLS do
						local ab = rd.find_spell(spells, rd.DISPEL_SPELLS[i])
						if ab and rd.cast_spell_on(hero, ab, a.npc, nil, a.d, tag, push) then
							log("reactive", "ally_dispel_spell", Ability.GetName(ab), string.format("d=%.0f", a.d))
							return true
						end
					end
				end
				if allow_items and inv and not self_muted then
					if rd.try_item_ally(hero, inv, "item_lotus_orb", a, t, mana, tag, push, "ally_dispel") then return true end
					if rd.try_item_ally(hero, inv, "item_disperser", a, t, mana, tag, push, "ally_dispel") then return true end
				end
			end
		end
	end

	if self_panic then
		local reason = string.format("self_panic hp=%.2f b=%.2f ttk=%.1f adj=%d", self_hp, self_burst, self_ttk, adj_threat)
		if allow_items and inv and not self_muted then
			if rd.try_item_self(hero, inv, "item_faerie_fire", t, mana, tag, push, reason) then return true end
			if rd.try_item_self(hero, inv, "item_greater_faerie_fire", t, mana, tag, push, reason) then return true end
			local wand_min = (self_hp < 0.22) and 3 or 5
			if rd.try_item_self(hero, inv, "item_magic_wand", t, mana, tag, push, reason, wand_min) then return true end
			if rd.try_item_self(hero, inv, "item_holy_locket", t, mana, tag, push, reason, wand_min) then return true end
			if rd.try_item_self(hero, inv, "item_magic_stick", t, mana, tag, push, reason, wand_min) then return true end
			if rd.try_item_self(hero, inv, "item_dark_carnival_health_potion", t, mana, tag, push, reason) then return true end
			if self_hp < 0.32 or self_ttk < 1.2 then
				if rd.try_item_self(hero, inv, "item_cheese", t, mana, tag, push, reason) then return true end
				if rd.try_item_self(hero, inv, "item_royale_with_cheese", t, mana, tag, push, reason) then return true end
			end
			if enemies_950 > 0 and not self_disarm and not NPC.HasModifier(hero, "modifier_item_satanic_unholy") then
				if rd.try_item_self(hero, inv, "item_satanic", t, mana, tag, push, reason) then return true end
			end
			if enemies_950 > 0 and not NPC.HasModifier(hero, "modifier_item_bloodstone_active") then
				if rd.try_item_self(hero, inv, "item_bloodstone", t, mana, tag, push, reason) then return true end
			end
			if not magic_imm and (self_hp < 0.40 or self_burst >= 0.20 or self_ttk < 1.5) then
				if rd.try_item_self(hero, inv, "item_black_king_bar", t, mana, tag, push, reason) then return true end
			end
		end
		if not self_sil then
			for i = 1, #rd.SELF_SAVE_SPELLS do
				local kw = rd.SELF_SAVE_SPELLS[i]
				local ok_kw = true
				if kw == "blade_fury" and magic_imm then ok_kw = false
				elseif kw == "cold_embrace" and not (self_hp < 0.28 or self_ttk < 0.9) then ok_kw = false
				elseif kw == "snakekiss" and self_hp >= 0.30 and NPC.HasModifier(hero, "modifier_item_bloodstone_active") then ok_kw = false end
				if ok_kw then
					local ab = rd.find_spell(spells, kw)
					if ab and rd.cast_spell_on(hero, ab, hero, nil, 0, tag, push) then
						local anm = Ability.GetName(ab)
						log("reactive", reason, anm)
						if rd.shared and rd.shared.think_log then
							rd.shared.think_log("SAVE", "sp:" .. anm, string.format("60Hz Сейв-скилл %s | %s", anm, tostring(reason)), 1.0)
						end
						return true
					end
				end
			end
			if mana_frac >= 0.12 then
				local voodoo = rd.find_spell(spells, "voodoo_restoration")
				if voodoo and Ability.GetLevel(voodoo) > 0 and not Ability.GetToggleState(voodoo) then
					local last_v = sent[Entity.GetIndex(voodoo)]
					if not last_v or t - last_v >= 0.5 then
						Ability.Toggle(voodoo, false, push, true, tag)
						mark(voodoo)
						log("reactive", reason, Ability.GetName(voodoo))
						return true
					end
				end
			end
		end
		if allow_items and inv and not self_muted then
			if rd.try_item_self(hero, inv, "item_crimson_guard", t, mana, tag, push, reason) then return true end
			if rd.try_item_self(hero, inv, "item_pipe", t, mana, tag, push, reason) then return true end
			if rd.try_item_self(hero, inv, "item_guardian_greaves", t, mana, tag, push, reason) then return true end
			if rd.try_item_self(hero, inv, "item_mekansm", t, mana, tag, push, reason) then return true end
			if rd.try_item_self(hero, inv, "item_caduceus", t, mana, tag, push, reason) then return true end
			if self_hp < 0.34 or self_ttk < 1.2 or self_burst >= 0.22 then
				if not self_only and NPC.HasModifier(hero, "modifier_item_dark_carnival_relic_shukuchi")
					and not NPC.HasModifier(hero, "modifier_item_dark_carnival_relic_unicycle") then
					if rd.try_item_self(hero, inv, "item_dark_carnival_souvenir_activator", t, mana, tag, push, reason .. " shukuchi") then return true end
				end
				if not self_only and rd.try_item_self(hero, inv, "item_dc_force_boots", t, mana, tag, push, reason) then return true end
				if not self_only and rd.try_item_self(hero, inv, "item_force_boots", t, mana, tag, push, reason) then return true end
				if not magic_imm and not atk_imm then
					if rd.try_item_self(hero, inv, "item_ghost", t, mana, tag, push, reason) then return true end
				end
				if not untarget then
					if rd.try_item_self(hero, inv, "item_book_of_shadows", t, mana, tag, push, reason) then return true end
				end
				if not self_only and (self_hp < 0.30 or self_ttk < 1.0) then
					if rd.try_item_self(hero, inv, "item_wind_waker", t, mana, tag, push, reason) then return true end
				end
			end
		end
	end

	if ally_need_save then
		table.sort(allies, function(a, b) return (a.hp - a.burst * 0.5) < (b.hp - b.burst * 0.5) end)
		local top_a = nil
		for i = 1, #allies do
			if allies[i].panic and (enemies_950 > 0 or allies[i].burst >= 0.22) then
				top_a = allies[i]
				break
			end
		end
		if top_a then
			local treason = string.format("team_save ally_hp=%.2f b=%.2f d=%.0f", top_a.hp, top_a.burst, top_a.d)
			if allow_items and inv and not self_muted then
				if rd.try_item_self(hero, inv, "item_crimson_guard", t, mana, tag, push, treason) then return true end
				if rd.try_item_self(hero, inv, "item_pipe", t, mana, tag, push, treason) then return true end
				if rd.try_item_self(hero, inv, "item_guardian_greaves", t, mana, tag, push, treason) then return true end
				if rd.try_item_self(hero, inv, "item_mekansm", t, mana, tag, push, treason) then return true end
				if top_a.d <= 1000 and rd.try_item_self(hero, inv, "item_caduceus", t, mana, tag, push, treason) then return true end
			end
			if not self_sil then
				for _, a in ipairs(allies) do
					if a.panic and (enemies_950 > 0 or a.burst >= 0.22) then
						for i = 1, #rd.TEAM_SAVE_SPELLS do
							local kw = rd.TEAM_SAVE_SPELLS[i]
							local ab = rd.find_spell(spells, kw)
							if ab then
								if kw == "voodoo_restoration" then
									if a.d <= 650 and mana_frac >= 0.12 and Ability.GetLevel(ab) > 0 and not Ability.GetToggleState(ab) then
										local last_v = sent[Entity.GetIndex(ab)]
										if not last_v or t - last_v >= 0.5 then
											Ability.Toggle(ab, false, push, true, tag)
											mark(ab)
											log("reactive", treason, Ability.GetName(ab))
											return true
										end
									end
								elseif kw == "solar_guardian" then
									if not channeling and a.hp < 0.30 and self_hp > 0.50 and rd.cast_spell_on(hero, ab, a.npc, nil, a.d, tag, push) then
										log("reactive", treason, Ability.GetName(ab))
										return true
									end
								elseif kw == "cold_embrace" then
									if (a.hp < 0.32 or a.burst >= 0.26) and rd.cast_spell_on(hero, ab, a.npc, nil, a.d, tag, push) then
										log("reactive", treason, Ability.GetName(ab))
										return true
									end
								elseif kw == "guardian_angel" then
									if rd.cast_spell_on(hero, ab, a.npc, 1150, a.d, tag, push) then
										log("reactive", treason, Ability.GetName(ab))
										return true
									end
								else
									if rd.cast_spell_on(hero, ab, a.npc, nil, a.d, tag, push) then
										log("reactive", treason, Ability.GetName(ab))
										return true
									end
								end
							end
						end
					end
				end
			end
			if allow_items and inv and not self_muted then
				for _, a in ipairs(allies) do
					if a.panic and (enemies_950 > 0 or a.burst >= 0.22) then
						if a.hp < 0.26 and not NPC.HasState(a.npc, UNTARGETABLE) then
							if rd.try_item_ally(hero, inv, "item_book_of_shadows", a, t, mana, tag, push, treason) then return true end
						end
						if rd.try_item_ally(hero, inv, "item_glimmer_cape", a, t, mana, tag, push, treason) then return true end
						if rd.try_item_ally(hero, inv, "item_pavise", a, t, mana, tag, push, treason) then return true end
						if rd.try_item_ally(hero, inv, "item_solar_crest", a, t, mana, tag, push, treason) then return true end
					end
				end
			end
		end
	end

	return false
end

do
	local prev_reset = fight._reset_brains
	fight._reset_brains = function()
		if prev_reset then prev_reset() end
		rd.reset()
	end
end

do
local B_VECTOR = (Enum and Enum.AbilityBehavior and Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING) or 1073741824
local B_AUTOCAST = (Enum and Enum.AbilityBehavior and Enum.AbilityBehavior.DOTA_ABILITY_BEHAVIOR_AUTOCAST) or 4096
local TEAM_FRIENDLY_BIT = 1
local function cast_vector(ability, sx, sy, ex, ey, ctx)
	local player = ctx.player or Players.GetLocal()
	if not player then return false end
	local hz = Entity.GetAbsOrigin(ctx.hero).z
	local sp, ep = Vector(sx, sy, hz), Vector(ex, ey, hz)
	local push = ctx.push == true
	local v_ord = (Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION) or 30
	Player.PrepareUnitOrders(player, v_ord, nil, ep, ability,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, ctx.hero, false, false, push, true, ctx.tag)
	Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, sp, ability,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, ctx.hero, false, false, push, true, ctx.tag)
	mark(ability)
	return true
end
local hb = {
	DISPATCH = {},
	vac_x = nil, vac_y = nil, vac_t = -99,
	acorn_x = nil, acorn_y = nil, acorn_t = -99,
	ward_x = nil, ward_y = nil, ward_t = -99,
	shrap_x = nil, shrap_y = nil, shrap_t = -99,
	mine_x = nil, mine_y = nil, mine_t = -99,
	stance_t = -99,
	last_ac_t = -99,
	last_cane_t = -99,
	chan_stop_t = -99,
	arctic_ff_t = -99,
	clone_micro_t = -99,
	clone_atk_t = -99,
	summon_micro_t = -99,
}
function hb.reset()
	hb.vac_x, hb.vac_y, hb.vac_t = nil, nil, -99
	hb.acorn_x, hb.acorn_y, hb.acorn_t = nil, nil, -99
	hb.ward_x, hb.ward_y, hb.ward_t = nil, nil, -99
	hb.shrap_x, hb.shrap_y, hb.shrap_t = nil, nil, -99
	hb.mine_x, hb.mine_y, hb.mine_t = nil, nil, -99
	hb.stance_t = -99
	hb.last_ac_t = -99
	hb.last_cane_t = -99
	hb.chan_stop_t = -99
	hb.arctic_ff_t = -99
	hb.clone_micro_t = -99
	fight.clone_micro_t = -99
	hb.clone_atk_t = -99
	hb.summon_micro_t = -99
end
function hb.valid_ab(ab)
	if not ab or not Entities.Contains(ab) then return false end
	if Entity.IsAbility then
		local ok, is_a = pcall(Entity.IsAbility, ab)
		if not (ok and is_a) then return false end
	end
	return true
end
function hb.find_ab(hero, names, allow_fn)
	for i = 1, #names do
		local ab = NPC.GetAbility(hero, names[i])
		if hb.valid_ab(ab) then
			if allow_fn and allow_fn(ab) == false then return nil end
			return ab
		end
	end
	return nil
end
function hb.ready_ok(hero, ab, ctx)
	if not ab or not ready(hero, ab) then return false end
	local blk = fight.ab_block and fight.ab_block[Entity.GetIndex(ab)]
	local bleft = blk and (blk - GameRules.GetGameTime())
	if bleft and bleft > 0 and bleft <= 3 then return false end
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	if ctx and ctx.max_cast_point and cp > ctx.max_cast_point then return false end
	return true, cp
end
function hb.ab_beh(ab)
	return Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab) or 0
end
function hb.ab_range(hero, ab, fallback)
	local base = Ability.GetCastRange(ab) or 0
	if base <= 0 then base = fallback or 0 end
	return base > 0 and (base + (NPC.GetCastRangeBonus(hero) or 0)) or 0
end
function hb.has_mod(hero, mod_name)
	return NPC.HasModifier(hero, mod_name)
end
function hb.enemies_in(units, px, py, r)
	local n, score = 0, 0
	local r2 = r * r
	for i = 1, #units do
		local u = units[i]
		local dx, dy = u.x - px, u.y - py
		if dx * dx + dy * dy <= r2 then
			n = n + 1
			score = score + (u.weight or 1)
		end
	end
	return n, score
end
function hb.best_ally(hero, rng, mode, units, cap, fr)
	local hx, hy = origin(hero)
	local team = Entity.GetTeamNum(hero)
	local all_h = fight.heroes()
	local best, best_v = nil, -99999
	for i = 1, #all_h do
		local a = all_h[i]
		if a ~= hero and Entities.Contains(a) and Entity.IsAlive(a) and not Entity.IsDormant(a) and not NPC.IsIllusion(a)
			and Entity.GetTeamNum(a) == team then
			local ax, ay = origin(a)
			local d = dist(hx, hy, ax, ay)
			if rng <= 0 or d <= rng + 40 then
				local ahp = Entity.GetHealth(a) / math.max(1, Entity.GetMaxHealth(a))
				if mode == "hurt" then
					local sc = (1.0 - ahp) * 100 - d * 0.01
					if sc > best_v and ahp < (cap or 2) then best_v, best = sc, a end
				elseif mode == "mana" then
					local mxm = NPC.GetMaxMana(a) or 0
					if mxm > 0 then
						local amp = (NPC.GetMana(a) or 0) / mxm
						local sc = (1.0 - amp) * 100 - d * 0.01
						if sc > best_v then best_v, best = sc, a end
					end
				elseif mode == "frontline" then
					local near_n = units and hb.enemies_in(units, ax, ay, fr or 420) or 0
					local sc = near_n * 10 + (1.0 - ahp) * 5 - d * 0.005
					if sc > best_v then best_v, best = sc, a end
				end
			end
		end
	end
	return best
end
function hb.hero_forward(hero)
	local ok_r, rot = pcall(Entity.GetRotation, hero)
	if not (ok_r and rot and rot.GetForward) then return nil, nil end
	local ok_f, fwd = pcall(rot.GetForward, rot)
	if not (ok_f and fwd) then return nil, nil end
	local fl = math.sqrt(fwd.x * fwd.x + fwd.y * fwd.y)
	if fl < 0.001 then return nil, nil end
	return fwd.x / fl, fwd.y / fl
end
function hb.cast_nt(ab, ctx)
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	local flags = hb.ab_beh(ab)
	Ability.CastNoTarget(ab, false, ctx.push == true, true, ctx.tag)
	mark(ab)
	return true, cp, (cp <= 0.03 and has(flags, B_NO_TARGET))
end
function hb.cast_tgt(ab, tgt, ctx)
	if ctx.hero and tgt ~= ctx.hero and Entities.Contains(tgt) and Entity.GetTeamNum(tgt) ~= Entity.GetTeamNum(ctx.hero) then
		local r = hb.ab_range(ctx.hero, ab, 0)
		if r > 0 then
			local hx, hy = origin(ctx.hero)
			local tx, ty = origin(tgt)
			if dist(hx, hy, tx, ty) > math.max(r, 150) + 150 then return false end
		end
	end
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	Ability.CastTarget(ab, tgt, false, ctx.push == true, true, ctx.tag)
	mark(ab)
	return true, cp, false
end
function hb.cast_pos(ab, x, y, ctx)
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	cast_point(ab, x, y, ctx)
	return true, cp, false
end
function hb.cast_vec(ab, sx, sy, ex, ey, ctx)
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	if cast_vector(ab, sx, sy, ex, ey, ctx) then
		return true, cp, false
	end
	return false
end
hb.SKIP_AUTOCAST = {
	lina_dragon_slave = "off", hoodwink_acorn_shot = true, snapfire_firesnap_cookie = true, axe_culling_blade = true,
	marci_grapple = true, marci_grapple_throw = true, mars_spear = true, shredder_timber_chain = true,
	dawnbreaker_celestial_hammer = true, marci_rebound = true, marci_companion_run = true,
	techies_suicide = true, techies_suicide_launch = true,
}
function fight.ensure_autocasts(hero, ctx, allow_fn)
	if not hero or not Entities.Contains(hero) or not Entity.IsAlive(hero) or NPC.HasState(hero, SILENCED) then return false end
	local t = GameRules.GetGameTime()
	if t < hb.last_ac_t then hb.last_ac_t = -99 end
	if t - hb.last_ac_t < 1.0 then return false end
	if (ctx and ctx.mana or 1) < 0.12 then return false end
	hb.last_ac_t = t
	if not Ability.GetAutoCastState or not Ability.ToggleMod then return false end
	for i = 0, 9 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if hb.valid_ab(ab) and (Ability.GetLevel(ab) or 0) > 0 and not Ability.IsHidden(ab) then
			local beh = hb.ab_beh(ab)
			if type(B_AUTOCAST) == "number" and B_AUTOCAST > 0 and has(beh, B_AUTOCAST) then
				local ok_n, an = pcall(Ability.GetName, ab)
				local skip = ok_n and type(an) == "string" and hb.SKIP_AUTOCAST[(an:lower():gsub("_dc$", ""))]
				local ok_s, st = pcall(Ability.GetAutoCastState, ab)
				if skip then
					if skip == "off" and ok_s and st then
						pcall(Ability.ToggleMod, ab, false, ctx and ctx.push == true or false, true, (ctx and ctx.tag) or "dc_ac")
						log("autocast off", an)
						return true
					end
				elseif ok_s and not st and (not allow_fn or allow_fn(ab)) then
					pcall(Ability.ToggleMod, ab, false, ctx and ctx.push == true or false, true, (ctx and ctx.tag) or "dc_ac")
					return true
				end
			end
		end
	end
	return false
end
hb.channels = {
	crystal_maiden = "crystal_maiden_freezing_field",
	hoodwink = "hoodwink_sharpshooter",
	mirana = "mirana_starfall",
	snapfire = "snapfire_mortimer_kisses",
	windrunner = "windrunner_powershot",
	oracle = "oracle_fortunes_end",
}
function fight.check_channel_stop(hero, tag, push, danger_fn, allow_fn)
	if not hero or not Entities.Contains(hero) or not Entity.IsAlive(hero) then return false end
	if not NPC.IsChannellingAbility(hero) then return false end
	local key = (NPC.GetUnitName(hero) or ""):lower():gsub("^npc_dota_hero_", ""):gsub("_dc$", "")
	local name = hb.channels[key]
	if not name then return false end
	if allow_fn and not hb.find_ab(hero, {name .. "_dc", name}, allow_fn) then return false end
	local t = GameRules.GetGameTime()
	if t < hb.chan_stop_t then hb.chan_stop_t = -99 end
	if t - hb.chan_stop_t < 0.12 then return false end
	local pos = Entity.GetAbsOrigin(hero)
	local hx, hy = pos.x, pos.y
	local hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
	local in_hazard = danger_fn and (danger_fn(hx, hy) or 0) > 0
	local magic_imm = NPC.HasState(hero, MAGIC_IMMUNE)
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if hname:find("crystal_maiden", 1, true) then
		local stop_ab = NPC.GetAbility(hero, "crystal_maiden_freezing_field_stop_dc")
			or NPC.GetAbility(hero, "crystal_maiden_freezing_field_stop")
		if hb.valid_ab(stop_ab) and (not allow_fn or allow_fn(stop_ab)) and not Ability.IsHidden(stop_ab) and ready(hero, stop_ab) then
			local arctic = (t - (hb.arctic_ff_t or -99)) < 11.0 or hb.has_mod(hero, "modifier_item_dark_carnival_relic_arctic_coat")
			local units = fight.enemies(hero, pos, arctic and 1400 or 950)
			if in_hazard or (hp < 0.30 and not magic_imm) or (#units == 0) then
				Ability.CastNoTarget(stop_ab, false, push == true, true, tag or "dc_chan")
				mark(stop_ab)
				hb.chan_stop_t = t
				local why_cm = in_hazard and "опасность под ногами" or (#units == 0 and "нет врагов рядом" or "критически мало HP")
				log("chan_stop: CM freezing_field", why_cm)
				return true
			end
		end
		return false
	end
	if hname:find("hoodwink", 1, true) then
		local rel = NPC.GetAbility(hero, "hoodwink_sharpshooter_release")
		if hb.valid_ab(rel) and (not allow_fn or allow_fn(rel)) and not Ability.IsHidden(rel) and ready(hero, rel) then
			local units = fight.enemies(hero, pos, 340)
			if in_hazard or hp < 0.34 or #units > 0 then
				Ability.CastNoTarget(rel, false, push == true, true, tag or "dc_chan")
				mark(rel)
				hb.chan_stop_t = t
				log("chan_stop: Hoodwink sharpshooter_release")
				return true
			end
		end
		return false
	end
	if hname:find("snapfire", 1, true) or hname:find("mirana", 1, true)
		or hname:find("windrunner", 1, true) or hname:find("oracle", 1, true) then
		local units = fight.enemies(hero, pos, 290)
		if in_hazard or (hp < 0.30 and not magic_imm) or (#units > 0 and hp < 0.50) then
			local player = Players.GetLocal()
			if player then
				Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_STOP, nil, Vector(0, 0, 0), nil,
					Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, false, false, push == true, true, tag or "dc_chan")
				hb.chan_stop_t = t
				log("chan_stop:", hname)
				return true
			end
		end
	end
	return false
end
function fight.micro_summons(hero, ctx)
	if fight.minions_enabled and not fight.minions_enabled() then return false end
	if not hero or not Entities.Contains(hero) or not Entity.IsAlive(hero) or not ctx or not ctx.units or #ctx.units == 0 then return false end
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if hname:find("arc_warden", 1, true) and hb.arc_warden_micro_clone then
		hb.arc_warden_micro_clone(hero, ctx)
	end
	return false
end
function fight.hero_brain_step(hero, ctx, allow_fn)
	if not hero or not Entities.Contains(hero) or not Entity.IsAlive(hero) or NPC.HasState(hero, SILENCED) or #ctx.units == 0 then
		return false, 0, false
	end
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	local key = hname:gsub("^npc_dota_hero_", ""):gsub("_dc$", "")
	local fn = hb.DISPATCH[key]
	if not fn then return false, 0, false end
	fight.ensure_autocasts(hero, ctx, allow_fn)
	local fired, cp, inst = fn(hero, ctx, allow_fn)
	if fired then
		return true, cp or 0.15, inst == true
	end
	return false, 0, false
end
do
	local prev_reset = fight._reset_brains
	fight._reset_brains = function()
		if prev_reset then prev_reset() end
		hb.reset()
	end
end
function hb.aw_is_my_double(hero, npc)
	if not npc or npc == hero or not Entities.Contains(npc) or not Entity.IsAlive(npc) or Entity.IsDormant(npc) then return false end
	if Entity.GetTeamNum(npc) ~= Entity.GetTeamNum(hero) then return false end
	local un = (NPC.GetUnitName(npc) or ""):lower()
	if not un:find("arc_warden", 1, true) then return false end
	if NPC.HasModifier(npc, "modifier_arc_warden_tempest_double")
		or NPC.HasModifier(npc, "modifier_item_dark_carnival_relic_riftshadow_crystal") then
		local own = Entity.GetOwner(npc)
		if own == hero then return true end
		if Entity.OwnedBy and Entity.OwnedBy(npc, hero) then return true end
		local lp = Players.GetLocal()
		if lp and Entity.IsControllableByPlayer and pcall(Entity.IsControllableByPlayer, npc, Player.GetPlayerID(lp)) then
			local ok_c, ctrl = pcall(Entity.IsControllableByPlayer, npc, Player.GetPlayerID(lp))
			if ok_c and ctrl then return true end
		end
		return lp and NPC.IsControllableByPlayer(npc, Player.GetPlayerID(lp)) or false
	end
	return false
end
fight.is_tempest_double = hb.aw_is_my_double
function hb.aw_clone_order(player, clone, ord, target, pos, ab, ctx)
	local push = ctx.push == true
	local ok = pcall(Player.PrepareUnitOrders, player, ord, target, pos or Vector(0, 0, 0), ab,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, clone, false, false, push, true, ctx.tag)
	if ok and ab then
		mark(ab)
		hb.aw_clone_mark_cast(clone, ab)
	end
	return ok
end
function hb.aw_clone_mark_cast(clone, ab)
	hb.clone_busy_until = hb.clone_busy_until or {}
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0.25
	if cp < 0.05 then cp = 0.05 end
	hb.clone_busy_until[Entity.GetIndex(clone)] = GameRules.GetGameTime() + cp + 0.06
	hb.clone_atk_t = -99
end
function hb.aw_clone_in_cast_phase(clone, t)
	local bu = hb.clone_busy_until and hb.clone_busy_until[Entity.GetIndex(clone)]
	if bu and t < bu then return true end
	if Ability.IsInAbilityPhase then
		for i = 0, 5 do
			local a = NPC.GetAbilityByIndex(clone, i)
			if a and hb.valid_ab(a) then
				local ok_p, in_p = pcall(Ability.IsInAbilityPhase, a)
				if ok_p and in_p then return true end
			end
		end
	end
	return false
end
hb.AW_CLONE_SELF_ITEMS = {
	"item_black_king_bar", "item_satanic", "item_crimson_guard", "item_pipe",
	"item_guardian_greaves", "item_mekansm", "item_manta", "item_shivas_guard",
	"item_blade_mail", "item_bloodstone", "item_phase_boots", "item_buckler",
}
hb.AW_CLONE_TARGET_ITEMS = {
	"item_bloodthorn", "item_orchid", "item_sheepstick", "item_nullifier",
	"item_ethereal_blade", "item_dagon_5", "item_dagon_4", "item_dagon_3", "item_dagon_2", "item_dagon",
	"item_rod_of_atos", "item_diffusal_blade", "item_disperser",
}
hb.AW_CLONE_POINT_ITEMS = {
	"item_gungir", "item_veil_of_discord", "item_crellas_crozier",
}
function hb.aw_clone_use_items(player, clone, hero, units, focus, ctx)
	if NPC.HasState(clone, MUTED) then return false end
	local cx, cy = origin(clone)
	local cz = Entity.GetAbsOrigin(clone).z
	local chp = Entity.GetHealth(clone) / math.max(1, Entity.GetMaxHealth(clone))
	local cmana = NPC.GetMana(clone) or 0
	local inv = {}
	for slot = 0, 5 do
		local it = NPC.GetItemByIndex(clone, slot)
		if it and hb.valid_ab(it) then
			local ok_n, nm = pcall(Ability.GetName, it)
			if ok_n and nm and nm ~= "" and ctx.allow_item and ctx.allow_item(it) then inv[nm] = it end
		end
	end
	local mj = inv["item_mjollnir"]
	if mj and ready(clone, mj) and Ability.IsCastable(mj, cmana) then
		local tgt = (Entity.IsAlive(hero) and not NPC.HasModifier(hero, "modifier_item_mjollnir_static")) and hero or clone
		if not NPC.HasModifier(tgt, "modifier_item_mjollnir_static") then
			return hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, tgt, nil, mj, ctx)
		end
	end
	for i = 1, #hb.AW_CLONE_SELF_ITEMS do
		local nm = hb.AW_CLONE_SELF_ITEMS[i]
		local it = inv[nm]
		if it and ready(clone, it) and Ability.IsCastable(it, cmana) then
			local ok_use = true
			if nm == "item_satanic" then ok_use = chp < 0.72
			elseif nm == "item_black_king_bar" then ok_use = chp < 0.55 or ctx.big
			elseif nm == "item_shivas_guard" then ok_use = hb.enemies_in(units, cx, cy, 850) >= 2
			elseif nm == "item_blade_mail" then ok_use = hb.enemies_in(units, cx, cy, 400) >= 2 end
			if ok_use then
				return hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET, nil, nil, it, ctx)
			end
		end
	end
	for i = 1, #hb.AW_CLONE_POINT_ITEMS do
		local nm = hb.AW_CLONE_POINT_ITEMS[i]
		local it = inv[nm]
		if it and ready(clone, it) and Ability.IsCastable(it, cmana) then
			local rng = hb.ab_range(clone, it, 950)
			local x, y, sc, hits = fight.best_circle(cx, cy, units, 420, rng, 0.2, focus)
			if x and (hits >= 2 or sc >= 2.2) then
				return hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, Vector(x, y, cz), it, ctx)
			end
		end
	end
	for i = 1, #hb.AW_CLONE_TARGET_ITEMS do
		local nm = hb.AW_CLONE_TARGET_ITEMS[i]
		local it = inv[nm]
		if it and ready(clone, it) and Ability.IsCastable(it, cmana) then
			local rng = hb.ab_range(clone, it, 850)
			local u = fight.best_unit(cx, cy, units, rng, 0, focus, true)
			if u and (u.big or u.hero or #units >= 2) then
				return hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, u.npc, nil, it, ctx)
			end
		end
	end
	local midas = inv["item_hand_of_midas"]
	if midas and ready(clone, midas) and Ability.IsCastable(midas, cmana) then
		local rng = hb.ab_range(clone, midas, 600)
		for i = 1, #units do
			local u = units[i]
			if not u.big and not u.hero and dist(cx, cy, u.x, u.y) <= rng then
				return hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, u.npc, nil, midas, ctx)
			end
		end
	end
	return false
end
function hb.arc_warden_micro_clone(hero, ctx)
	local t = GameRules.GetGameTime()
	if t < hb.clone_micro_t then hb.clone_micro_t, hb.clone_atk_t, hb.clone_busy_until = -99, -99, {} end
	if t - hb.clone_micro_t < 0.06 then return false end
	hb.clone_micro_t = t
	fight.clone_micro_t = t
	local player = ctx.player or Players.GetLocal()
	if not player then return false end
	local units = ctx.units
	if not units or #units == 0 then return false end
	local focus = ctx.focus
	local hx, hy = origin(hero)
	local hz = Entity.GetAbsOrigin(hero).z
	local h_alive = Entity.IsAlive(hero)
	local all_h = fight.heroes()
	local clones = {}
	for i = 1, #all_h do
		if hb.aw_is_my_double(hero, all_h[i]) then clones[#clones + 1] = all_h[i] end
	end
	if #clones == 0 then
		for _, npc in ipairs(fight.world()) do
			if hb.aw_is_my_double(hero, npc) then clones[#clones + 1] = npc end
		end
	end
	if #clones == 0 then return false end
	for ci = 1, #clones do
		local clone = clones[ci]
		if not NPC.IsStunned(clone) and not NPC.HasState(clone, HEXED) and not __hero_channel_like(clone)
			and not hb.aw_clone_in_cast_phase(clone, t) then
			local cx, cy = origin(clone)
			local cz = Entity.GetAbsOrigin(clone).z
			local cmana = NPC.GetMana(clone) or 0
			local acted = false
			if hb.aw_clone_use_items(player, clone, hero, units, focus, ctx) then
				acted = true
			end
			if not acted and not NPC.HasState(clone, SILENCED) then
				local mf = hb.find_ab(clone, {"arc_warden_magnetic_field_dc", "arc_warden_magnetic_field"}, ctx.allow_spell)
				if mf and ready(clone, mf) and Ability.IsCastable(mf, cmana) then
					local dbl = hb.has_mod(clone, "modifier_item_dark_carnival_relic_double_bubble")
						or hb.has_mod(hero, "modifier_item_dark_carnival_relic_double_bubble")
					local rng = hb.ab_range(clone, mf, 900)
					local main_has = hb.has_mod(hero, "modifier_arc_warden_magnetic_field_attack_speed")
					local clone_has = hb.has_mod(clone, "modifier_arc_warden_magnetic_field_attack_speed")
					if h_alive and (not main_has or dbl) and dist(cx, cy, hx, hy) <= rng then
						acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, Vector(hx, hy, hz), mf, ctx)
					elseif not clone_has or dbl then
						acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, Vector(cx, cy, cz), mf, ctx)
					end
				end
				if not acted then
					local sr = hb.find_ab(clone, {"arc_warden_summon_runes_dc"}, ctx.allow_spell)
					if sr and ready(clone, sr) and Ability.IsCastable(sr, cmana) then
						local rng = hb.ab_range(clone, sr, 1000)
						local rx, ry, rz = cx, cy, cz
						if h_alive and dist(cx, cy, hx, hy) <= rng - 40 then rx, ry, rz = hx, hy, hz end
						acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, Vector(rx, ry, rz), sr, ctx)
					end
				end
				if not acted then
					local flx = hb.find_ab(clone, {"arc_warden_flux_dc", "arc_warden_flux"}, ctx.allow_spell)
					if flx and ready(clone, flx) and Ability.IsCastable(flx, cmana) then
						local rng = hb.ab_range(clone, flx, 700)
						local u = fight.best_unit(cx, cy, units, rng, 0, focus, true)
						if u then
							acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, u.npc, nil, flx, ctx)
						end
					end
				end
				if not acted then
					local sw = hb.find_ab(clone, {"arc_warden_spark_wraith_dc", "arc_warden_spark_wraith"}, ctx.allow_spell)
					if sw and ready(clone, sw) and Ability.IsCastable(sw, cmana) and has(hb.ab_beh(sw), B_POINT) then
						local rng = hb.ab_range(clone, sw, 1800)
						local x, y, sc, hits = fight.best_circle(cx, cy, units, 350, rng, 0.9, focus)
						if x and hits >= 1 then
							acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, Vector(x, y, cz), sw, ctx)
						end
					end
				end
			end
			if not acted and (t - (hb.clone_atk_t or -99)) >= 0.35 then
				hb.clone_atk_t = t
				local chp = Entity.GetHealth(clone) / math.max(1, Entity.GetMaxHealth(clone))
				local near = fight.nearest(cx, cy, units)
				if chp < 0.42 and near and dist(cx, cy, near.x, near.y) < 300 then
					local dx, dy = cx - near.x, cy - near.y
					local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
					hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil,
						Vector(cx + dx / dl * 320, cy + dy / dl * 320, cz), nil, ctx)
				elseif focus and not NPC.IsAttacking(clone) then
					pcall(Player.AttackTarget, player, clone, focus.npc, false, false, true, ctx.tag)
				end
			end
		end
	end
	return true
end
function fight.aw_clone_tick(hero, tag, push, allow_spell, allow_item)
	if not hero or not Entities.Contains(hero) then return false end
	if fight.minions_enabled and not fight.minions_enabled() then return false end
	local t = GameRules.GetGameTime()
	if t >= hb.clone_micro_t and t - hb.clone_micro_t < 0.06 then return false end
	if t >= (hb.aw_tick_t or -99) and t - (hb.aw_tick_t or -99) < 0.06 then return false end
	hb.aw_tick_t = t
	if not (NPC.GetUnitName(hero) or ""):lower():find("arc_warden", 1, true) then return false end
	local clone
	local all_h = fight.heroes()
	for i = 1, #all_h do
		if hb.aw_is_my_double(hero, all_h[i]) then clone = all_h[i]; break end
	end
	if not clone then
		local w = fight.world()
		for i = 1, #w do
			if hb.aw_is_my_double(hero, w[i]) then clone = w[i]; break end
		end
	end
	if not clone then return false end
	local cp = Entity.GetAbsOrigin(clone)
	local units = fight.enemies(hero, cp, 1800)
	if #units == 0 then return false end
	local focus
	for i = 1, #units do
		local u = units[i]
		if u.hero and (not focus or dist(cp.x, cp.y, u.x, u.y) < dist(cp.x, cp.y, focus.x, focus.y)) then focus = u end
	end
	focus = focus or fight.nearest(cp.x, cp.y, units)
	local ctx = fight.context(hero, units, focus, tag, push)
	ctx.allow_spell, ctx.allow_item = allow_spell, allow_item
	return hb.arc_warden_micro_clone(hero, ctx)
end
function hb.arc_warden(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local near = fight.nearest(hx, hy, units)
	if not near then return false end
	local near_d = dist(hx, hy, near.x, near.y)
	local td = hb.find_ab(hero, {"arc_warden_tempest_double_dc", "arc_warden_tempest_double"}, allow_fn)
	if td and hb.ready_ok(hero, td, ctx) and near_d <= 1200 then
		local dx, dy = hx - near.x, hy - near.y
		local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
		return hb.cast_pos(td, hx + dx / dl * 140, hy + dy / dl * 140, ctx)
	end
	local mf = hb.find_ab(hero, {"arc_warden_magnetic_field_dc", "arc_warden_magnetic_field"}, allow_fn)
	if mf and hb.ready_ok(hero, mf, ctx) and near_d <= fighting_range(ctx) + 250 then
		local has_bubble = hb.has_mod(hero, "modifier_arc_warden_magnetic_field_attack_speed")
		local double_b = hb.has_mod(hero, "modifier_item_dark_carnival_relic_double_bubble")
		if not has_bubble or (double_b and (ctx.big or #units >= 3)) then
			return hb.cast_pos(mf, hx, hy, ctx)
		end
	end
	local sr = hb.find_ab(hero, {"arc_warden_summon_runes_dc"}, allow_fn)
	if sr and hb.ready_ok(hero, sr, ctx) and near_d <= 1200 then
		local fx, fy = hb.hero_forward(hero)
		local rx = hx + (fx or 0) * 85
		local ry = hy + (fy or 0) * 85
		return hb.cast_pos(sr, rx, ry, ctx)
	end
	local flx = hb.find_ab(hero, {"arc_warden_flux_dc", "arc_warden_flux"}, allow_fn)
	if flx and hb.ready_ok(hero, flx, ctx) then
		local rng = hb.ab_range(hero, flx, 700)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
		if u then
			return hb.cast_tgt(flx, u.npc, ctx)
		end
	end
	local sw = hb.find_ab(hero, {"arc_warden_spark_wraith_dc", "arc_warden_spark_wraith"}, allow_fn)
	if sw and hb.ready_ok(hero, sw, ctx) and has(hb.ab_beh(sw), B_POINT) then
		local rng = hb.ab_range(hero, sw, 1800)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 350, rng, 0.9, ctx.focus)
		if x and (hits >= 2 or sc >= 1.8 or ctx.mana >= 0.30) then
			return hb.cast_pos(sw, x, y, ctx)
		end
	end
	return false
end
hb.DISPATCH.arc_warden = hb.arc_warden
function hb.axe(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local helix = hb.find_ab(hero, {"axe_counter_helix_dc", "axe_counter_helix"}, allow_fn)
	if helix and hb.ready_ok(hero, helix, ctx) then
		local beh = hb.ab_beh(helix)
		if has(beh, B_NO_TARGET) and not has(beh, B_PASSIVE) then
			if hb.enemies_in(units, hx, hy, 320) >= 1 then
				return hb.cast_nt(helix, ctx)
			end
		end
	end
	local call = hb.find_ab(hero, {"axe_berserkers_call_dc", "axe_berserkers_call"}, allow_fn)
	local boss_room = false
	for i = 1, #units do
		if units[i].npc and NPC.IsBoss(units[i].npc) then boss_room = true; break end
	end
	if call and (ctx.hp > 0.5 or not boss_room) and hb.ready_ok(hero, call, ctx) then
		local n_call, sc_call = hb.enemies_in(units, hx, hy, 315)
		if n_call >= 3 or sc_call >= 3.0 or (n_call >= 1 and ctx.hp < 0.60) then
			local bm = NPC.GetItem(hero, "item_blade_mail", true)
			if bm and ctx.allow_item and ctx.allow_item(bm) and ready(hero, bm) and not NPC.HasState(hero, MUTED) then
				Ability.CastNoTarget(bm, false, ctx.push == true, true, ctx.tag)
				mark(bm)
			end
			return hb.cast_nt(call, ctx)
		end
	end
	local hunger = hb.find_ab(hero, {"axe_battle_hunger_dc"}, allow_fn)
	if hunger and hb.ready_ok(hero, hunger, ctx) then
		local rng = hb.ab_range(hero, hunger, 700)
		local n_near = hb.enemies_in(units, hx, hy, 650)
		local ally = hb.best_ally(hero, rng, "hurt", units, math.min(0.65, ctx.hp - 0.18))
		local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
		if ally and ahp < 0.65 and ctx.hp > ahp + 0.18 then
			return hb.cast_tgt(hunger, ally, ctx)
		elseif n_near >= 1 and (ctx.hp < 0.88 or ctx.big or n_near >= 3) then
			return hb.cast_tgt(hunger, hero, ctx)
		end
	end
	local cull = hb.find_ab(hero, {"axe_culling_blade_dc"}, allow_fn)
	if cull and hb.ready_ok(hero, cull, ctx) and ctx.hp >= 0.38 then
		local rng = hb.ab_range(hero, cull, 550)
		local thresh = special(cull, {"kill_threshold", "damage"})
		if thresh <= 0 then thresh = 350 end
		for i = 1, #units do
			local u = units[i]
			if (u.big or u.hero) and u.hp <= thresh * 1.15 and dist(hx, hy, u.x, u.y) <= rng then
				return hb.cast_pos(cull, u.x, u.y, ctx)
			end
		end
		if not ctx.kiting then
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 240, rng, 0.25, ctx.focus)
			if x and (hits >= 3 or (ctx.big and sc >= 3.0)) then
				return hb.cast_pos(cull, x, y, ctx)
			end
		end
	end
	return false
end
function hb.legion(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local pta = hb.find_ab(hero, {"legion_commander_press_the_attack"}, allow_fn)
	if pta and hb.ready_ok(hero, pta, ctx) then
		local rng = hb.ab_range(hero, pta, 700)
		local pyre = hb.has_mod(hero, "modifier_item_dark_carnival_relic_pyrebrand")
		local ally = hb.best_ally(hero, rng, "hurt", units, math.min(0.62, ctx.hp - 0.18))
		local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
		if ally and ahp < 0.62 and ctx.hp > ahp + 0.18 then
			return hb.cast_tgt(pta, ally, ctx)
		elseif hb.enemies_in(units, hx, hy, 650) >= 1 and (ctx.hp < 0.80 or pyre or ctx.big) then
			return hb.cast_tgt(pta, hero, ctx)
		end
	end
	local oo = hb.find_ab(hero, {"legion_commander_overwhelming_odds_dc", "legion_commander_overwhelming_odds"}, allow_fn)
	if oo and hb.ready_ok(hero, oo, ctx) then
		local rad = special(oo, {"radius"})
		if rad <= 0 then rad = 550 end
		local n_oo, sc_oo = hb.enemies_in(units, hx, hy, rad)
		if n_oo >= 2 or sc_oo >= 2.5 or (n_oo >= 1 and ctx.hp < 0.65) then
			return hb.cast_nt(oo, ctx)
		end
	end
	local ult = hb.find_ab(hero, {"legion_commander_gladiators_unite"}, allow_fn)
	if ult and hb.ready_ok(hero, ult, ctx) and precious_ok(ctx) then
		local rng = hb.ab_range(hero, ult, 500)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.2, ctx.focus)
		if x and (hits >= 3 or sc >= 3.5) then
			local ax, ay = hx * 0.35 + x * 0.65, hy * 0.35 + y * 0.65
			if hb.enemies_in(units, ax, ay, 450) < hb.enemies_in(units, x, y, 450) then ax, ay = x, y end
			return hb.cast_pos(ult, ax, ay, ctx)
		end
	end
	return false
end
function hb.mars(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local arena = hb.find_ab(hero, {"mars_arena_of_blood_dc", "mars_arena_of_blood"}, allow_fn)
	if arena and hb.ready_ok(hero, arena, ctx) and precious_ok(ctx) then
		local rng = hb.ab_range(hero, arena, 450)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 520, rng, 0.35, ctx.focus)
		if x and (hits >= 4 or sc >= 3.8) then
			return hb.cast_pos(arena, x, y, ctx)
		end
	end
	local spear = hb.find_ab(hero, {"mars_spear_dc", "mars_spear"}, allow_fn)
	if spear and hb.ready_ok(hero, spear, ctx) then
		local rng = hb.ab_range(hero, spear, 1100)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 180, rng, 1400, 0.25, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or ctx.big) then
			return hb.cast_pos(spear, x, y, ctx)
		end
	end
	local reb = hb.find_ab(hero, {"mars_gods_rebuke_dc", "mars_gods_rebuke"}, allow_fn)
	if reb and hb.ready_ok(hero, reb, ctx) then
		local total_r = hb.has_mod(hero, "modifier_item_dark_carnival_relic_total_rebuke")
		if not total_r or ctx.hp >= 0.42 then
			local rng = hb.ab_range(hero, reb, 500)
			local x, y, sc, hits = fight.best_line(hx, hy, units, 320, rng, 0, 0.2, ctx.focus)
			if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.25) then
				return hb.cast_pos(reb, x, y, ctx)
			end
		end
	end
	return false
end
function hb.dawnbreaker(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local lum = hb.find_ab(hero, {"dawnbreaker_luminosity_dc"}, allow_fn)
	if lum and hb.ready_ok(hero, lum, ctx) and has(hb.ab_beh(lum), B_NO_TARGET) then
		if hb.enemies_in(units, hx, hy, 550) >= 1 then
			return hb.cast_nt(lum, ctx)
		end
	end
	local sg = hb.find_ab(hero, {"dawnbreaker_solar_guardian"}, allow_fn)
	if sg and hb.ready_ok(hero, sg, ctx) and not ctx.kiting then
		local ally_hurt = hb.best_ally(hero, 0, "hurt", units, 0.45)
		if ally_hurt then
			local ahp = Entity.GetHealth(ally_hurt) / math.max(1, Entity.GetMaxHealth(ally_hurt))
			if ahp < 0.45 then
				local ax, ay = origin(ally_hurt)
				return hb.cast_pos(sg, ax, ay, ctx)
			end
		end
		if precious_ok(ctx) then
			local ally_fl = hb.best_ally(hero, 0, "frontline", units, nil, 520)
			if ally_fl then
				local ax, ay = origin(ally_fl)
				if hb.enemies_in(units, ax, ay, 520) >= 3 then
					return hb.cast_pos(sg, ax, ay, ctx)
				end
			end
		end
	end
	local sb = hb.find_ab(hero, {"dawnbreaker_fire_wreath"}, allow_fn)
	if sb and hb.ready_ok(hero, sb, ctx) and ctx.hp >= 0.35 then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 320, 380, 0, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.big) then
			return hb.cast_pos(sb, x, y, ctx)
		end
	end
	local ch = hb.find_ab(hero, {"dawnbreaker_celestial_hammer"}, allow_fn)
	if ch and hb.ready_ok(hero, ch, ctx) then
		local rng = hb.ab_range(hero, ch, 1100)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 240, rng, 1500, 0.25, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2) then
			return hb.cast_pos(ch, x, y, ctx)
		end
	end
	return false
end
function hb.spirit_breaker(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local bull = hb.find_ab(hero, {"spirit_breaker_bulldoze"}, allow_fn)
	if bull and hb.ready_ok(hero, bull, ctx) then
		if hb.enemies_in(units, hx, hy, 850) >= 2 or ctx.big or ctx.hp < 0.70 then
			return hb.cast_nt(bull, ctx)
		end
	end
	local pp = hb.find_ab(hero, {"spirit_breaker_planar_pocket"}, allow_fn)
	if pp and hb.ready_ok(hero, pp, ctx) then
		if hb.enemies_in(units, hx, hy, 700) >= 2 or ctx.big then
			return hb.cast_nt(pp, ctx)
		end
	end
	local ns = hb.find_ab(hero, {"spirit_breaker_nether_strike_dc", "spirit_breaker_nether_strike"}, allow_fn)
	if ns and hb.ready_ok(hero, ns, ctx) and precious_ok(ctx) and ctx.hp >= 0.36 then
		local beh = hb.ab_beh(ns)
		local rng = hb.ab_range(hero, ns, 750)
		if has(beh, B_POINT) then
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 350, rng, 0.4, ctx.focus)
			if x and (hits >= 3 or sc >= 3.0) then
				return hb.cast_pos(ns, x, y, ctx)
			end
		elseif has(beh, B_UNIT) then
			local f_ns = ctx.focus and (ctx.focus.big or ctx.focus.hero) and ctx.focus or nil
			local u = fight.best_unit(hx, hy, units, rng, 0, f_ns, false)
			if u and (u.big or u.hero) then
				return hb.cast_tgt(ns, u.npc, ctx)
			end
		end
	end
	local chg = hb.find_ab(hero, {"spirit_breaker_charge_of_darkness_dc", "spirit_breaker_charge_of_darkness"}, allow_fn)
	if chg and hb.ready_ok(hero, chg, ctx) and ctx.hp >= 0.46 and not ctx.kiting
		and not hb.has_mod(hero, "modifier_spirit_breaker_charge_of_darkness") then
		local f = ctx.focus
		local cap = math.min(hb.ab_range(hero, chg, 1600), 2000)
		local best_u, best_s = nil, -1
		for i = 1, #units do
			local u = units[i]
			local d = dist(hx, hy, u.x, u.y)
			if d > 420 and d <= cap and u.visible ~= false and not u.attack_only and not u.prio_destroy
				and not NPC.IsIllusion(u.npc) and (u.big or u.hero or #units >= 3) then
				local s = d + 150 * math.min(hb.enemies_in(units, u.x, u.y, 350) - 1, 4)
					+ ((u.big or u.hero) and 300 or 0) + ((f and f.npc == u.npc) and 150 or 0)
				if s > best_s then best_s, best_u = s, u end
			end
		end
		if best_u then
			return hb.cast_tgt(chg, best_u.npc, ctx)
		end
	end
	return false
end
function hb.kunkka(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local ts = hb.find_ab(hero, {"kunkka_torrent_storm"}, allow_fn)
	if ts and hb.ready_ok(hero, ts, ctx) and precious_ok(ctx) then
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 750, 1100, 0.5, ctx.focus)
		if x and (hits >= 4 or sc >= 3.8) then
			return hb.cast_pos(ts, x, y, ctx)
		end
	end
	local ship = hb.find_ab(hero, {"kunkka_ghostship"}, allow_fn)
	if ship and hb.ready_ok(hero, ship, ctx) and precious_ok(ctx) then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 425, 1300, 650, 0.5, ctx.focus)
		if x and (hits >= 3 or sc >= 3.2) then
			return hb.cast_pos(ship, x, y, ctx)
		end
	end
	local tor = hb.find_ab(hero, {"kunkka_torrent"}, allow_fn)
	if tor and hb.ready_ok(hero, tor, ctx) then
		local rng = hb.ab_range(hero, tor, 1300)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 240, rng, 1.1, ctx.focus)
		if x and hits >= 1 and (hits >= 2 or sc >= 2.2 or ctx.mana >= 0.35) then
			return hb.cast_pos(tor, x, y, ctx)
		end
	end
	local tw = hb.find_ab(hero, {"kunkka_tidal_wave"}, allow_fn)
	if tw and hb.ready_ok(hero, tw, ctx) then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 550, 1100, 700, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.4) then
			return hb.cast_pos(tw, x, y, ctx)
		end
	end
	local xm = hb.find_ab(hero, {"kunkka_x_marks_the_spot_dc"}, allow_fn)
	if xm and hb.ready_ok(hero, xm, ctx) and hb.has_mod(hero, "modifier_item_dark_carnival_relic_sea_legs") then
		if hb.enemies_in(units, hx, hy, 700) >= 2 then
			return hb.cast_nt(xm, ctx)
		end
	end
	return false
end
hb.DISPATCH.axe              = hb.axe
hb.DISPATCH.legion_commander = hb.legion
hb.DISPATCH.mars             = hb.mars
hb.DISPATCH.dawnbreaker      = hb.dawnbreaker
hb.DISPATCH.spirit_breaker   = hb.spirit_breaker
hb.DISPATCH.kunkka           = hb.kunkka
function hb.oracle(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local fp = hb.find_ab(hero, {"oracle_false_promise_dc", "oracle_false_promise"}, allow_fn)
	if fp and hb.ready_ok(hero, fp, ctx) then
		local rng = hb.ab_range(hero, fp, 850)
		local ally = hb.best_ally(hero, rng, "hurt", units, 0.34)
		local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
		if ally and ahp < 0.34 then
			return hb.cast_tgt(fp, ally, ctx)
		elseif ctx.hp < 0.32 and hb.enemies_in(units, hx, hy, 900) >= 1 then
			return hb.cast_tgt(fp, hero, ctx)
		end
	end
	local pf = hb.find_ab(hero, {"oracle_purifying_flames_dc", "oracle_purifying_flames"}, allow_fn)
	if pf and hb.ready_ok(hero, pf, ctx) then
		local rng = hb.ab_range(hero, pf, 850)
		local team = Entity.GetTeamNum(hero)
		for _, a in ipairs(fight.heroes()) do
			if Entity.IsAlive(a) and not Entity.IsDormant(a) and not NPC.IsIllusion(a) and Entity.GetTeamNum(a) == team then
				local ax, ay = origin(a)
				if dist(hx, hy, ax, ay) <= rng + 40 and (hb.has_mod(a, "modifier_oracle_false_promise")
					or hb.has_mod(a, "modifier_oracle_false_promise_timer")) then
					return hb.cast_tgt(pf, a, ctx)
				end
			end
		end
	end
	local fe = hb.find_ab(hero, {"oracle_fates_edict_dc"}, allow_fn)
	if fe and hb.ready_ok(hero, fe, ctx) then
		local rng = hb.ab_range(hero, fe, 700)
		local refl = hb.has_mod(hero, "modifier_item_dark_carnival_relic_fatespinners_threads")
		local ally = hb.best_ally(hero, rng, refl and "frontline" or "hurt", units, 0.72)
		local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
		if ally and (ahp < 0.72 or (refl and ctx.big)) and not hb.has_mod(ally, "modifier_oracle_fates_edict") then
			return hb.cast_tgt(fe, ally, ctx)
		elseif (ctx.hp < 0.72 or (refl and hb.enemies_in(units, hx, hy, 450) >= 2))
			and not hb.has_mod(hero, "modifier_oracle_fates_edict") then
			return hb.cast_tgt(fe, hero, ctx)
		end
	end
	local rod = hb.find_ab(hero, {"oracle_rain_of_destiny_dc", "oracle_rain_of_destiny"}, allow_fn)
	if rod and hb.ready_ok(hero, rod, ctx) then
		local rng = hb.ab_range(hero, rod, 650)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2) then
			return hb.cast_pos(rod, x, y, ctx)
		end
	end
	if pf and hb.ready_ok(hero, pf, ctx) then
		local rng = hb.ab_range(hero, pf, 850)
		local ally = hb.best_ally(hero, rng, "hurt", units, 0.50) or hb.best_ally(hero, rng, "hurt", units, 0.78)
		local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
		if ally and (ahp < 0.50 or (ahp < 0.78 and hb.has_mod(ally, "modifier_oracle_fates_edict"))) then
			return hb.cast_tgt(pf, ally, ctx)
		end
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
		if u then return hb.cast_tgt(pf, u.npc, ctx) end
	end
	local fend = hb.find_ab(hero, {"oracle_fortunes_end_dc", "oracle_fortunes_end"}, allow_fn)
	if fend and hb.ready_ok(hero, fend, ctx) and not ctx.kiting then
		local rng = hb.ab_range(hero, fend, 850)
		local u = fight.best_unit(hx, hy, units, rng, 300, ctx.focus, true)
		if u then return hb.cast_tgt(fend, u.npc, ctx) end
	end
	return false
end
function hb.dazzle(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local sg = hb.find_ab(hero, {"dazzle_shallow_grave"}, allow_fn)
	if sg and hb.ready_ok(hero, sg, ctx) then
		local rng = hb.ab_range(hero, sg, 900)
		local ally = hb.best_ally(hero, rng, "hurt", units, 0.34)
		local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
		if ally and ahp < 0.34 then
			return hb.cast_tgt(sg, ally, ctx)
		elseif ctx.hp < 0.32 and hb.enemies_in(units, hx, hy, 900) >= 1 then
			return hb.cast_tgt(sg, hero, ctx)
		end
	end
	local pt = hb.find_ab(hero, {"dazzle_poison_touch"}, allow_fn)
	if pt and hb.ready_ok(hero, pt, ctx) then
		local rng = hb.ab_range(hero, pt, 700)
		local u = fight.best_unit(hx, hy, units, rng, 280, ctx.focus, true)
		if u then return hb.cast_tgt(pt, u.npc, ctx) end
	end
	local sw = hb.find_ab(hero, {"dazzle_shadow_wave_dc", "dazzle_shadow_wave"}, allow_fn)
	if sw and hb.ready_ok(hero, sw, ctx) then
		local rng = hb.ab_range(hero, sw, 800)
		local ally_h = hb.best_ally(hero, rng, "hurt", units, 0.72)
		local ahp = ally_h and (Entity.GetHealth(ally_h) / math.max(1, Entity.GetMaxHealth(ally_h))) or 1
		if ally_h and ahp < 0.72 then
			return hb.cast_tgt(sw, ally_h, ctx)
		elseif ctx.hp < 0.72 then
			return hb.cast_tgt(sw, hero, ctx)
		else
			local ally_f = hb.best_ally(hero, rng, "frontline", units, nil, 240)
			if ally_f then
				local ax, ay = origin(ally_f)
				if hb.enemies_in(units, ax, ay, 240) >= 2 then
					return hb.cast_tgt(sw, ally_f, ctx)
				end
			end
			if hb.enemies_in(units, hx, hy, 240) >= 2 then
				return hb.cast_tgt(sw, hero, ctx)
			end
		end
	end
	local np = hb.find_ab(hero, {"dazzle_nothl_projection_dc"}, allow_fn)
	if np and hb.ready_ok(hero, np, ctx) and (precious_ok(ctx) or ctx.hp < 0.45) then
		local near = fight.nearest(hx, hy, units)
		if near then
			local dx, dy = near.x - hx, near.y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			return hb.cast_pos(np, hx + dx / dl * 200, hy + dy / dl * 200, ctx)
		end
	end
	return false
end
function hb.kotl(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local sf = hb.find_ab(hero, {"keeper_of_the_light_spirit_form"}, allow_fn)
	if sf and hb.ready_ok(hero, sf, ctx) and (precious_ok(ctx) or #units >= 3) then
		return hb.cast_nt(sf, ctx)
	end
	local ch = hb.find_ab(hero, {"keeper_of_the_light_chakra_magic"}, allow_fn)
	if ch and hb.ready_ok(hero, ch, ctx) then
		if fight.cast_spell(ch, ctx) then return true, 0.25, false end
	end
	local rb = hb.find_ab(hero, {"keeper_of_the_light_radiant_bind_dc", "keeper_of_the_light_radiant_bind"}, allow_fn)
	if rb and hb.ready_ok(hero, rb, ctx) then
		local rng = hb.ab_range(hero, rb, 750)
		local beh = hb.ab_beh(rb)
		if has(beh, B_POINT) then
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 300, rng, 0.2, ctx.focus)
			if x and (hits >= 2 or sc >= 2.2) then
				return hb.cast_pos(rb, x, y, ctx)
			end
		elseif has(beh, B_UNIT) then
			local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
			if u then return hb.cast_tgt(rb, u.npc, ctx) end
		end
	end
	local wisp = hb.find_ab(hero, {"keeper_of_the_light_will_o_wisp"}, allow_fn)
	if wisp and hb.ready_ok(hero, wisp, ctx) and precious_ok(ctx) then
		local rng = hb.ab_range(hero, wisp, 900)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 650, rng, 0.4, ctx.focus)
		if x and (hits >= 4 or sc >= 3.5) then
			return hb.cast_pos(wisp, x, y, ctx)
		end
	end
	local bl = hb.find_ab(hero, {"keeper_of_the_light_blinding_light"}, allow_fn)
	if bl and hb.ready_ok(hero, bl, ctx) then
		local rng = hb.ab_range(hero, bl, 600)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 550, rng, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or hb.enemies_in(units, hx, hy, 350) >= 1) then
			return hb.cast_pos(bl, x, y, ctx)
		end
	end
	local ill_sf = hb.find_ab(hero, {"keeper_of_the_light_spirit_form_illuminate"}, allow_fn)
	local ill = ill_sf or hb.find_ab(hero, {"keeper_of_the_light_illuminate"}, allow_fn)
	if ill and hb.ready_ok(hero, ill, ctx) then
		local is_sf = (ill == ill_sf) or hb.has_mod(hero, "modifier_keeper_of_the_light_spirit_form")
		if is_sf or (not ctx.kiting and ctx.hp >= 0.48 and hb.enemies_in(units, hx, hy, 320) == 0) then
			local x, y, sc, hits = fight.best_line(hx, hy, units, 375, 1550, 900, 0.65, ctx.focus)
			if x and (hits >= 2 or sc >= 2.0) then
				return hb.cast_pos(ill, x, y, ctx)
			end
		end
	end
	return false
end
function hb.cm(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()
	local cane = hb.find_ab(hero, {"dark_carnival_chilling_cane"}, allow_fn)
	if cane and (Ability.GetLevel(cane) or 0) > 0 and not Ability.IsHidden(cane) and (t - hb.last_cane_t) >= 0.8 then
		local is_on = Ability.GetToggleState(cane)
		if not is_on and ctx.mana >= 0.30 then
			Ability.Toggle(cane, false, ctx.push == true, true, ctx.tag)
			hb.last_cane_t = t
		elseif is_on and ctx.mana < 0.14 then
			Ability.Toggle(cane, false, ctx.push == true, true, ctx.tag)
			hb.last_cane_t = t
		end
	end
	local aura = hb.find_ab(hero, {"crystal_maiden_brilliance_aura_dc"}, allow_fn)
	if aura and hb.ready_ok(hero, aura, ctx) and has(hb.ab_beh(aura), B_UNIT) then
		local rng = hb.ab_range(hero, aura, 800)
		if ctx.mana < 0.72 then
			return hb.cast_tgt(aura, hero, ctx)
		end
		local ally = hb.best_ally(hero, rng, "mana", units)
		if ally then
			local mxm = NPC.GetMaxMana(ally) or 0
			if mxm > 0 and (NPC.GetMana(ally) or 0) / mxm < 0.55 then
				return hb.cast_tgt(aura, ally, ctx)
			end
		end
	end
	local fb = hb.find_ab(hero, {"crystal_maiden_frostbite_dc", "crystal_maiden_frostbite"}, allow_fn)
	if fb and hb.ready_ok(hero, fb, ctx) then
		local rng = hb.ab_range(hero, fb, 600)
		local igloo = hb.has_mod(hero, "modifier_item_dark_carnival_relic_miniature_igloo")
		if igloo and ctx.hp < 0.48 then
			return hb.cast_tgt(fb, hero, ctx)
		end
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
		if u and (u.big or u.hero or ctx.mana >= 0.25) then
			return hb.cast_tgt(fb, u.npc, ctx)
		end
	end
	local nova = hb.find_ab(hero, {"crystal_maiden_crystal_nova"}, allow_fn)
	if nova and hb.ready_ok(hero, nova, ctx) then
		local rng = hb.ab_range(hero, nova, 700)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 425, rng, 0.3, ctx.focus)
		if x and hits >= 1 and (hits >= 2 or sc >= 2.2 or ctx.mana >= 0.35) then
			return hb.cast_pos(nova, x, y, ctx)
		end
	end
	local ff = hb.find_ab(hero, {"crystal_maiden_freezing_field_dc", "crystal_maiden_freezing_field"}, allow_fn)
	if ff and hb.ready_ok(hero, ff, ctx) and precious_ok(ctx) then
		local beh = hb.ab_beh(ff)
		local safe = ctx.hp >= 0.50 or NPC.HasState(hero, MAGIC_IMMUNE)
			or hb.has_mod(hero, "modifier_item_glimmer_cape_fade") or hb.has_mod(hero, "modifier_item_crimson_guard_extra")
		if safe and not ctx.kiting then
			if has(beh, B_POINT) then
				local rng = hb.ab_range(hero, ff, 900)
				local x, y, sc, hits = fight.best_circle(hx, hy, units, 650, rng, 0.2, ctx.focus)
				if x and (hits >= 4 or sc >= 3.5) then
					hb.arctic_ff_t = t
					return hb.cast_pos(ff, x, y, ctx)
				end
			else
				local n_ff, sc_ff = hb.enemies_in(units, hx, hy, 720)
				if n_ff >= 4 or sc_ff >= 3.5 then
					return hb.cast_nt(ff, ctx)
				end
			end
		end
	end
	return false
end
function hb.dark_seer(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()
	local vac = hb.find_ab(hero, {"dark_seer_vacuum_dc", "dark_seer_vacuum"}, allow_fn)
	if vac and hb.ready_ok(hero, vac, ctx) then
		local rng = hb.ab_range(hero, vac, 550)
		local rad = special(vac, {"radius"})
		if rad <= 0 then rad = 450 end
		local x, y, sc, hits = fight.best_circle(hx, hy, units, rad, rng, 0.25, ctx.focus)
		if x and (hits >= 3 or sc >= 3.0) then
			hb.vac_x, hb.vac_y, hb.vac_t = x, y, t
			return hb.cast_pos(vac, x, y, ctx)
		end
	end
	local wall = hb.find_ab(hero, {"dark_seer_wall_of_replica_dc", "dark_seer_wall_of_replica"}, allow_fn)
	if wall and hb.ready_ok(hero, wall, ctx) and precious_ok(ctx) then
		local rng = hb.ab_range(hero, wall, 1000)
		local wx, wy
		if hb.vac_x and (t - hb.vac_t) <= 1.8 and dist(hx, hy, hb.vac_x, hb.vac_y) <= rng then
			wx, wy = hb.vac_x, hb.vac_y
		else
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 320, rng, 0.3, ctx.focus)
			if x and (hits >= 4 or sc >= 3.5) then wx, wy = x, y end
		end
		if wx then
			local dx, dy = wx - hx, wy - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			local nx, ny = dx / dl, dy / dl
			return hb.cast_vec(wall, wx, wy, wx - ny * 450, wy + nx * 450, ctx)
		end
	end
	local surge = hb.find_ab(hero, {"dark_seer_surge_dc", "dark_seer_surge"}, allow_fn)
	if surge and hb.ready_ok(hero, surge, ctx) then
		local rng = hb.ab_range(hero, surge, 600)
		if ctx.kiting or ctx.hp < 0.62 then
			return hb.cast_tgt(surge, hero, ctx)
		end
		local ally = hb.best_ally(hero, rng, "hurt", units, 0.62)
		if ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) < 0.62 then
			return hb.cast_tgt(surge, ally, ctx)
		end
	end
	local shell = hb.find_ab(hero, {"dark_seer_ion_shell"}, allow_fn)
	if shell and hb.ready_ok(hero, shell, ctx) then
		if fight.cast_spell(shell, ctx) then return true, 0.2, false end
		if has(hb.ab_beh(shell), B_POINT) then
			local rng = hb.ab_range(hero, shell, 700)
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 250, rng, 0.2, ctx.focus)
			if x and hits >= 2 then
				return hb.cast_pos(shell, x, y, ctx)
			end
		end
	end
	return false
end
hb.DISPATCH.oracle              = hb.oracle
hb.DISPATCH.dazzle              = hb.dazzle
hb.DISPATCH.keeper_of_the_light = hb.kotl
hb.DISPATCH.crystal_maiden      = hb.cm
hb.DISPATCH.dark_seer           = hb.dark_seer
function hb.venomancer(hero, ctx, allow_fn)
	if not Engine.IsInGame() or Engine.GetLevelNameShort() ~= "camp" then return false end
	local function live(n)
		return n and Entities.Contains(n) and Entity.IsAlive(n) and not Entity.IsDormant(n)
	end
	if not live(hero) or ctx.hero ~= hero then return false end
	local hx, hy = origin(hero)
	local units, focus, big = {}, nil, false
	for _, u in ipairs(ctx.units) do
		if u.visible ~= false and live(u.npc) then
			units[#units + 1] = u
			if ctx.focus and ctx.focus.npc == u.npc then focus = u end
			if u.big or u.hero then big = true end
		end
	end
	big = big or #units >= 4
	local t = GameRules.GetGameTime()
	local function available(name)
		local ab = hb.find_ab(hero, {name}, allow_fn)
		if ab and hb.valid_ab(ab) and hb.ready_ok(hero, ab, ctx) then return ab end
	end
	local choices = {}
	local function offer(ab, priority, target, x, y)
		local last = sent[Entity.GetIndex(ab)]
		local age = last and t >= last and t - last or 6
		choices[#choices + 1] = {ab = ab, score = priority + math.min(age, 6), target = target, x = x, y = y}
	end
	local kiss = available("venomancer_snakekiss")
	if kiss then
		local rng = hb.ab_range(hero, kiss, 600)
		local ally = hb.best_ally(hero, math.max(1, rng - 40), "hurt", units)
		local target, hp = hero, ctx.hp
		if hp >= 0.30 and hb.has_mod(hero, "modifier_item_bloodstone_active") then target, hp = nil, 1 end
		if live(ally) then
			local ahp = Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))
			if ahp < hp then target, hp = ally, ahp end
		end
		local locket = big and hb.has_mod(hero, "modifier_item_dark_carnival_relic_serpent_locket")
		if target and (hp < 0.65 or (locket and hp < 0.80)) then
			offer(kiss, hp < 0.32 and 9 or hp < 0.45 and 2.4 or hp < 0.65 and 1.6 or 0.4, target)
		end
	end
	local ward = available("venomancer_plague_ward")
	if ward and ctx.mana >= 0.12 and #units > 0 then
		local reach = math.max(0, hb.ab_range(hero, ward, 850) - 40)
		local anchor, best
		for _, u in ipairs(units) do
			local d = dist(hx, hy, u.x, u.y)
			if d <= reach + 420 then
				local score = (u.weight or 1) + (u == focus and 2 or 0) + (u.big and 2 or 0) - d * 0.001
				if not best or score > best then anchor, best = u, score end
			end
		end
		if anchor then
			local x, y, n = 0, 0, 0
			for _, u in ipairs(units) do
				if dist(anchor.x, anchor.y, u.x, u.y) <= 340 then
					x, y, n = x + u.x, y + u.y, n + 1
				end
			end
			local dx, dy = x / n - hx, y / n - hy
			local d = math.sqrt(dx * dx + dy * dy)
			local scale = math.min(reach, math.max(0, d - 130)) / math.max(1, d)
			local wx, wy = hx + dx * scale, hy + dy * scale
			if hb.ward_x and t >= hb.ward_t and t - hb.ward_t < 25
				and hb.has_mod(hero, "modifier_item_dark_carnival_relic_nesting_urn")
				and dist(hx, hy, hb.ward_x, hb.ward_y) <= reach
				and dist(x / n, y / n, hb.ward_x, hb.ward_y) <= 360 then
				wx, wy = hb.ward_x, hb.ward_y
			end
			offer(ward, 1.2, nil, wx, wy)
		end
	end
	local ult = available("venomancer_noxious_plague")
	if ult and precious_ok({units = units}) then
		local rng = hb.ab_range(hero, ult, 850)
		local target, best
		for _, u in ipairs(units) do
			if not u.attack_only and not u.immune and dist(hx, hy, u.x, u.y) <= rng then
				local count = hb.enemies_in(units, u.x, u.y, 450)
				if u.big or u.hero or count >= 3 then
					local score = count + (u.big and 4 or 0) + (u.hero and 2 or 0) + (u == focus and 1 or 0)
					if not best or score > best then target, best = u.npc, score end
				end
			end
		end
		if target then offer(ult, 1.4, target) end
	end
	local gale = available("venomancer_venomous_gale")
	if gale and #units > 0 then
		local rng = hb.ab_range(hero, gale, 850)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 250, rng, 1200, 0.1, focus)
		if x and (hits >= 2 or sc >= 2.2 or (big and hits >= 1)) then
			offer(gale, hits >= 3 and 1.3 or 0.8, nil, x, y)
		end
	end
	table.sort(choices, function(a, b) return a.score > b.score end)
	for _, c in ipairs(choices) do
		if hb.valid_ab(c.ab) and (not c.target or live(c.target)) then
			local ok, cp, inst
			if c.target then
				ok, cp, inst = hb.cast_tgt(c.ab, c.target, ctx)
			else
				ok, cp, inst = hb.cast_pos(c.ab, c.x, c.y, ctx)
			end
			if ok then
				if c.ab == ward then hb.ward_x, hb.ward_y, hb.ward_t = c.x, c.y, t end
				return ok, cp, inst
			end
		end
	end
	return false
end
function hb.gyro(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local flak = hb.find_ab(hero, {"gyrocopter_flak_cannon"}, allow_fn)
	if flak and hb.ready_ok(hero, flak, ctx) then
		local n_flak = hb.enemies_in(units, hx, hy, 1050)
		if n_flak >= 3 or (ctx.big and n_flak >= 1) then
			if ctx.hp < 0.72 and not NPC.HasState(hero, MUTED) then
				local sat = NPC.GetItem(hero, "item_satanic", true)
				if sat and ctx.allow_item and ctx.allow_item(sat) and ready(hero, sat) then
					Ability.CastNoTarget(sat, false, ctx.push == true, true, ctx.tag)
					mark(sat)
				end
			end
			return hb.cast_nt(flak, ctx)
		end
	end
	local mis = hb.find_ab(hero, {"gyrocopter_homing_missile_dc", "gyrocopter_homing_missile"}, allow_fn)
	if mis and hb.ready_ok(hero, mis, ctx) then
		local rng = hb.ab_range(hero, mis, 1050)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
		if u and (u.big or u.hero or ctx.mana >= 0.30) then
			return hb.cast_tgt(mis, u.npc, ctx)
		end
	end
	local rb = hb.find_ab(hero, {"gyrocopter_rocket_barrage_dc", "gyrocopter_rocket_barrage"}, allow_fn)
	if rb and hb.ready_ok(hero, rb, ctx) then
		local beh = hb.ab_beh(rb)
		if has(beh, B_POINT) or has(beh, B_UNIT) then
			local rng = hb.ab_range(hero, rb, 800)
			if has(beh, B_UNIT) then
				local ally = hb.best_ally(hero, rng, "frontline", units)
				if ally then
					local ax, ay = origin(ally)
					if hb.enemies_in(units, ax, ay, 420) >= 2 then
						return hb.cast_tgt(rb, ally, ctx)
					end
				end
			end
			if has(beh, B_POINT) then
				local x, y, sc, hits = fight.best_circle(hx, hy, units, 400, rng, 0.1, ctx.focus)
				if x and hits >= 2 then
					return hb.cast_pos(rb, x, y, ctx)
				end
			end
		else
			if hb.enemies_in(units, hx, hy, 420) >= 1 then
				return hb.cast_nt(rb, ctx)
			end
		end
	end
	local cd = hb.find_ab(hero, {"gyrocopter_call_down"}, allow_fn)
	if cd and hb.ready_ok(hero, cd, ctx) and precious_ok(ctx) then
		local rng = hb.ab_range(hero, cd, 1000)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 550, rng, 1.0, ctx.focus)
		if x and (hits >= 3 or sc >= 3.2) then
			return hb.cast_pos(cd, x, y, ctx)
		end
	end
	return false
end
function hb.sniper(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()
	local cg = hb.find_ab(hero, {"sniper_concussive_grenade"}, allow_fn)
	if cg and hb.ready_ok(hero, cg, ctx) then
		local near = fight.nearest(hx, hy, units)
		if near and dist(hx, hy, near.x, near.y) <= 380 then
			return hb.cast_pos(cg, (hx + near.x) * 0.5, (hy + near.y) * 0.5, ctx)
		end
	end
	local hs = hb.find_ab(hero, {"sniper_headshot_dc"}, allow_fn)
	if hs and hb.ready_ok(hero, hs, ctx) and has(hb.ab_beh(hs), B_POINT) then
		local rng = hb.ab_range(hero, hs, 600)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 300, rng, 0, 0.1, ctx.focus)
		if x and hits >= 1 then
			return hb.cast_pos(hs, x, y, ctx)
		end
	end
	local sh = hb.find_ab(hero, {"sniper_shrapnel"}, allow_fn)
	if sh and hb.ready_ok(hero, sh, ctx) then
		local rng = hb.ab_range(hero, sh, 1600)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.8, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2) then
			local same_spot = hb.shrap_x and (t - hb.shrap_t) < 4.5 and dist(x, y, hb.shrap_x, hb.shrap_y) < 340
			if not same_spot then
				hb.shrap_x, hb.shrap_y, hb.shrap_t = x, y, t
				return hb.cast_pos(sh, x, y, ctx)
			end
		end
	end
	local ta = hb.find_ab(hero, {"sniper_take_aim_dc", "sniper_take_aim"}, allow_fn)
	if ta and hb.ready_ok(hero, ta, ctx) and not ctx.kiting then
		local near = fight.nearest(hx, hy, units)
		if near then
			local nd = dist(hx, hy, near.x, near.y)
			if nd >= 420 and nd <= fighting_range(ctx) + 320 then
				return hb.cast_nt(ta, ctx)
			end
		end
	end
	local ass = hb.find_ab(hero, {"sniper_assassinate_dc", "sniper_assassinate"}, allow_fn)
	if ass and hb.ready_ok(hero, ass, ctx) and not ctx.kiting and hb.enemies_in(units, hx, hy, 420) == 0 then
		local rng = hb.ab_range(hero, ass, 2800)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, false)
		local reflect = false
		for _, m in ipairs(u and NPC.GetModifiers(u.npc) or {}) do
			if (Modifier.GetName(m) or ""):find("counterspell", 1, true) then reflect = true end
		end
		if u and not reflect and (u.big or u.hero or (hb.has_mod(hero, "modifier_item_dark_carnival_relic_training_scope") and #units >= 3)) then
			return hb.cast_tgt(ass, u.npc, ctx)
		end
	end
	return false
end
function hb.lina(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local fc = hb.find_ab(hero, {"lina_flame_cloak"}, allow_fn)
	if fc and hb.ready_ok(hero, fc, ctx) and (ctx.big or #units >= 3 or ctx.hp < 0.65) then
		return hb.cast_nt(fc, ctx)
	end
	local ds = hb.find_ab(hero, {"lina_dragon_slave_dc", "lina_dragon_slave"}, allow_fn)
	if ds and hb.ready_ok(hero, ds, ctx) then
		local rng = hb.ab_range(hero, ds, 1075)
		if hb.has_mod(hero, "modifier_item_dark_carnival_relic_dancing_dragon") then rng = math.max(rng, 1450) end
		local x, y, sc, hits = fight.best_line(hx, hy, units, 260, rng, 1200, 0.35, ctx.focus)
		if x and (hits >= 2 or sc >= 1.8 or ctx.mana >= 0.30) and leaves_ult_mana(hero, ds, ctx) then
			return hb.cast_pos(ds, x, y, ctx)
		end
	end
	local lsa = hb.find_ab(hero, {"lina_light_strike_array"}, allow_fn)
	if lsa and hb.ready_ok(hero, lsa, ctx) then
		local rng = hb.ab_range(hero, lsa, 625)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 250, rng, 0.6, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.35) and leaves_ult_mana(hero, lsa, ctx) then
			return hb.cast_pos(lsa, x, y, ctx)
		end
	end
	local lag = hb.find_ab(hero, {"lina_laguna_blade"}, allow_fn)
	if lag and hb.ready_ok(hero, lag, ctx) and precious_ok(ctx) then
		local rng = hb.ab_range(hero, lag, 600)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
		if u and (u.big or u.hero or (u.hp or 0) >= attack_damage(hero) * 3.0) then
			return hb.cast_tgt(lag, u.npc, ctx)
		end
	end
	return false
end
function hb.windrunner(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local wr = hb.find_ab(hero, {"windrunner_windrun_dc", "windrunner_windrun"}, allow_fn)
	if wr and hb.ready_ok(hero, wr, ctx) then
		local global_a = hb.has_mod(hero, "modifier_item_dark_carnival_relic_bladed_fletchettes")
		if ctx.hp < 0.72 or ctx.kiting or hb.enemies_in(units, hx, hy, 400) >= 1 or (global_a and #units >= 2) then
			return hb.cast_nt(wr, ctx)
		end
	end
	local gf = hb.find_ab(hero, {"windrunner_gale_force_dc", "windrunner_gale_force"}, allow_fn)
	if gf and hb.ready_ok(hero, gf, ctx) then
		local rng = hb.ab_range(hero, gf, 1200)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.2, ctx.focus)
		if x and (hits >= 3 or (hb.enemies_in(units, hx, hy, 420) >= 2)) then
			local dx, dy = x - hx, y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			return hb.cast_vec(gf, x, y, x + (dx / dl) * 500, y + (dy / dl) * 500, ctx)
		end
	end
	local sh = hb.find_ab(hero, {"windrunner_shackleshot_dc", "windrunner_shackleshot"}, allow_fn)
	if sh and hb.ready_ok(hero, sh, ctx) then
		local rng = hb.ab_range(hero, sh, 800)
		local u = fight.best_unit(hx, hy, units, rng, 280, ctx.focus, true)
		if u then return hb.cast_tgt(sh, u.npc, ctx) end
	end
	local ff = hb.find_ab(hero, {"windrunner_focusfire_dc", "windrunner_focusfire"}, allow_fn)
	if ff and hb.ready_ok(hero, ff, ctx) and precious_ok(ctx) then
		local tteam = Ability.GetTargetTeam(ff) or 0
		local can_whirl = has(tteam, TEAM_FRIENDLY_BIT) or hb.has_mod(hero, "modifier_item_dark_carnival_relic_scattering_prism")
		if can_whirl and #units >= 3 then
			local n_ff = hb.enemies_in(units, hx, hy, fighting_range(ctx) + 150)
			if n_ff >= 3 or (n_ff >= 2 and not (ctx.focus and ctx.focus.big)) then
				return hb.cast_tgt(ff, hero, ctx)
			end
		end
		local rng = hb.ab_range(hero, ff, 600)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, false)
		if u and (u.big or u.hero or (u.hp or 0) >= attack_damage(hero) * 3.0) then
			return hb.cast_tgt(ff, u.npc, ctx)
		end
	end
	local ps = hb.find_ab(hero, {"windrunner_powershot_dc", "windrunner_powershot"}, allow_fn)
	if ps and hb.ready_ok(hero, ps, ctx) and not ctx.kiting and ctx.hp >= 0.48 and hb.enemies_in(units, hx, hy, 320) == 0 then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 160, 2200, 3000, 0.5, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2) then
			return hb.cast_pos(ps, x, y, ctx)
		end
	end
	return false
end
function hb.mirana(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local flare = hb.find_ab(hero, {"mirana_solar_flare"}, allow_fn)
	if flare and hb.ready_ok(hero, flare, ctx) and precious_ok(ctx) then
		if hb.enemies_in(units, hx, hy, 1000) >= 3 or ctx.big then
			return hb.cast_nt(flare, ctx)
		end
	end
	local star = hb.find_ab(hero, {"mirana_starfall_dc", "mirana_starfall"}, allow_fn)
	if star and hb.ready_ok(hero, star, ctx) then
		local beh = hb.ab_beh(star)
		if has(beh, B_POINT) then
			if not ctx.kiting and ctx.hp >= 0.48 and hb.enemies_in(units, hx, hy, 300) == 0 then
				local rng = hb.ab_range(hero, star, 900)
				local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.3, ctx.focus)
				if x and (hits >= 3 or sc >= 3.0) then
					return hb.cast_pos(star, x, y, ctx)
				end
			end
		else
			local n_s, sc_s = hb.enemies_in(units, hx, hy, 620)
			if n_s >= 2 or sc_s >= 2.4 or (n_s >= 1 and ctx.mana >= 0.35) then
				return hb.cast_nt(star, ctx)
			end
		end
	end
	local arr = hb.find_ab(hero, {"mirana_arrow"}, allow_fn)
	if arr and hb.ready_ok(hero, arr, ctx) then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 140, 1500, 950, 0.25, ctx.focus)
		if x and (sc >= 2.0 or ctx.big or ctx.mana >= 0.35) then
			return hb.cast_pos(arr, x, y, ctx)
		end
	end
	local leap = hb.find_ab(hero, {"mirana_leap"}, allow_fn)
	if leap and hb.ready_ok(hero, leap, ctx) then
		local fx, fy = hb.hero_forward(hero)
		if fx then
			local lx, ly = hx + fx * 550, hy + fy * 550
			local land_n = hb.enemies_in(units, lx, ly, 300)
			local close_n = hb.enemies_in(units, hx, hy, 320)
			local moon = hb.has_mod(hero, "modifier_item_dark_carnival_relic_moonstrider_saddle")
			if land_n == 0 and ((close_n >= 2 and ctx.hp < 0.55) or (moon and ctx.big and close_n >= 1)) then
				return hb.cast_nt(leap, ctx)
			end
		end
	end
	return false
end
hb.DISPATCH.venomancer = hb.venomancer
hb.DISPATCH.gyrocopter = hb.gyro
hb.DISPATCH.sniper     = hb.sniper
hb.DISPATCH.lina       = hb.lina
hb.DISPATCH.windrunner = hb.windrunner
hb.DISPATCH.mirana     = hb.mirana
function hb.kez(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()
	local rdance = hb.find_ab(hero, {"kez_raptor_dance"}, allow_fn)
	if rdance and hb.ready_ok(hero, rdance, ctx) and precious_ok(ctx) then
		local n_rd, s_rd = hb.enemies_in(units, hx, hy, 450)
		if n_rd >= 3 or (ctx.big and n_rd >= 1 and s_rd >= 2.6) then
			return hb.cast_nt(rdance, ctx)
		end
	end
	local eslash = hb.find_ab(hero, {"kez_echo_slash"}, allow_fn)
	if eslash and hb.ready_ok(hero, eslash, ctx) then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 240, 620, 0, 0.25, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.25) then
			return hb.cast_pos(eslash, x, y, ctx)
		end
	end
	local gclaw = hb.find_ab(hero, {"kez_grappling_claw"}, allow_fn)
	if gclaw and hb.ready_ok(hero, gclaw, ctx) and ctx.hp >= 0.40 and not ctx.kiting then
		local rng = hb.ab_range(hero, gclaw, 800)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, false)
		if u and dist(hx, hy, u.x, u.y) >= 220 then
			return hb.cast_tgt(gclaw, u.npc, ctx)
		end
	end
	local kkat = hb.find_ab(hero, {"kez_kazurai_katana"}, allow_fn)
	if kkat and hb.ready_ok(hero, kkat, ctx) and has(hb.ab_beh(kkat), B_UNIT) then
		local u = fight.best_unit(hx, hy, units, 300, 0, ctx.focus, false)
		if u and (u.big or u.hero or (u.hp or 0) > attack_damage(hero) * 2.0) then
			return hb.cast_tgt(kkat, u.npc, ctx)
		end
	end
	local rveil = hb.find_ab(hero, {"kez_ravens_veil"}, allow_fn)
	if rveil and hb.ready_ok(hero, rveil, ctx) and (precious_ok(ctx) or ctx.hp < 0.45) then
		if hb.enemies_in(units, hx, hy, 650) >= 2 or ctx.hp < 0.45 then
			return hb.cast_nt(rveil, ctx)
		end
	end
	local frush = hb.find_ab(hero, {"kez_falcon_rush"}, allow_fn)
	if frush and hb.ready_ok(hero, frush, ctx) then
		if hb.enemies_in(units, hx, hy, 600) >= 1 then
			return hb.cast_nt(frush, ctx)
		end
	end
	local ttoss = hb.find_ab(hero, {"kez_talon_toss"}, allow_fn)
	if ttoss and hb.ready_ok(hero, ttoss, ctx) then
		local rng = hb.ab_range(hero, ttoss, 1100)
		local u = fight.best_unit(hx, hy, units, rng, 350, ctx.focus, true)
		if u then return hb.cast_tgt(ttoss, u.npc, ctx) end
	end
	local sw = hb.find_ab(hero, {"kez_switch_weapons"}, allow_fn)
	if sw and hb.ready_ok(hero, sw, ctx) and (t - (hb.stance_t or -99)) >= 2.2 and hb.enemies_in(units, hx, hy, 750) >= 1 then
		hb.stance_t = t
		return hb.cast_nt(sw, ctx)
	end
	return false
end
function hb.marci(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local gthrow = hb.find_ab(hero, {"marci_grapple_throw_dc"}, allow_fn)
	if gthrow and hb.ready_ok(hero, gthrow, ctx) then
		local rng = hb.ab_range(hero, gthrow, 650)
		local x, y, _, hits = fight.best_circle(hx, hy, units, 300, rng, 0.25, ctx.focus)
		if x and hits >= 1 then
			return hb.cast_pos(gthrow, x, y, ctx)
		end
		return hb.cast_pos(gthrow, hx, hy, ctx)
	end
	local bg = hb.find_ab(hero, {"marci_bodyguard_dc", "marci_bodyguard"}, allow_fn)
	if bg and hb.ready_ok(hero, bg, ctx) then
		local beh = hb.ab_beh(bg)
		if has(beh, B_NO_TARGET) and not has(beh, B_UNIT) then
			if hb.enemies_in(units, hx, hy, 700) >= 1 then
				return hb.cast_nt(bg, ctx)
			end
		else
			local rng = hb.ab_range(hero, bg, 600)
			local ally = hb.best_ally(hero, rng, "frontline", units)
			if ally and (ctx.big or hb.enemies_in(units, hx, hy, 700) >= 2) then
				return hb.cast_tgt(bg, ally, ctx)
			elseif ctx.hp < 0.65 and hb.enemies_in(units, hx, hy, 600) >= 1 then
				return hb.cast_tgt(bg, hero, ctx)
			end
		end
	end
	local ult = hb.find_ab(hero, {"marci_unleash"}, allow_fn)
	if ult and hb.ready_ok(hero, ult, ctx) and precious_ok(ctx) then
		local n_ul = hb.enemies_in(units, hx, hy, 550)
		if n_ul >= 2 or (ctx.big and n_ul >= 1) then
			return hb.cast_nt(ult, ctx)
		end
	end
	local sd = hb.find_ab(hero, {"marci_special_delivery_dc"}, allow_fn)
	if sd and hb.ready_ok(hero, sd, ctx) then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 220, 1000, 900, 0.15, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2) then
			return hb.cast_pos(sd, x, y, ctx)
		end
	end
	local grap = hb.find_ab(hero, {"marci_grapple_dc", "marci_grapple"}, allow_fn)
	if grap and hb.ready_ok(hero, grap, ctx) then
		local rng = hb.ab_range(hero, grap, 185)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, false)
		if u and dist(hx, hy, u.x, u.y) <= rng + 40 then
			return hb.cast_tgt(grap, u.npc, ctx)
		end
	end
	return false
end
function hb.void_spirit(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local rp = hb.find_ab(hero, {"void_spirit_resonant_pulse_dc", "void_spirit_resonant_pulse"}, allow_fn)
	if rp and hb.ready_ok(hero, rp, ctx) then
		if hb.enemies_in(units, hx, hy, 500) >= 1 then
			return hb.cast_nt(rp, ctx)
		end
	end
	local ar = hb.find_ab(hero, {"void_spirit_aether_remnant_dc", "void_spirit_aether_remnant"}, allow_fn)
	if ar and hb.ready_ok(hero, ar, ctx) then
		local rng = hb.ab_range(hero, ar, 850)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 260, rng, 0.25, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or ctx.mana >= 0.30) then
			local dx, dy = x - hx, y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			local nx, ny = dx / dl, dy / dl
			return hb.cast_vec(ar, x - nx * 120, y - ny * 120, x + nx * 350, y + ny * 350, ctx)
		end
	end
	local dis = hb.find_ab(hero, {"void_spirit_dissimilate"}, allow_fn)
	if dis and hb.ready_ok(hero, dis, ctx) then
		local n_d = hb.enemies_in(units, hx, hy, 450)
		if (ctx.hp < 0.48 and n_d >= 1) or n_d >= 3 or (ctx.big and n_d >= 1) then
			return hb.cast_nt(dis, ctx)
		end
	end
	local as = hb.find_ab(hero, {"void_spirit_astral_step"}, allow_fn)
	if as and hb.ready_ok(hero, as, ctx) and ctx.hp >= 0.44 and not ctx.kiting then
		local rng = hb.ab_range(hero, as, 900)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 200, rng, 0, 0.15, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2) then
			local dx, dy = x - hx, y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			local far = dl
			for i = 1, #units do
				local u = units[i]
				local ux, uy = u.x - hx, u.y - hy
				local along = (ux * dx + uy * dy) / dl
				local side = math.abs(ux * dy - uy * dx) / dl
				if along > far and along <= rng and side <= 100 + (u.hull or 24) * 0.5 then far = along end
			end
			local step_d = math.min(rng - 40, math.max(300, far + 140))
			local lx, ly = hx + dx / dl * step_d, hy + dy / dl * step_d
			if hb.enemies_in(units, lx, ly, 260) <= 3 then
				return hb.cast_pos(as, lx, ly, ctx)
			end
		end
	end
	return false
end
function hb.slark(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local sd = hb.find_ab(hero, {"darkcarnival_slark_shadow_dance", "slark_shadow_dance"}, allow_fn)
	if sd and hb.ready_ok(hero, sd, ctx) then
		if ctx.hp < 0.46 or (ctx.big and ctx.hp < 0.62 and hb.enemies_in(units, hx, hy, 450) >= 2) then
			return hb.cast_nt(sd, ctx)
		end
	end
	local ds = hb.find_ab(hero, {"slark_depth_shroud"}, allow_fn)
	if ds and hb.ready_ok(hero, ds, ctx) then
		local rng = hb.ab_range(hero, ds, 800)
		local ally = hb.best_ally(hero, rng, "hurt", units)
		local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
		if ally and ahp < 0.45 then
			local ax, ay = origin(ally)
			return hb.cast_pos(ds, ax, ay, ctx)
		elseif ctx.hp < 0.50 and hb.enemies_in(units, hx, hy, 600) >= 1 then
			return hb.cast_pos(ds, hx, hy, ctx)
		end
	end
	local dp = hb.find_ab(hero, {"darkcarnival_slark_dark_pact", "slark_dark_pact"}, allow_fn)
	if dp and hb.ready_ok(hero, dp, ctx) then
		if hb.enemies_in(units, hx, hy, 350) >= 1 then
			return hb.cast_nt(dp, ctx)
		end
	end
	local pnc = hb.find_ab(hero, {"darkcarnival_slark_pounce", "slark_pounce"}, allow_fn)
	if pnc and hb.ready_ok(hero, pnc, ctx) and ctx.hp >= 0.36 and ctx.focus then
		local fd = dist(hx, hy, ctx.focus.x, ctx.focus.y)
		if fd >= 110 and fd <= 620 then
			local fx, fy = hb.hero_forward(hero)
			if fx then
				local dot = ((ctx.focus.x - hx) * fx + (ctx.focus.y - hy) * fy) / fd
				if dot >= 0.80 then
					return hb.cast_nt(pnc, ctx)
				end
			end
		end
	end
	return false
end
function hb.ursa(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local enr = hb.find_ab(hero, {"ursa_enrage"}, allow_fn)
	if enr and hb.ready_ok(hero, enr, ctx) then
		local paws = hb.has_mod(hero, "modifier_item_dark_carnival_relic_rampage_paws")
		local n_close = hb.enemies_in(units, hx, hy, 450)
		if (ctx.hp < 0.54 and n_close >= 1) or (paws and (n_close >= 3 or (ctx.big and n_close >= 1))) or (ctx.big and n_close >= 2) then
			return hb.cast_nt(enr, ctx)
		end
	end
	local fs = hb.find_ab(hero, {"ursa_fury_swipes_dc", "ursa_fury_swipes"}, allow_fn)
	if fs and hb.ready_ok(hero, fs, ctx) and has(hb.ab_beh(fs), B_NO_TARGET) and not has(hb.ab_beh(fs), B_PASSIVE) then
		if hb.enemies_in(units, hx, hy, 850) >= 1 then
			return hb.cast_nt(fs, ctx)
		end
	end
	local op = hb.find_ab(hero, {"ursa_overpower"}, allow_fn)
	if op and hb.ready_ok(hero, op, ctx) and not hb.has_mod(hero, "modifier_ursa_overpower") then
		if hb.enemies_in(units, hx, hy, 650) >= 1 then
			return hb.cast_nt(op, ctx)
		end
	end
	local es = hb.find_ab(hero, {"ursa_earthshock"}, allow_fn)
	if es and hb.ready_ok(hero, es, ctx) then
		if hb.enemies_in(units, hx, hy, 385) >= 1 then
			return hb.cast_nt(es, ctx)
		end
	end
	return false
end
function hb.troll_warlord(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()
	local bt = hb.find_ab(hero, {"troll_warlord_battle_trance"}, allow_fn)
	if bt and hb.ready_ok(hero, bt, ctx) then
		local n_close = hb.enemies_in(units, hx, hy, 550)
		if (ctx.hp < 0.38 and n_close >= 1) or (precious_ok(ctx) and ctx.big and n_close >= 1 and ctx.hp < 0.72) then
			return hb.cast_nt(bt, ctx)
		end
	end
	local wam = hb.find_ab(hero, {"troll_warlord_whirling_axes_melee"}, allow_fn)
	if wam and hb.ready_ok(hero, wam, ctx) then
		if hb.enemies_in(units, hx, hy, 450) >= 1 then
			return hb.cast_nt(wam, ctx)
		end
	end
	local war = hb.find_ab(hero, {"troll_warlord_whirling_axes_ranged"}, allow_fn)
	if war and hb.ready_ok(hero, war, ctx) then
		local rng = hb.ab_range(hero, war, 950)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 240, rng, 1500, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.25) then
			return hb.cast_pos(war, x, y, ctx)
		end
	end
	local rage = hb.find_ab(hero, {"troll_warlord_berserkers_rage", "troll_warlord_switch_stance"}, allow_fn)
	if rage and hb.ready_ok(hero, rage, ctx) and (t - (hb.stance_t or -99)) >= 1.2 then
		local is_melee = Ability.GetToggleState(rage) or (NPC.GetAttackRange(hero) or 150) < 260
		local near = fight.nearest(hx, hy, units)
		local nd = near and dist(hx, hy, near.x, near.y) or 9999
		local want_melee = (not ctx.kiting) and nd <= 270 and ctx.hp >= 0.40
		local want_ranged = ctx.kiting or nd > 380 or ctx.hp < 0.34
		if (want_melee and not is_melee) or (want_ranged and is_melee) then
			hb.stance_t = t
			if has(hb.ab_beh(rage), B_TOGGLE) then
				Ability.Toggle(rage, false, ctx.push == true, true, ctx.tag)
				mark(rage)
				return true, 0, true
			else
				return hb.cast_nt(rage, ctx)
			end
		end
	end
	return false
end
hb.DISPATCH.kez           = hb.kez
hb.DISPATCH.marci         = hb.marci
hb.DISPATCH.void_spirit   = hb.void_spirit
hb.DISPATCH.slark         = hb.slark
hb.DISPATCH.ursa          = hb.ursa
hb.DISPATCH.troll_warlord = hb.troll_warlord
function hb.find_chain_tree(hx, hy, units, rng, escape_mode, dir_a)
	if not Trees or not Trees.GetAll then return nil, nil end
	local ok_t, all_t = pcall(Trees.GetAll)
	if not (ok_t and type(all_t) == "table") then return nil, nil end
	local best_x, best_y, best_sc = nil, nil, -999
	for i = 1, #all_t do
		local tr = all_t[i]
		local alive = not Tree or not Tree.IsActive or (pcall(Tree.IsActive, tr) and Tree.IsActive(tr))
		if alive and Entity.IsAlive(tr) then
			local tp = Entity.GetAbsOrigin(tr)
			local dx, dy = tp.x - hx, tp.y - hy
			local d = math.sqrt(dx * dx + dy * dy)
			if d >= 280 and d <= rng then
				local land_n = hb.enemies_in(units, tp.x, tp.y, 260)
				if escape_mode then
					if land_n == 0 then
						local sc = d * 0.01
						if dir_a then
							local cs = (dx * math.cos(dir_a) + dy * math.sin(dir_a)) / d
							sc = cs >= 0.35 and sc + cs * 10 or -999
						end
						if sc > best_sc then best_sc, best_x, best_y = sc, tp.x, tp.y end
					end
				elseif land_n <= 2 then
					local nx, ny = dx / d, dy / d
					local hits, wsum = 0, 0
					for j = 1, #units do
						local u = units[j]
						local rx, ry = u.x - hx, u.y - hy
						local along = rx * nx + ry * ny
						if along >= 60 and along <= d - 40 then
							local side = math.abs(rx * ny - ry * nx)
							if side <= 220 then hits, wsum = hits + 1, wsum + (u.weight or 1) end
						end
					end
					if hits >= 2 or wsum >= 2.8 then
						local sc = wsum - land_n * 1.5 - d * 0.001
						if sc > best_sc then best_sc, best_x, best_y = sc, tp.x, tp.y end
					end
				end
			end
		end
	end
	return best_x, best_y
end
function hb.timber(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local ra = hb.find_ab(hero, {"shredder_reactive_armor_dc", "shredder_reactive_armor"}, allow_fn)
	if ra and hb.ready_ok(hero, ra, ctx) and has(hb.ab_beh(ra), B_NO_TARGET) then
		if hb.enemies_in(units, hx, hy, 520) >= 1 then
			return hb.cast_nt(ra, ctx)
		end
	end
	local wd = hb.find_ab(hero, {"shredder_whirling_death_dc", "shredder_whirling_death"}, allow_fn)
	if wd and hb.ready_ok(hero, wd, ctx) then
		if hb.enemies_in(units, hx, hy, 325) >= 1 then
			return hb.cast_nt(wd, ctx)
		end
	end
	local ch_list = {"shredder_chakram", "shredder_chakram_2", "shredder_twisted_chakram"}
	for i = 1, #ch_list do
		local ch = hb.find_ab(hero, {ch_list[i]}, allow_fn)
		if ch and hb.ready_ok(hero, ch, ctx) and ctx.mana >= 0.18 then
			local rng = hb.ab_range(hero, ch, 1200)
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 240, rng, 0.4, ctx.focus)
			if x and (hits >= 2 or sc >= 2.2) then
				return hb.cast_pos(ch, x, y, ctx)
			end
		end
	end
	local tc = hb.find_ab(hero, {"shredder_timber_chain_dc", "shredder_timber_chain"}, allow_fn)
	local gt_tc = GameRules.GetGameTime()
	if gt_tc < (hb.tc_next or -99) - 1 then hb.tc_next = -99 end
	if tc and hb.ready_ok(hero, tc, ctx) and (gt_tc >= (hb.tc_next or -99) or (ctx.hp < 0.42 and hb.enemies_in(units, hx, hy, 350) >= 2)) then
		local rng = hb.ab_range(hero, tc, 1050)
		local escape = ctx.hp < 0.42 and hb.enemies_in(units, hx, hy, 350) >= 2
		if escape then
			local ex, ey, en = 0, 0, 0
			for i = 1, #units do
				if dist(hx, hy, units[i].x, units[i].y) <= 600 then ex, ey, en = ex + units[i].x, ey + units[i].y, en + 1 end
			end
			local tx, ty = hb.find_chain_tree(hx, hy, units, rng, true, en > 0 and math.atan(hy - ey / en, hx - ex / en) or nil)
			if not tx and en > 0 then tx, ty = hb.find_chain_tree(hx, hy, units, rng, true) end
			if tx then return hb.cast_pos(tc, tx, ty, ctx) end
			hb.tc_next = gt_tc + 0.6
		elseif ctx.hp >= 0.50 and not ctx.kiting then
			local tx, ty = hb.find_chain_tree(hx, hy, units, rng, false)
			if tx then return hb.cast_pos(tc, tx, ty, ctx) end
			hb.tc_next = gt_tc + 0.6
		end
	end
	return false
end
function hb.muerta(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local ult = hb.find_ab(hero, {"muerta_pierce_the_veil"}, allow_fn)
	if ult and hb.ready_ok(hero, ult, ctx) and (precious_ok(ctx) or ctx.hp < 0.42) then
		if hb.enemies_in(units, hx, hy, 900) >= 2 or ctx.big or ctx.hp < 0.42 then
			return hb.cast_nt(ult, ctx)
		end
	end
	local sb = hb.find_ab(hero, {"muerta_spectral_blast"}, allow_fn)
	if sb and hb.ready_ok(hero, sb, ctx) then
		local rng = hb.ab_range(hero, sb, 650)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 300, rng, 1200, 0.15, ctx.focus)
		if x and (hits >= 2 or sc >= 2.5 or hb.enemies_in(units, hx, hy, 360) >= 1) then
			return hb.cast_pos(sb, x, y, ctx)
		end
	end
	local call = hb.find_ab(hero, {"muerta_the_calling"}, allow_fn)
	if call and hb.ready_ok(hero, call, ctx) then
		local rng = hb.ab_range(hero, call, 700)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.35, ctx.focus)
		if x and hits >= 1 and (hits >= 2 or sc >= 2.2 or ctx.big) then
			return hb.cast_pos(call, x, y, ctx)
		end
	end
	local ds = hb.find_ab(hero, {"muerta_dead_shot"}, allow_fn)
	if ds and hb.ready_ok(hero, ds, ctx) then
		local beh = hb.ab_beh(ds)
		local rng = hb.ab_range(hero, ds, 1000)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
		if u then
			if type(B_VECTOR) == "number" and B_VECTOR > 0 and has(beh, B_VECTOR) then
				local bx, by = u.x + (u.x - hx), u.y + (u.y - hy)
				local best_d = 99999
				for i = 1, #units do
					local o = units[i]
					if o.npc ~= u.npc then
						local od = dist(u.x, u.y, o.x, o.y)
						if od < best_d and od <= 650 then best_d, bx, by = od, o.x, o.y end
					end
				end
				return hb.cast_vec(ds, u.x, u.y, bx, by, ctx)
			elseif has(beh, B_POINT) then
				return hb.cast_pos(ds, u.x, u.y, ctx)
			elseif has(beh, B_UNIT) then
				return hb.cast_tgt(ds, u.npc, ctx)
			end
		end
	end
	return false
end
function hb.hoodwink(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()
	local boom = hb.find_ab(hero, {"hoodwink_hunters_boomerang"}, allow_fn)
	if boom and hb.ready_ok(hero, boom, ctx) then
		local rng = hb.ab_range(hero, boom, 900)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 240, rng, 1100, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or ctx.big) then
			return hb.cast_pos(boom, x, y, ctx)
		end
	end
	local bw = hb.find_ab(hero, {"hoodwink_bushwhack"}, allow_fn)
	if bw and hb.ready_ok(hero, bw, ctx) then
		local rng = hb.ab_range(hero, bw, 1000)
		local net_s = hb.has_mod(hero, "modifier_item_dark_carnival_relic_bandits_net")
		if hb.acorn_x and (t - hb.acorn_t) <= 3.5 and dist(hx, hy, hb.acorn_x, hb.acorn_y) <= rng then
			if hb.enemies_in(units, hb.acorn_x, hb.acorn_y, 285) >= 1 then
				return hb.cast_pos(bw, hb.acorn_x, hb.acorn_y, ctx)
			end
		end
		if net_s then
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 265, rng, 0.35, ctx.focus)
			if x and (hits >= 2 or sc >= 2.5) then
				return hb.cast_pos(bw, x, y, ctx)
			end
		end
	end
	local ac = hb.find_ab(hero, {"hoodwink_acorn_shot"}, allow_fn)
	if ac and hb.ready_ok(hero, ac, ctx) then
		local rng = hb.ab_range(hero, ac, 900)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 300, rng, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.30) then
			hb.acorn_x, hb.acorn_y, hb.acorn_t = x, y, t
			return hb.cast_pos(ac, x, y, ctx)
		end
	end
	local scur = hb.find_ab(hero, {"hoodwink_scurry"}, allow_fn)
	if scur and hb.ready_ok(hero, scur, ctx) and not hb.has_mod(hero, "modifier_hoodwink_scurry_active") then
		local calt = hb.has_mod(hero, "modifier_item_dark_carnival_relic_conifer_caltrops")
		if ctx.kiting or ctx.hp < 0.65 or hb.enemies_in(units, hx, hy, 400) >= 1 or calt then
			return hb.cast_nt(scur, ctx)
		end
	end
	local dec = hb.find_ab(hero, {"hoodwink_decoy"}, allow_fn)
	if dec and hb.ready_ok(hero, dec, ctx) then
		if ctx.kiting or hb.enemies_in(units, hx, hy, 450) >= 2 then
			return hb.cast_nt(dec, ctx)
		end
	end
	local ss = hb.find_ab(hero, {"hoodwink_sharpshooter"}, allow_fn)
	if ss and hb.ready_ok(hero, ss, ctx) and not ctx.kiting and ctx.hp >= 0.48 and precious_ok(ctx) then
		if hb.enemies_in(units, hx, hy, 460) == 0 then
			local u = fight.best_unit(hx, hy, units, 2400, 0, ctx.focus, true)
			if u and (u.big or u.hero or #units >= 4) then
				return hb.cast_pos(ss, u.x, u.y, ctx)
			end
		end
	end
	return false
end
function hb.snapfire(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local shred = hb.find_ab(hero, {"snapfire_lil_shredder"}, allow_fn)
	if shred and hb.ready_ok(hero, shred, ctx) then
		if hb.enemies_in(units, hx, hy, fighting_range(ctx) + 250) >= 1 then
			return hb.cast_nt(shred, ctx)
		end
	end
	local blast = hb.find_ab(hero, {"snapfire_scatterblast"}, allow_fn)
	if blast and hb.ready_ok(hero, blast, ctx) then
		local rng = hb.ab_range(hero, blast, 800)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 280, rng, 1800, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.30) then
			return hb.cast_pos(blast, x, y, ctx)
		end
	end
	local cook = hb.find_ab(hero, {"snapfire_firesnap_cookie"}, allow_fn)
	if cook and hb.ready_ok(hero, cook, ctx) then
		local rng = hb.ab_range(hero, cook, 700)
		local sugar = hb.has_mod(hero, "modifier_item_dark_carnival_relic_sugarsnaps")
		if sugar and ctx.hp < 0.58 then
			local fx, fy = hb.hero_forward(hero)
			if fx and hb.enemies_in(units, hx + fx * 420, hy + fy * 420, 280) <= 1 then
				return hb.cast_tgt(cook, hero, ctx)
			end
		end
		local ally = hb.best_ally(hero, rng, sugar and "hurt" or "frontline", units)
		if ally then
			local ax, ay = origin(ally)
			if hb.enemies_in(units, ax, ay, 520) >= 2 then
				return hb.cast_tgt(cook, ally, ctx)
			end
		end
	end
	local ult = hb.find_ab(hero, {"snapfire_mortimer_kisses"}, allow_fn)
	if ult and hb.ready_ok(hero, ult, ctx) and not ctx.kiting and ctx.hp >= 0.50 and precious_ok(ctx) then
		if hb.enemies_in(units, hx, hy, 480) == 0 then
			local rng = hb.ab_range(hero, ult, 2400)
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 320, rng, 0.8, ctx.focus)
			if x and dist(hx, hy, x, y) >= 580 and (hits >= 3 or sc >= 3.2) then
				return hb.cast_pos(ult, x, y, ctx)
			end
		end
	end
	return false
end
function hb.techies(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()
	local tz = hb.find_ab(hero, {"techies_reactive_tazer_dc", "techies_reactive_tazer"}, allow_fn)
	if tz and hb.ready_ok(hero, tz, ctx) then
		local beh = hb.ab_beh(tz)
		if has(beh, B_UNIT) then
			local rng = hb.ab_range(hero, tz, 600)
			local coil = hb.has_mod(hero, "modifier_item_dark_carnival_relic_spare_coil")
			local ally = hb.best_ally(hero, rng, coil and "frontline" or "hurt", units)
			local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
			local ally_near = 0
			if ally and coil then
				local ax, ay = origin(ally)
				ally_near = hb.enemies_in(units, ax, ay, 450)
			end
			if ally and (ahp < 0.72 or ally_near >= 2) then
				return hb.cast_tgt(tz, ally, ctx)
			elseif ctx.hp < 0.75 or hb.enemies_in(units, hx, hy, 400) >= 1 then
				return hb.cast_tgt(tz, hero, ctx)
			end
		elseif has(beh, B_NO_TARGET) and (ctx.hp < 0.75 or hb.enemies_in(units, hx, hy, 400) >= 1) then
			return hb.cast_nt(tz, ctx)
		end
	end
	local sb = hb.find_ab(hero, {"techies_sticky_bomb"}, allow_fn)
	if sb and hb.ready_ok(hero, sb, ctx) then
		local rng = hb.ab_range(hero, sb, 1000)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 300, rng, 0.35, ctx.focus)
		if x and (hits >= 1 or sc >= 1.5) then
			return hb.cast_pos(sb, x, y, ctx)
		end
	end
	local lm = hb.find_ab(hero, {"techies_land_mines"}, allow_fn)
	if lm and hb.ready_ok(hero, lm, ctx) then
		local rng = hb.ab_range(hero, lm, 450)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 400, rng, 0.4, ctx.focus)
		if x and hits >= 1 then
			local too_close = hb.mine_x and (t - hb.mine_t) < 6.0 and dist(x, y, hb.mine_x, hb.mine_y) < 355
			if not too_close then
				hb.mine_x, hb.mine_y, hb.mine_t = x, y, t
				return hb.cast_pos(lm, x, y, ctx)
			end
		end
	end
	local bo = hb.find_ab(hero, {"techies_suicide"}, allow_fn)
	if bo and hb.ready_ok(hero, bo, ctx) and not ctx.kiting and ctx.hp >= 0.56 then
		local rng = hb.ab_range(hero, bo, 1000)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 400, rng, 0.75, ctx.focus)
		if x and (hits >= 3 or sc >= 3.5) then
			return hb.cast_pos(bo, x, y, ctx)
		end
	end
	return false
end
hb.DISPATCH.shredder = hb.timber
hb.DISPATCH.muerta   = hb.muerta
hb.DISPATCH.hoodwink = hb.hoodwink
hb.DISPATCH.snapfire = hb.snapfire
hb.DISPATCH.techies  = hb.techies
do
	local owned = {
		axe = {"axe_counter_helix", "axe_counter_helix_dc"},
		legion_commander = {"legion_commander_press_the_attack", "legion_commander_overwhelming_odds", "legion_commander_overwhelming_odds_dc", "legion_commander_gladiators_unite"},
		mars = {"mars_gods_rebuke", "mars_gods_rebuke_dc"},
		crystal_maiden = {"crystal_maiden_freezing_field", "crystal_maiden_freezing_field_dc", "crystal_maiden_brilliance_aura_dc"},
		sniper = {"sniper_assassinate", "sniper_assassinate_dc"},
		shredder = {"shredder_whirling_death", "shredder_whirling_death_dc", "shredder_chakram", "shredder_chakram_2", "shredder_twisted_chakram"},
	}
	fight.hb_owned = {}
	for k, list in pairs(owned) do
		if hb.DISPATCH[k] then
			for _, n in ipairs(list) do fight.hb_owned[n] = true end
		end
	end
end
function fight.chain_escape_tree(hx, hy, units, rng, dir_a)
	local gt = GameRules.GetGameTime()
	if gt < (hb.tc_next or -99) - 1 then hb.tc_next = -99 end
	if gt < (hb.tc_next or -99) then return nil, nil end
	local x, y = hb.find_chain_tree(hx, hy, units, rng, true, dir_a)
	if not x then hb.tc_next = gt + 0.6 end
	return x, y
end
end

return fight
end
local combo = {}

local fight = __require("assets.dc_fight")
local PAGES = __require("assets.dc_menu")
local shared = __require("assets.dc_shared")
function shared.globe_active(hero)
	if not hero or not Entities.Contains(hero) then return false end
	if NPC.HasModifier(hero, "modifier_dark_carnival_rolling_globe_on_ball") then return true end
	
	local dash = NPC.GetAbility(hero, "dark_carnival_rolling_globe_mad_dash")
	return dash and Entities.Contains(dash) and not Ability.IsHidden(dash) and Ability.IsActivated(dash) or false
end
local function cog_wheel_signal(hero)
	local pos = Entity.GetAbsOrigin(hero)
	if not pos then return false end
	for _, npc in ipairs(fight.world()) do
		if npc and Entities.Contains(npc) and Entity.IsEntity(npc) and not Entity.IsDormant(npc) then
			local name = NPC.GetUnitName(npc) or ""
			if name == "npc_dota_thinker" and NPC.HasModifier(npc, "modifier_dark_carnival_cogliacci_wheel_of_wonder_thinker") then
				local p = Entity.GetAbsOrigin(npc)
				if p and (p - pos):Length2D() < 2600 then return true end
			elseif name:find("cogliacci", 1, true) and Entity.IsAlive(npc)
				and Entity.GetTeamNum(npc) ~= Entity.GetTeamNum(hero) then
				local p = Entity.GetAbsOrigin(npc)
				if p and (p - pos):Length2D() <= 3400 then
					if (p - pos):Length2D() <= 900 and NPC.HasModifier(npc, "modifier_dark_carnival_cogliacci_unicycle_move") then return true end
					local wheel = NPC.GetAbility(npc, "dark_carnival_cogliacci_wheel_of_wonder")
					local move = NPC.GetAbility(npc, "dark_carnival_cogliacci_unicycle_move")
					if (wheel and Entities.Contains(wheel) and Ability.IsInAbilityPhase(wheel)) or (move and Entities.Contains(move) and Ability.IsInAbilityPhase(move)) then return true end
				end
			end
		end
	end
	return false
end

local checked, until_t = -1e9, -1e9
function shared.cog_wheels(hero,t)
    if t < checked then checked, until_t = -1e9, -1e9 end
    if t >= checked + 0.2 then
        checked = t
        if cog_wheel_signal(hero) then until_t = t + 0.45 end
    end
    return t < until_t
end

local TEXT = {
	en = {
		group = "Combo", enable = "Enable", key = "Hold Key", abilities = "Spells", items = "Items",
		enable_tip = "Hold in fight to cast spells and items near cursor.",
		key_tip = "Active while held.",
		beats = "Play Largo’s song on beat",
		abilities_tip = "Updates automatically for your current hero.",
		items_tip = "BKB and Manta are off by default.",
		no_hero = "Pick a hero first",
	},
	ru = {
		group = "Комбо", enable = "Включить", key = "Клавиша", abilities = "Скиллы", items = "Предметы",
		enable_tip = "Зажмите в бою — кастует скиллы и предметы у курсора.",
		key_tip = "Работает при удержании.",
		beats = "Играть ноты Ларго в такт",
		abilities_tip = "Список обновляется под текущего героя.",
		items_tip = "BKB и Manta выключены — их можно включить вручную.",
		no_hero = "Сначала выберите героя",
	},
}

local language_setting = Menu.Find("SettingsHidden", "", "", "", "Main", "Language")
local language_name = language_setting and language_setting:List()[language_setting:Get() + 1]
local language_code = language_name and language_name:match("%a+")
local S = TEXT[language_code] or TEXT.en

local CONFIG = "dc_standalone_combo"
local menu = PAGES.group("Carnival Core", "Combo")
menu:ForceLocalization(S.group)


do
    local names={
        ["arc_warden"]="Arc Warden",
        ["axe"]="Axe",
        ["bex"]="Bex & Bogg",
        ["crystal_maiden"]="Crystal Maiden",
        ["dark_seer"]="Dark Seer",
        ["dawnbreaker"]="Dawnbreaker",
        ["dazzle"]="Dazzle",
        ["gyrocopter"]="Gyrocopter",
        ["hoodwink"]="Hoodwink",
        ["invoker"]="Invoker",
        ["keeper_of_the_light"]="Keeper of the Light",
        ["kez"]="Kez",
        ["kunkka"]="Kunkka",
        ["largo"]="Largo",
        ["legion_commander"]="Legion Commander",
        ["lina"]="Lina",
        ["marci"]="Marci",
        ["mars"]="Mars",
        ["mirana"]="Mirana",
        ["muerta"]="Muerta",
        ["oracle"]="Oracle",
        ["snapfire"]="Snapfire",
        ["sniper"]="Sniper",
        ["spirit_breaker"]="Spirit Breaker",
        ["techies"]="Techies",
        ["shredder"]="Timbersaw",
        ["troll_warlord"]="Troll Warlord",
        ["ursa"]="Ursa",
        ["venomancer"]="Venomancer",
        ["void_spirit"]="Void Spirit",
        ["windrunner"]="Windranger"
    }
    local bars
    local textures,portraits={},{}
    local function meterIcon(label,kind,step)
        local key="hotab4_meter_"..kind.."_"..step
        local image=textures[key]
        if not image then
            local color=kind=="hp" and "#4cd88b" or "#4aa3ff"
            local fill=step>0 and ('<rect x="2" y="7" width="'..step..'" height="10" rx="2" fill="'..color..'"/>') or ""
            local svg='<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><rect x="0.5" y="5.5" width="23" height="13" rx="4" fill="#192027" stroke="'..color..'"/>'..fill..'</svg>'
            image=Render.LoadSvgString(svg,Vec2(48,48),key)
            if not image or image==0 then return end
            textures[key]=image
        end
        label:ImageHandle(image)
    end
    local function row(title,icon)
        local label=menu:Label(title.."  ·  —")
        local kind=title=="Здоровье" and "hp" or title=="Мана" and "mp"
        if not kind or not pcall(meterIcon,label,kind,0) then pcall(function() label:Icon(icon) end) end
        if title=="Герой" then
            pcall(function()
                bars=label:Gear("Hero bars"):Switch("Полоски рядом с меню",true)
            end)
        end
        local last,level
        return function(value,ratio)
            if kind then
                local step=math.floor((ratio or 0)*20+0.5)
                if ratio and ratio>0 and ratio<1 then step=math.max(1,math.min(19,step)) end
                if step~=level then pcall(meterIcon,label,kind,step) level=step end
                value=value:gsub(" / ","/")
            end
            if value~=last then
                label:ForceLocalization((kind and title.."  " or title.."  ·  ")..value)
                last=value
            end
        end
    end
    local heroRow=row("Герой","\u{f007}")
    local hpRow=row("Здоровье","\u{f004}")
    local manaRow=row("Мана","\u{f043}")
    local function amount(v,m)
        local cap=math.floor(m or 0)
        if not v or cap<=0 then return "—",0,0 end
        local n=math.min(cap,math.max(0,math.floor(v)))
        return string.format("%d / %d (%d%%)",n,cap,math.floor(n*100/cap)),n,cap
    end
    local function readHero()
        local h=Heroes.GetLocal()
        if not h or not Entities.Contains(h) then return end
        local id=NPC.GetUnitName(h):gsub("^npc_dota_hero_",""):gsub("_dc$","")
        local name=names[id] or id:gsub("_"," "):gsub("%f[%a]%a",string.upper)
        local hp,maximum=Entity.GetHealth(h),Entity.GetMaxHealth(h)
        local mp,capacity=NPC.GetMana(h),NPC.GetMaxMana(h)
        local healthText,hpValue,hpMax=amount(hp,maximum)
        local manaText,mpValue,mpMax=amount(mp,capacity)
        return name,healthText,manaText,hpValue,hpMax,mpValue,mpMax,id
    end
    local nextRead,stamp=0,0
    local title,font,bold,heroId
    local life={label="Здоровье",rgb={76,216,139}}
    local mana={label="Мана",rgb={74,163,255}}
    local function setValue(bar,text,n,cap,reset)
        bar.text=text
        bar.target=n and cap and cap>0 and math.min(1,math.max(0,n/cap)) or 0
        if reset or bar.target==0 then bar.value=bar.target end
    end
    local function refresh()
        local now=os.clock()
        if now<nextRead then return end
        nextRead=now+0.15
        local ok,name,hp,mp,h,maxH,m,maxM,id=pcall(readHero)
        heroId=id
        if not ok then name=nil end
        if name then
            setValue(life,hp,h,maxH,title~=name)
            setValue(mana,mp,m,maxM,title~=name)
        end
        title=name
        heroRow(name or "—")
        hpRow(name and hp or "—",name and life.target)
        manaRow(name and mp or "—",name and mana.target)
    end
    local function drawBars()
        if not title or (bars and not bars:Get()) or not Menu.Opened() then stamp=0 return end
        local pos,size,screen=Menu.Pos(),Menu.Size(),Render.ScreenSize()
        if size.x<=0 or size.y<=0 then return end
        local scale=math.min(1.45,math.max(0.85,Menu.Scale()/100))
        local w,h,gap=250*scale,126*scale,10*scale
        local x,y=pos.x+size.x+gap,pos.y
        if x+w>screen.x-6 then
            x=pos.x-w-gap
            if x<6 then
                x=pos.x+size.x-w
                y=pos.y+size.y+gap
                if y+h>screen.y-6 then y=pos.y-h-gap end
                if y<6 then return end
            end
        end
        x=math.floor(math.max(6,math.min(x,screen.x-w-6)))
        y=math.floor(math.max(6,math.min(y,screen.y-h-6)))
        local function at(a,b)return Vec2(x+a*scale,y+b*scale) end
        local function rect(a,b,c,d,col,r) Render.FilledRect(at(a,b),at(c,d),col,r*scale) end
        local function smooth(weight)
            local ok,f=pcall(function()
                return Render.LoadFont("Segoe UI",Enum.FontCreate.FONTFLAG_ANTIALIAS,weight)
            end)
            if ok and f and f~=0 then return f end
            return Render.LoadFont("Arial",0,weight)
        end
        font=font or smooth(500)
        bold=bold or smooth(700)
        local now=os.clock()
        local blend=stamp==0 and 1 or 1-math.exp(-14*math.max(0,now-stamp))
        stamp=now
        rect(0,2,250,128,Color(0,0,0,88),11)
        rect(0,0,250,126,Color(53,56,62,250),10)
        rect(1,1,249,125,Color(16,18,22,253),9)
        local portrait=portraits[heroId]
        if portrait==nil then
            local ok,img=pcall(Render.LoadImage,"panorama/images/heroes/npc_dota_hero_"..heroId.."_png.vtex_c")
            portrait=ok and img~=0 and img or false
            portraits[heroId]=portrait
        end
        local drawn=portrait and pcall(Render.Image,portrait,at(14,7),Vec2(46*scale,26*scale),Color(255,255,255,255),5)
        if not drawn then rect(14,12,17,28,Color(249,65,66,255),1.5) end
        Render.Text(bold,16*scale,title,at(drawn and 69 or 25,10),Color(245,245,248,255))
        local function meter(bar,top)
            local rgb=bar.rgb
            local color=Color(rgb[1],rgb[2],rgb[3],255)
            bar.value=bar.value+(bar.target-bar.value)*blend
            if math.abs(bar.target-bar.value)<0.001 then bar.value=bar.target end
            Render.Text(bold,13*scale,bar.label,at(14,top),color)
            local width=Render.TextSize(font,13*scale,bar.text).x
            Render.Text(font,13*scale,bar.text,at(236-width/scale,top),Color(222,225,230,255))
            rect(14,top+21,236,top+29,Color(43,47,54,255),4)
            if bar.value>0 then
                local len=math.max(2,222*bar.value)
                rect(14,top+21,14+len,top+29,color,math.min(4,len/2))
            end
        end
        meter(life,40)
        meter(mana,82)
    end
    local previous=combo.OnFrame
    combo.OnFrame=function(...)
        pcall(refresh)
        pcall(drawBars)
        if previous then return previous(...) end
    end
end

local ui = {}
ui.enable = menu:Find("Enable") or menu:Switch("Enable", true, "\u{f0e7}")
ui.enable:ForceLocalization(S.enable)
ui.enable:ToolTip(S.enable_tip)
ui.key = menu:Find("Combo Key") or menu:Bind("Combo Key", Enum.ButtonCode.KEY_R, "\u{f11c}")
ui.key:ForceLocalization(S.key)
ui.key:ToolTip(S.key_tip)
ui.beats = menu:Find("Largo Beat Assist") or menu:Switch("Largo Beat Assist", false)
ui.beats:ForceLocalization(S.beats)

ui.abilities = menu:Find("Combo Abilities") or menu:MultiSelect("Combo Abilities", {}, true)
ui.abilities:ForceLocalization(S.abilities)
ui.abilities:ToolTip(S.abilities_tip)

local item_list = {}
for _, name in ipairs(fight.COMBO_ITEMS) do
	item_list[#item_list + 1] = {name, fight.item_icon_path(name), not fight.ITEMS[name].dodge}
end
ui.items = menu:Find("Combo Items") or menu:MultiSelect("Combo Items", item_list, false)
do
	local listed = {}
	for _, name in ipairs(fight.COMBO_ITEMS) do listed[name] = true end
	fight.brain_item_enabled = function(name) return not listed[name] or ui.items:Get(name) end
end
ui.items:ForceLocalization(S.items)
ui.items:ToolTip(S.items_tip)

local shown = ""

local function spell_allowed(name)
	return Config.ReadInt(CONFIG, "spell:" .. name, 1) == 1
end

local function refresh_abilities(hero)
	local names = {}
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if hname:find("invoker", 1, true) and fight.INVOKER_ALL_SPELLS then
		for _, n in ipairs(fight.INVOKER_ALL_SPELLS) do names[#names + 1] = n end
	else
		for _, ab in ipairs(fight.hero_spells(hero)) do names[#names + 1] = Ability.GetName(ab) end
	end
	local key = table.concat(names, ",")
	if key == shown then return end
	shown = key
	local list = {}
	for _, name in ipairs(names) do list[#list + 1] = {name, fight.spell_icon_path(name), spell_allowed(name)} end
	ui.abilities:Update(list, true)
end

ui.abilities:SetCallback(function(this)
	for _, name in ipairs(this:List()) do
		Config.WriteInt(CONFIG, "spell:" .. name, this:Get(name) and 1 or 0)
	end
end)

local TAG = "dc_standalone_combo"
local SEARCH = 1600
local EARLY = {blink = true, toggle = true, buff = true, self = true, disable = true, pull = true}

local state = {next_action = 0, next_attack = 0, attack_target = nil, next_list = 0}

local function in_mode()
	return Engine.GetLevelNameShort() == "camp"
end

local function pick_focus(units, cx, cy, hx, hy)
	local best, pick = math.huge, nil
	for _, u in ipairs(units) do
		local d = fight.dist(cx, cy, u.x, u.y)
		if u.hero and d < 900 and d < best then best, pick = d, u end
	end
	if pick then return pick end
	for _, u in ipairs(units) do
		local d = fight.dist(cx, cy, u.x, u.y)
		if d < 600 and d < best then best, pick = d, u end
	end
	return pick or fight.nearest(hx, hy, units)
end

local function try_items(ctx, early)
	local items = fight.items_in_order(ctx.hero, function(name) return fight.ITEMS[name] ~= nil and ui.items:Get(name) end)
	for _, item in ipairs(items) do
		local spec = fight.item_spec(item)
		if spec and (EARLY[spec.role] == true) == early and fight.use_item(item, ctx) then return true end
	end
	return false
end

local function try_spells(ctx)
	for _, ab in ipairs(fight.combo_order(ctx.hero)) do
		if ui.abilities:Get(Ability.GetName(ab)) and fight.cast_spell(ab, ctx) then
			return Ability.GetCastPoint(ab, true) or 0
		end
	end
	return nil
end

local function keep_attacking(ctx, now, cursor)
	if now < state.next_attack then return end
	local hero, player = ctx.hero, ctx.player
	local target = ctx.focus
	if target then
		if state.attack_target ~= target.npc or not NPC.IsAttacking(hero) then
			Player.AttackTarget(player, hero, target.npc, false, ctx.push == true, true, TAG)
			state.attack_target = target.npc
		end
		state.next_attack = now + 0.3
	else
		if ctx.push then
			Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, cursor, nil,
				Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, false, false, true, true, TAG)
		else
			NPC.MoveTo(hero, cursor, false, false, nil, true, TAG)
		end
		state.attack_target = nil
		state.next_attack = now + 0.15
	end
end

function combo.OnUpdate()
	local down = ui.key:IsDown()
	local tc = os.clock()
	if not down then
		state.attack_target = nil
		if tc < (state._idle_next or 0) then return end
		state._idle_next = tc + 2.0
		if not ui.enable:Get() or not in_mode() then return end
		local hero = Heroes.GetLocal()
		if hero then refresh_abilities(hero) end
		return
	end
	if not ui.enable:Get() or not in_mode() then return end
	local hero = Heroes.GetLocal()
	if not hero then return end
	local now = GameRules.GetGameTime()
	if now >= state.next_list then
		state.next_list = now + 1
		refresh_abilities(hero)
	end
	local push = true
	local hname_l = (NPC.GetUnitName(hero) or ""):lower()
	local is_invoker = hname_l:find("invoker", 1, true) ~= nil
	local is_bex = hname_l:find("bex", 1, true) ~= nil
	if not Entity.IsAlive(hero) or now < (shared.dodge_until or 0) or shared.globe_active(hero) or shared.cog_wheels(hero, now) then return end
	if is_invoker and fight.invoker_fast_tick then
		fight.invoker_fast_tick(hero, TAG, false)
	end
	if hname_l:find("largo", 1, true) and ui.beats:Get() and not fight.busy(hero)
		and fight.largo_beat_tick(hero, TAG, push) then
		state.next_action = math.max(state.next_action, now + 0.1)
		return
	end
	if now < state.next_action then return end
	if NPC.IsChannellingAbility(hero) then
		local pos_c = Entity.GetAbsOrigin(hero)
		if fight.kotl_check_release and fight.kotl_check_release(hero, fight.enemies(hero, pos_c, 500), TAG, push, shared.danger_at) then
			state.next_action = now + 0.08
			return
		end
		if is_bex and fight.bex_check_shriek_stop and fight.bex_check_shriek_stop(hero, fight.enemies(hero, pos_c, 1050), TAG, push, shared.danger_at) then
			state.next_action = now + 0.08
			return
		end
	end
	if fight.busy(hero) then return end
	if fight.recall_chakram(hero, TAG, push) then
		state.next_action = now + 0.1
		return
	end

	local hx, hy = fight.origin(hero)
	local cursor = Input.GetWorldCursorPos()
	local units = fight.enemies(hero, Entity.GetAbsOrigin(hero), SEARCH)
	local focus = #units > 0 and pick_focus(units, cursor.x, cursor.y, hx, hy) or nil
	local ctx = fight.context(hero, units, focus, TAG, push)

	if #units > 0 then
		if try_items(ctx, true) then
			state.next_action = now + 0.1
			return
		end
		if is_invoker and fight.invoker_step then
			local inv_state, inv_cp = fight.invoker_step(hero, ctx, function(canon)
				return ui.abilities:Get(canon) ~= false
			end)
			if inv_state == "cast" then
				state.next_action = now + math.max(0.08, (inv_cp or 0.05) + 0.07)
				state.attack_target = nil
				return
			end
		elseif is_bex and fight.bex_step then
			local bex_state, bex_cp = fight.bex_step(hero, ctx, function(ab_name)
				return ui.abilities:Get(ab_name) ~= false
			end)
			if bex_state == "cast" then
				state.next_action = now + math.max(0.10, (bex_cp or 0.2) + 0.08)
				state.attack_target = nil
				return
			end
		else
			local cast_point = try_spells(ctx)
			if cast_point then
				state.next_action = now + cast_point + 0.12
				state.attack_target = nil
				return
			end
		end
		if try_items(ctx, false) then
			state.next_action = now + 0.1
			return
		end
	elseif is_invoker and fight.invoker_auto_orbs then
		fight.invoker_auto_orbs(hero, TAG, push)
	end
	keep_attacking(ctx, now, cursor)
end

function combo.OnGameEnd()
	shown = ""
	state.next_action, state.next_attack, state.attack_target, state.next_list = 0, 0, nil, 0
	fight.forget()
end


local sniperModule = (function()
local sniper = {}
local fight = __require("assets.dc_fight")

local PAGES = __require("assets.dc_menu")
local shared = __require("assets.dc_shared")

local TEXT = {
	en = {
		group = "Sniper", enable = "Kill-Steal Captains",
		enable_tip = "Auto-casts Assassinate on captains in range when it secures the kill (+3 agi stack).",
	},
	ru = {
		group = "Снайпер", enable = "Добивать капитанов",
		enable_tip = "Сам даёт Assassinate в капитана, когда хватает урона (+3 ловкости за стак).",
	},
}

local language_setting = Menu.Find("SettingsHidden", "", "", "", "Main", "Language")
local language_name = language_setting and language_setting:List()[language_setting:Get() + 1]
local S = TEXT[language_name and language_name:match("%a+")] or TEXT.en

local menu = PAGES.group("Carnival Core", "Sniper")
menu:ForceLocalization(S.group)
local ui = {}
ui.enable = menu:Find("Assassinate Captains") or menu:Switch("Assassinate Captains", true, "\u{f05b}")
ui.enable:ForceLocalization(S.enable)
ui.enable:ToolTip(S.enable_tip)

local TAG = "dc_sniper"
local ELITE = "modifier_dark_carnival_elite_"
local next_check, last_cast = 0, -10

local function worth(npc)
	local name = NPC.GetUnitName(npc)
	if not NPC.IsConsideredHero(npc) or name:find("boss", 1, true) or name:find("automaton", 1, true) or name:find("roshan", 1, true) then return false, 1 end
	local scale = 1
	for _, m in ipairs(NPC.GetModifiers(npc) or {}) do
		local mod = Modifier.GetName(m)
		if mod:sub(1, #ELITE) == ELITE then
			if mod:find("counterspell", 1, true) then return false, 0 end
			if mod:find("bulwark", 1, true) then scale = 0.25 end
		end
	end
	return true, scale
end

local function shot_damage(hero, ability)
	return NPC.GetTrueDamage(hero) + Ability.GetLevelSpecialValueFor(ability, "damage")
end

function sniper.OnUpdate()
	if not ui.enable:Get() or Engine.GetLevelNameShort() ~= "camp" then return end
	local t = os.clock()
	if t < next_check then return end
	next_check = t + 0.1
	local hero = Heroes.GetLocal()
	if not hero or NPC.GetUnitName(hero) ~= "npc_dota_hero_sniper" or not Entity.IsAlive(hero) then return end
	local now = GameRules.GetGameTime()
	if now < (shared.dodge_until or 0) or shared.globe_active(hero) or shared.cog_wheels(hero, now) then return end
	if NPC.IsStunned(hero) or NPC.IsSilenced(hero) or NPC.IsChannellingAbility(hero) then return end
	local ability = NPC.GetAbility(hero, "sniper_assassinate_dc")
	if not ability or Ability.GetLevel(ability) <= 0 or t - last_cast < 1 then return end
	if Ability.IsInAbilityPhase(ability) or Ability.GetCooldown(ability) > 0 or not Ability.IsCastable(ability, NPC.GetMana(hero)) then return end
	local range = Ability.GetCastRange(ability) + NPC.GetCastRangeBonus(hero)
	local damage = shot_damage(hero, ability)
	local best, best_hp
	for _, npc in ipairs(NPCs.InRadius(Entity.GetAbsOrigin(hero), range, Entity.GetTeamNum(hero), Enum.TeamType.TEAM_ENEMY, true, true) or {}) do
		if not NPC.IsHero(npc) and fight.hittable(npc)
			and not (Enum.ModifierState.MODIFIER_STATE_UNSELECTABLE and NPC.HasState(npc, Enum.ModifierState.MODIFIER_STATE_UNSELECTABLE)) then
			local ok, scale = worth(npc)
			local hp = Entity.GetHealth(npc)
			if ok and hp <= damage * scale * NPC.GetArmorDamageMultiplier(npc) * 0.9 and (not best or hp > best_hp) then
				best, best_hp = npc, hp
			end
		end
	end
	if not best then return end
	Ability.CastTarget(ability, best, false, true, true, TAG)
	last_cast = t
	return true
end

return sniper
end)()
do
local function setupHeroSelect()
local HEROES = {
	gyrocopter = {id = 72, attacker = true},
	crystal_maiden = {id = 5},
	shredder = {id = 98},
	legion_commander = {id = 104, attacker = true},
	lina = {id = 25, attacker = true},
	axe = {id = 2, unlock = 12012, attacker = true},
	sniper = {id = 35, unlock = 12010, attacker = true},
	mirana = {id = 9, unlock = 12003, attacker = true},
	kunkka = {id = 23, attacker = true},
	dark_seer = {id = 55},
	hoodwink = {id = 123, attacker = true},
	troll_warlord = {id = 95, unlock = 12004, attacker = true},
	venomancer = {id = 40, unlock = 12007},
	snapfire = {id = 128, unlock = 12005, attacker = true},
	void_spirit = {id = 126, unlock = 12011},
	muerta = {id = 138, unlock = 12002, attacker = true},
	ursa = {id = 70, unlock = 12014, attacker = true},
	mars = {id = 129, unlock = 12022, attacker = true},
	windrunner = {id = 21, unlock = 12020, attacker = true},
	keeper_of_the_light = {id = 90, unlock = 12019},
	spirit_breaker = {id = 71, unlock = 12016, attacker = true},
	techies = {id = 105, unlock = 12006},
	marci = {id = 136, unlock = 12009, attacker = true},
	kez = {id = 145, unlock = 12001, attacker = true},
	dazzle = {id = 50, unlock = 12015},
	oracle = {id = 111, unlock = 12018},
	arc_warden = {id = 113, unlock = 12017, attacker = true},
	invoker = {id = 74, unlock = 12008},
	largo = {id = 155, unlock = 12013},
	-- Dark Carnival Act II roster = 31 heroes (8 free starters + Timbersaw free; Bex & Bogg free since 7.42b).
	-- Dawnbreaker (100 cogs, new in the 7.42b Act II Finale) has no GC id recorded yet:
	-- try_pick only — the selection command fails on a locked one and the bot moves on.
	bex = {id = 0},
	dawnbreaker = {id = 135, attacker = true},
}

local ORDER = {
	"axe", "largo", "shredder", "sniper", "gyrocopter", "crystal_maiden", "legion_commander", "lina", "troll_warlord",
	"mirana", "kunkka", "ursa", "mars", "windrunner", "dark_seer", "hoodwink", "venomancer", "snapfire",
	"void_spirit", "muerta", "keeper_of_the_light", "spirit_breaker", "techies", "marci", "kez",
	"dazzle", "oracle", "arc_warden", "invoker",
	"bex", "dawnbreaker",
}
--#endregion
local roles = {
	axe = "TANK_AURA", shredder = "TANK_AURA", mars = "TANK_AURA",
	legion_commander = "TANK_AURA", bristleback = "TANK_AURA", dawnbreaker = "TANK_AURA",
	kunkka = "TANK_AURA", sven = "TANK_AURA", spirit_breaker = "TANK_AURA",
	largo = "SUPPORT_HEAL", dazzle = "SUPPORT_HEAL", oracle = "SUPPORT_HEAL",
	witch_doctor = "SUPPORT_HEAL", crystal_maiden = "SUPPORT_HEAL",
	dark_seer = "SUPPORT_HEAL", keeper_of_the_light = "SUPPORT_HEAL",
	venomancer = "CARRY_AOE", gyrocopter = "CARRY_AOE", snapfire = "CARRY_AOE",
	hoodwink = "CARRY_AOE", lina = "CARRY_AOE", bex = "CARRY_AOE",
	invoker = "CARRY_AOE", techies = "CARRY_AOE",
	marci = "CARRY_BOSS", sniper = "CARRY_BOSS", muerta = "CARRY_BOSS",
	mirana = "CARRY_BOSS", troll_warlord = "CARRY_BOSS", ursa = "CARRY_BOSS",
	windrunner = "CARRY_BOSS", kez = "CARRY_BOSS", void_spirit = "CARRY_BOSS",
	arc_warden = "CARRY_BOSS",
}
local function selected_hero_id()
	local player = Players.GetLocal()
	if not player then return 0 end
	local ok, td = pcall(Player.GetTeamData, player)
	return (ok and td and td.selected_hero_id) or 0
end

local HERO_BY_ID = {}
for hname, hinfo in pairs(HEROES) do
	if hinfo.id and hinfo.id > 0 then HERO_BY_ID[hinfo.id] = hname end
end

local function my_slot_index()
	local lp = Players and Players.GetLocal and Players.GetLocal() or nil
	if not lp then return 1, 1 end
	local ok_mp, my_pid = pcall(Player.GetPlayerID, lp)
	if not (ok_mp and type(my_pid) == "number") then return 1, 1 end
	local my_team = Entity.GetTeamNum and Entity.GetTeamNum(lp) or nil
	local pids = {}
	local ok_all, plist = pcall(Players.GetAll)
	if ok_all and type(plist) == "table" then
		for _, p in ipairs(plist) do
			local ok_id, pid = pcall(Player.GetPlayerID, p)
			if ok_id and type(pid) == "number" and pid >= 0 then
				local pteam = Entity.GetTeamNum and Entity.GetTeamNum(p) or nil
				if not my_team or not pteam or pteam == my_team then
					pids[#pids + 1] = pid
				end
			end
		end
	end
	table.sort(pids)
	for i = 1, #pids do
		if pids[i] == my_pid then return i, #pids end
	end
	return 1, math.max(1, #pids)
end

local function teammate_picked_info()
	local taken, names = {}, {}
	local lp = Players and Players.GetLocal and Players.GetLocal() or nil
	local ok_all, plist = pcall(Players.GetAll)
	if ok_all and type(plist) == "table" then
		for _, p in ipairs(plist) do
			if p ~= lp then
				local ok_td, td = pcall(Player.GetTeamData, p)
				local hid = ok_td and td and tonumber(td.selected_hero_id) or 0
				if hid and hid > 0 then
					taken[hid] = true
					local nm = HERO_BY_ID[hid]
					if nm then names[#names + 1] = nm end
				end
			end
		end
	end
	return taken, names
end


local g=PAGES.group("Carnival Core","Combo Hero Select")
g:ForceLocalization("Выбор героя")
local auto=g:Switch("Авто-пик",false,"\u{f007}")
local gear=auto:Gear("Pick Delay Settings")
local delay=gear:Slider("Задержка перед пиком",0,20,0,"%ds")
local stagger=gear:Slider("Сдвиг по слоту (пати)",0,3000,600,"%dms")
local retry=gear:Slider("Пауза между попытками",1,10,4,"%ds")
local mode=g:Combo("Режим пика",{"По списку","Ролевой (пати)","Ротация из списка"},0)
mode:Icon("\u{f0cb}")
mode:ToolTip("По списку — первый свободный из отмеченных. Ролевой — приоритет недостающей роли. Ротация — следующий после прошлого героя.")
local ready=g:Switch("Авто-готовность",false,"\u{f00c}")
ready:ToolTip("Нажимает «Готов» после выбора героя в Балагане. Не принимает найденный матч.")
local items={}
for _,name in ipairs(ORDER) do
    items[#items+1]={name,"panorama/images/heroes/icons/npc_dota_hero_"..name.."_png.vtex_c",true}
end
local heroes=g:MultiSelect("Список героев",items,false)
heroes:Icon("\u{f0c0}")
heroes:ToolTip("Отметь доступных героев и перетащи их в нужном порядке. Если список пуст, выбор ручной.")
local selectAll=g:Button("Выбрать всех",function()
    heroes:Set(heroes:List())
end,false,1.0)
local clearAll=g:Button("Снять выбор",function()
    heroes:Set({})
end,false,1.0)
if selectAll and selectAll.Icon then selectAll:Icon("\u{f00c}") end
if clearAll and clearAll.Icon then clearAll:Icon("\u{f00d}") end
local function priority(allies)
    local counts={}
    for _,name in ipairs(allies) do
        local role=roles[name] or "CARRY_AOE"
        counts[role]=(counts[role] or 0)+1
    end
    if not counts.TANK_AURA then return "TANK_AURA" end
    if not counts.SUPPORT_HEAL then return "SUPPORT_HEAL" end
    return (counts.CARRY_AOE or 0)<=(counts.CARRY_BOSS or 0) and "CARRY_AOE" or "CARRY_BOSS"
end
local lastHero,round
local tickAt=0
local function tick()
    local t=os.clock()
    if t<tickAt then return end
    tickAt=t+0.15
    if not (auto:Get() or ready:Get()) or Engine.GetLevelNameShort()~="camp" then round=nil return end
    local state=GameRules.GetGameState()
    local gs=Enum.GameState or {}
    local selecting=state==(gs.DOTA_GAMERULES_STATE_HERO_SELECTION or 2)
    if not selecting and state~=(gs.DOTA_GAMERULES_STATE_STRATEGY_TIME or 3) then round=nil return end
    if not Players.GetLocal() then return end
    if not round then round={start=t,tried={},nextTry=0} end
    local id=tonumber(selected_hero_id()) or 0
    if id>0 then
        lastHero=HERO_BY_ID[id] or round.current or lastHero
        if round.id~=id then round.id=id round.at=t+0.6 round.n=0 end
        if ready:Get() and t>=round.at and round.n<8 then
            round.n=round.n+1 round.at=t+3
            if round.n==1 then
                Engine.ExecuteCommand("skip_into_game")
            else
                for _,key in ipairs({"DarkCarnivalReadyButton","HeroPickReadyButton","StrategyReadyButton","ReadyUpButton","ReadyButton","SkipIntoGameButton"}) do
                    local p=Panorama.GetPanelByName(key,false)
                    if p and p:IsValid() and p:IsVisible() and p:GetLayoutWidth()>20 and p:GetLayoutHeight()>14 then
                        Engine.RunScript([[(function(){
                            var p=$.GetContextPanel();
                            if(!p || !p.visible || !p.enabled || p.paneltype==="ToggleButton")return;
                            var skip=["AlreadyReady","IsReady","Ready","Checked","Disabled","Hidden"];
                            for(var i=0;i<skip.length;i++) if(p.BHasClass(skip[i]))return;
                            $.DispatchEvent("Activated",p,"mouse");
                        })();]],p)
                        break
                    end
                end
            end
        end
        return
    end
    if round.id or not selecting or not auto:Get() or t<round.nextTry then return end
    local order={}
    local list=heroes.ListEnabled and heroes:ListEnabled() or heroes:List()
    for _,name in ipairs(list) do
        if HEROES[name] and heroes:Get(name) then order[#order+1]=name end
    end
    if #order==0 then return end
    local slot,size=my_slot_index()
    local offset=(size>1 and #order>1) and (slot-1)*stagger:Get()/1000 or 0
    if t-round.start<delay:Get()+offset then return end
    local taken,allies=teammate_picked_info()
    local choice=mode:Get()
    local need=choice==1 and priority(allies)
    local start=0
    if choice==2 then
        for i,name in ipairs(order) do if name==lastHero then start=i break end end
    end
    local candidate
    for i=1,#order do
        local name=order[(start+i-1)%#order+1]
        if not round.tried[name] and not taken[HEROES[name].id] then
            candidate=candidate or name
            if not need or roles[name]==need then candidate=name break end
        end
    end
    if not candidate then return end
    round.current=candidate round.tried[candidate]=true round.nextTry=t+retry:Get()
    Engine.ExecuteCommand("dota_select_hero npc_dota_hero_"..candidate)
end
return function()
    local ok,err=pcall(tick)
    if not ok and Log then tickAt=os.clock()+3 Log.Write("[Combo Hero Select] "..tostring(err)) end
end,function() round=nil tickAt=0 end
end
local ok,frame,reset=pcall(setupHeroSelect)
if ok then
    local prev,ended=combo.OnFrame,combo.OnGameEnd
    combo.OnFrame=function(...) frame() if prev then return prev(...) end end
    combo.OnGameEnd=function(...) reset() if ended then return ended(...) end end
elseif Log then Log.Write(tostring(frame)) end
end

local queueOK,queueTimer = pcall(function()
    local group = PAGES.group("Carnival Core", "Match search")
    group:ForceLocalization("Поиск игры")
    local enabled = group:Switch("Автопоиск", false, "\u{f002}")
    local levels={"Clown","Joker","Jester","Harlequin","Puppet King"}
    local titles={"1 · Клоун","2 · Остряк","3 · Шут","4 · Арлекин","5 · Король кукол"}
    local defaults={}
    for i=1,5 do defaults[i]=titles[i] end
    local choices=group:MultiCombo("Carnival difficulties",titles,defaults)
    choices:ForceLocalization("Сложности")
    local clockLabel=group:Label("Текущее время  ·  --:--:--")
    local hour = group:Slider("До часа", 0, 23, 23, "%02d")
    local minute = group:Slider("До минуты", 0, 59, 0, "%02d")
    local leftLabel=group:Label("Осталось  ·  --:--:--")
    local info = group:Label("Поиск выключен")
    local function searchIcon(widget,glyph)
        pcall(function() widget:Icon(glyph) end)
    end
    searchIcon(choices,"\u{f091}")
    searchIcon(clockLabel,"\u{f017}")
    searchIcon(hour,"\u{f133}")
    searchIcon(minute,"\u{f2f2}")
    searchIcon(leftLabel,"\u{f252}")
    searchIcon(info,"\u{f05a}")
    enabled:ToolTip("Запускает Auto Queue Umbrella. Там выбери Midway of Madness и регион. Сложности применяются при запуске. Оставь встроенный переключатель выключенным. Время местное, прошедшее время — завтра. В срок Combo отключает Auto Queue и запрашивает отмену очереди.")
    local deadline, target, phase, nextTry, attempts, last, note
    local function status(s)
        if s~=note then info:ForceLocalization(s) note=s end
    end
    local function panel(id)
        local p=Panorama.GetPanelByName(id,false)
        if not p or not p:IsValid() then return end
        local q=p
        while q and q:IsValid() do
            if not q:IsVisible() then return end
            q=q:GetParent()
        end
        if p:GetLayoutWidth()>0 and p:GetLayoutHeight()>0 then return p end
    end
    local function playRoot()
        local p=Panorama.GetPanelByName("DOTAPlay",true)
        if p and p:IsValid() then return p end
        p=panel("PlayButton") or panel("CancelSearch")
        while p and p:IsValid() do
            if p:GetPanelType()=="DOTAPlay" then return p end
            p=p:GetParent()
        end
    end
    local previousTime,advancedAt
    local function queueButton(now)
        local cancel=panel("CancelSearch")
        if not cancel then previousTime=nil advancedAt=nil return end
        local root=playRoot()
        if root and root:HasClass("FindingMatch") then return cancel end
        local timer=panel("SearchingTime")
        local value=timer and (timer:GetText() or ""):match("%d+:%d%d")
        if value and previousTime and previousTime~=value then advancedAt=now end
        previousTime=value
        if advancedAt and now-advancedAt<=3 then return cancel end
        if not panel("PlayButton") and (value or (phase~="idle" and panel("SearchingContainer"))) then return cancel end
    end
    local function requestCancel()
        for _,id in ipairs({"CancelSearch","DOTAPlay","PlayButton","Dashboard"}) do
            local ok,p=pcall(Panorama.GetPanelByName,id,id=="DOTAPlay")
            if ok and p and p:IsValid() then
                local sent,result=pcall(Engine.RunScript,[[ (function(){
                    $.DispatchEvent("DOTACancelFindMatch");
                })(); ]],p)
                if sent and result~=false then return true end
            end
        end
        return false
    end
    local function native(name)
        return Menu.Find("Miscellaneous","Other","Auto Queue","Main","General",name)
    end
    local function applyLevels()
        local dst=native("Difficulties")
        if not dst then return false,"Нет Difficulties в Umbrella" end
        local selected,previous,desired={},{},{}
        for i,name in ipairs(levels) do
            desired[name]=choices:Get(titles[i])==true
            if desired[name] then selected[#selected+1]=name end
        end
        if #selected==0 then return false,"Выбери сложность" end
        for _,name in ipairs(dst:List()) do
            if dst:Get(name) then previous[#previous+1]=name end
        end
        local ok,done=pcall(function()
            dst:Set(selected)
            for _,name in ipairs(levels) do
                if dst:Get(name)~=desired[name] then return false end
            end
            return true
        end)
        if ok and done then return true end
        pcall(function() dst:Set(previous) end)
        return false,"Проверь сложности Umbrella"
    end
    local function carnival()
        local mode=native("Match Type")
        if not mode then return false end
        local v=mode:Get()
        if type(v)=="number" then v=mode:List()[v+1] end
        return v=="Midway of Madness" or v=="Балаган безумия"
    end
    local owner,stopAt,stopNote,started
    local function remember(value)
        if Config then pcall(Config.WriteInt,"dc_standalone_combo","queue_until",value) end
    end
    local function playing()
        return Engine.GetLevelNameShort and Engine.GetLevelNameShort()=="camp"
            and (not Engine.IsInGame or Engine.IsInGame())
    end
    local function restore()
        if not Config then return end
        local ok,v=pcall(Config.ReadInt,"dc_standalone_combo","queue_until",0)
        if not ok or not tonumber(v) or tonumber(v)<=0 then return end
        v=tonumber(v)
        local now=os.time()
        if v-now>90000 then remember(0) return end
        if not enabled:Get() and not playing() then remember(0) return end
        deadline=v target=hour:Get()*60+minute:Get()
        phase="game" started=now
        owner=native("Enable")
        enabled:Set(true)
    end
    local restorePending=true
    local function finish(msg)
        remember(0)
        owner=nil stopAt=nil deadline=nil phase=nil previousTime=nil advancedAt=nil
        enabled:Set(false)
        status(msg)
    end
    local function stop(now,msg)
        enabled:Set(false)
        if not owner then return finish(msg) end
        stopAt=now stopNote=msg attempts=0 nextTry=now
    end
    local seenActive,lastActive
    local function stopping(now)
        if owner:Get() then owner:Set(false) end
        if Engine.CanAcceptMatch() then return finish("Игра уже найдена") end
        local ok,root=pcall(playRoot)
        local active=ok and root and root:HasClass("FindingMatch")
        local pending=ok and root and root:HasClass("FindMsgInFlight")
        local visible,button=pcall(queueButton,now)
        if active or (visible and button) then seenActive=true lastActive=now end
        if attempts>0 and not owner:Get() and ok and root and visible and not button
            and not active and not pending and now-stopAt>=4 and now-(lastActive or stopAt)>=3 then
            return finish(seenActive and "Поиск отменён" or "Проверь очередь вручную")
        end
        if now>=nextTry then
            if attempts>=5 then
                if owner:Get() then return finish("Отключи Auto Queue вручную") end
                return finish("Проверь отмену вручную")
            end
            attempts=attempts+1 nextTry=now+2
            if attempts==2 and visible and button then
                pcall(Engine.RunScript,[[ (function(){
                    var p=$.GetContextPanel();
                    if(p && p.id==="CancelSearch" && p.visible && p.enabled)
                        $.DispatchEvent("Activated",p,"mouse");
                })(); ]],button)
            elseif not requestCancel() then return status("Жду интерфейс Dota") end
        end
        status("Проверяю отмену поиска")
    end
    local function tick()
        if restorePending then restorePending=false restore() end
        if not deadline and not enabled:Get() then return end
        local now=os.time()
        if now==last then return end
        last=now
        local game=playing()
        if stopAt then
            if game then
                if owner and owner:Get() then owner:Set(false) end
                return finish("Поиск выключен")
            end
            return stopping(now)
        end
        local h,m=hour:Get(),minute:Get()
        local key=h*60+m
        if not deadline or target~=key then
            local d=os.date("*t",now)
            if not deadline then phase="idle" seenActive=false lastActive=nil end
            target=key
            if key<d.hour*60+d.min then d.day=d.day+1 end
            d.hour=h d.min=m d.sec=0 d.isdst=nil
            deadline=os.time(d)
            remember(deadline)
        end
        if not enabled:Get() or now>=deadline then
            if game or (phase=="game" and not queueButton(now)) or (phase=="ready" and not Engine.CanAcceptMatch() and not queueButton(now)) then
                if owner and owner:Get() then owner:Set(false) end
                return finish("Поиск выключен")
            end
            stop(now,"Поиск выключен")
            local game=playing()
        if stopAt then
            if game then
                if owner and owner:Get() then owner:Set(false) end
                return finish("Поиск выключен")
            end
            return stopping(now)
        end
            return
        end
        local suffix=os.date(" до %H:%M",deadline)
        if game then
            phase="game" started=now
            return status("Идёт матч"..suffix)
        end
        if phase=="game" then
            if now-started<5 then return status("Жду меню"..suffix) end
            if owner and not owner:Get() then owner=nil end
            phase="starting" started=now
        end
        if phase=="ready" and not Engine.CanAcceptMatch() and now-started<60 and not queueButton(now) then
            return status("Жду начала матча"..suffix)
        end
        if not owner then
            local sw=native("Enable")
            if not sw then return finish("Не найден Auto Queue") end
            if sw:Get() then return finish("Сначала отключи Auto Queue") end
            if not carnival() then return finish("Выбери Midway в Umbrella") end
            if Engine.CanAcceptMatch() or queueButton(now) then return finish("Есть другой поиск") end
            local valid,reason=applyLevels()
            if not valid then return finish(reason) end
            owner=sw
            phase="starting" started=now
            sw:Set(true)
            if not sw:Get() then return finish("Umbrella не включила поиск") end
        end
        if not owner:Get() and not queueButton(now) and not Engine.CanAcceptMatch() then
            local root=playRoot()
            if root and (root:HasClass("FindingMatch") or root:HasClass("FindMsgInFlight")) then
                seenActive=true lastActive=now
                return status("Очередь"..suffix)
            end
            return finish("Umbrella отключила поиск")
        end
        if not carnival() then return stop(now,"Режим изменён") end
        if Engine.CanAcceptMatch() then
            phase="ready" started=now
            return status("Прими игру вручную")
        end
        if queueButton(now) then
            phase="queued" started=now seenActive=true lastActive=now
            return status("В очереди"..suffix)
        end
        if now-started>=30 then return status("Auto Queue вкл. • проверь очередь") end
        status("Umbrella включена"..suffix)
    end
    local displaySecond
    local function refreshClock(now)
        clockLabel:ForceLocalization("Текущее время  ·  "..os.date("%H:%M:%S",now))
        local left="--:--:--"
        if deadline and enabled:Get() and not stopAt then
            local seconds=math.max(0,deadline-now)
            left=string.format("%02d:%02d:%02d",math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
        elseif stopAt and deadline and now>=deadline then
            left="00:00:00"
        end
        leftLabel:ForceLocalization("Осталось  ·  "..left)
    end
    return function()
        local ok,err=pcall(tick)
        local now=os.time()
        if displaySecond~=now then
            displaySecond=now
            pcall(refreshClock,now)
        end
        if not ok then
            local off=true
            if owner then
                local success,disabled=pcall(function() owner:Set(false) return not owner:Get() end)
                off=success and disabled
            end
            finish(off and "Сбой • проверь очередь" or "Отключи Auto Queue вручную")
            if Log then Log.Write("[Carnival Core] "..tostring(err)) end
        end
    end
end)
if queueOK then
    combo.OnUpdateEx=queueTimer
    local previousFrame=combo.OnFrame
    combo.OnFrame=function(...)
        queueTimer()
        if previousFrame then return previousFrame(...) end
    end
elseif Log then Log.Write(tostring(queueTimer)) end

local updateCombo = combo.OnUpdate
function combo.OnUpdate()
    if not sniperModule.OnUpdate() then updateCombo() end
end
do
 local function setupUpdates()
  local version="0.12.47"
  local group=Menu.Create("Miscellaneous","Other","Dark Carnival","Carnival Core","Carnival Core Updates")
  group:ForceLocalization("Обновления")
  local auto=group:Switch("Автопроверка",true,"\u{f0e7}")
  auto:ToolTip("Проверка GitHub при запуске и раз в 6 часов. «Обновить» сохраняет файл. Автоперезапуск всех Lua только при подтверждённом выходе из матча.")
  local idle="Текущая версия · "..version
  local label=group:Label(idle)
  local pending,serial,nextCheck=nil,0,os.time()+5
  local function show(text) label:ForceLocalization(text) end
  local function parts(v)
   if not v:match("^%d+%.%d+[%d%.]*$") or v:find("..",1,true) or v:sub(-1)=="." or #v>24 then return end
   local a={}
   for n in v:gmatch("%d+") do a[#a+1]=tonumber(n) end
   if #a<=4 then return a end
  end
  local data,update,reloadAt
  local function offer(source)
   data=source
   if update then pcall(function() update:Visible(data~=nil) end) end
  end
  local function read(path)
   local h=io.open(path,"rb")
   if not h then return end
   local bytes=h:read("*a")
   h:close()
   return bytes
  end
  local function write(path,bytes)
   local h=assert(io.open(path,"wb"))
   local ok,result=pcall(function() return h:write(bytes) end)
   local closed=h:close()
   return ok and result and closed and read(path)==bytes
  end
  local function save()
   local file="Hotab4_Combo.lua"
   local paths={}
   local ok,dir=pcall(function() return Engine.GetCheatDirectory() end)
   if ok and type(dir)=="string" then paths[1]=dir.."/scripts/"..file end
   paths[#paths+1]="scripts/"..file
   paths[#paths+1]=file
   for _,path in ipairs(paths) do
    local accessible,old=pcall(read,path)
    if accessible and old and old:match("^%-%- Hotab4 Combo v?([%d%.]+)%s")==version then
     if not write(path..".bak",old) then return "Ошибка копии .bak" end
     if read(path)~=old then return "Файл изменён • перезагрузи Lua" end
     local success,verified=pcall(write,path,data)
     if success and verified then return true end
     local restored,same=pcall(write,path,old)
     if restored and same then return "Ошибка записи • файл восстановлен" end
     return "Восстанови файл из .bak"
    end
   end
   return "Нет доступа к текущему файлу"
  end
  local function reloadSafe()
   local ok,state=pcall(function() return Engine.GetUIState() end)
   local known,playing=pcall(function() return Engine.IsInGame() end)
   return known and playing==false and (not ok or state==nil or state==3),ok and tostring(state) or "?"
  end
  local function install()
   if not data or reloadAt then return end
   if not io or not io.open then return show("Lua запрещает доступ к файлам") end
   local clean=data:gsub("\r\n","\n")
   local expected=clean:match("^[^\n]+\n%-%- Adler32: (%d+)\n")
   if not expected then return show("Нет контрольной суммы • повтори проверку") end
   local body=clean:gsub("\n%-%- Adler32: %d+\n","\n",1)
   local a,b=1,0
   for i=1,#body do
    a=(a+body:byte(i))%65521
    b=(b+a)%65521
   end
   if b*65536+a~=tonumber(expected) then return show("Ошибка контрольной суммы") end
   if type(load)=="function" then
    local ok,chunk=pcall(load,data,"@Hotab4_Combo.lua","t",{})
    if not ok or not chunk then return show("Ошибка проверки Lua") end
   end
   if data:gsub("%s+$",""):sub(-#'return combo')~='return combo' then
    return show("Ошибка проверки файла")
   end
   local ok,result=pcall(save)
   if not ok then return show("Нет доступа к записи или копии") end
   if result~=true then return show(result) end
   reloadAt=os.time()+1
   offer(nil)
   show("Установлено • проверяю меню")
  end
  local function check()
   if reloadAt then return end
   offer(nil)
   if pending and os.time()-pending<15 then return end
   serial=serial+1
   local id=serial
   pending=os.time()
   nextCheck=pending+21600
   show("Проверяю GitHub…")
   local function answer(r)
    if id~=serial or not pending then return end
    pending=nil
    if type(r)~="table" or tonumber(r.code)~=200 or type(r.response)~="string" then
     return show("Ошибка GitHub • "..tostring(type(r)=="table" and r.code or "сеть"))
    end
    local v=r.response:match("^%-%- Hotab4 Combo v?([%d%.]+)%s")
    local remote=v and parts(v)
    if not remote then return show("Не распознана версия") end
    local here=parts(version)
    for i=1,4 do
     local a,b=remote[i] or 0,here[i] or 0
     if a>b then offer(r.response) return show("Доступно · "..v) end
     if a<b then return show("Твоя версия новее · "..version) end
    end
    show("У тебя последняя версия · "..version)
   end
   local ok,sent=pcall(function()
    return HTTP.Request("GET","https://api.github.com/repos/Hotab4ik/Hotab4-Combo/contents/Hotab4_Combo.lua?ref=main",
     {headers={["User-Agent"]="Hotab4-Combo",["Accept"]="application/vnd.github.raw+json"}},answer,"Hotab4Combo"..id)
   end)
   if pending and (not ok or not sent) then pending=nil show("Запрос GitHub недоступен") end
  end
  local button=group:Button("Проверить",check,false,1.0)
  if button and button.Icon then pcall(function() button:Icon("\u{f021}") end) end
  update=group:Button("Обновить",install,false,1.0)
  offer(nil)
  local lastTick=0
  return function()
   local now=os.time()
   if lastTick==now then return end
   lastTick=now
   if reloadAt then
    if now>=reloadAt and reloadAt~=math.huge then
     local safe,state=reloadSafe()
     if not safe then
      show("Установлено • перезагрузи Lua · UI "..state)
      reloadAt=now+5
      return
     end
     reloadAt=math.huge
     show("Установлено • перезагрузи Lua")
     pcall(function() Engine.ReloadScriptSystem() end)
    end
    return
   end
   if auto:Get() and not pending and now>=nextCheck then check() end
   if pending and now-pending>=15 then pending=nil show("GitHub не ответил • повтори") end
  end
 end
 local ok,poll=pcall(setupUpdates)
 if ok then
  local prev=combo.OnUpdateEx
  combo.OnUpdateEx=function(...)
   poll()
   if prev then return prev(...) end
  end
 elseif Log then Log.Write(tostring(poll)) end
end
do
local function setupCogs()
    local g=PAGES.group("Carnival Core","Daily Cogs")
    g:ForceLocalization("Шестерёнки")
    local total=g:Label("Сегодня · 0")
    local recent=g:Label("Последний матч · —")
    pcall(function() total:Icon("\u{f013}") end)
    local day,sum,last,previous,pending,untilAt="",0,0,"0","0",0
    local path,issue,changed
    local function paint()
        total:ForceLocalization("Сегодня · "..sum)
        recent:ForceLocalization(issue or ("Последний матч · "..(last>0 and "+"..last or "—")))
    end
    local function save()
        local ok=pcall(function()
            local f=assert(io.open(path,"wb"))
            local wrote=f:write(table.concat({day,sum,last,previous,pending,untilAt}," "))
            assert(f:close() and wrote)
        end)
        issue=not ok and "Не удалось сохранить" or nil
        paint()
    end
    local function rollover(now)
        local d=os.date("%Y%m%d",now)
        if day~=d then day=d sum=0 last=0 save() end
    end
    local function init(now)
        local account=GC and GC.GetSteamID and tostring(GC.GetSteamID()) or "local"
        if not account:match("^%d+$") then account="local" end
        path=Engine.GetCheatDirectory().."/Hotab4_cogs_"..account..".txt"
        local f=io.open(path,"rb")
        if f then
            local data=f:read(180) or ""
            f:close()
            local d,s,l,id,p,u=data:match("^(%d+) (%d+) (%d+) (%d+) (%d+) (%d+)$")
            if d then day=d sum=tonumber(s) last=tonumber(l) previous=id pending=p untilAt=tonumber(u) end
        end
        rollover(now)
        paint()
    end
    local function reset()
        day=os.date("%Y%m%d",os.time()) sum=0 last=0
        save()
    end
    local button=g:Button("Сбросить",reset,false,1.0)
    pcall(function()
        button:Icon("\u{f0e2}")
        button:ToolTip("Обнулить статистику за сегодня. Игровые шестерёнки сохранятся.")
    end)
    local function results()
        local dash=Panorama.GetPanelByName("DotaDashboard",false)
        if not dash or not dash:IsValid() or not dash:IsVisible() then return end
        for _,id in ipairs({"HeroCards","LeaveMatchButton","AscensionBadge"}) do
            local node=dash:FindChildTraverse(id)
            for i=1,14 do
                if not node or not node:IsValid() or not node:IsVisible() then break end
                if node:GetPanelType()=="DOTAPostGameDarkCarnival" then return node end
                node=node:GetParent()
            end
        end
    end
    local function find(node,class,depth)
        if not node or not node:IsValid() then return end
        if node:HasClass(class) or node:GetID()==class then return node end
        if depth<=0 then return end
        for i=0,node:GetChildCount()-1 do
            local hit=find(node:GetChild(i),class,depth-1)
            if hit then return hit end
        end
    end
    local function digits(node,depth)
        if not node then return end
        local ok,text=pcall(node.GetText,node)
        if ok and type(text)=="string" then
            local number=text:gsub("<[^>]*>",""):match("%d+")
            if number then return number end
        end
        if depth>0 then
            for i=0,node:GetChildCount()-1 do
                local v=digits(node:GetChild(i),depth-1)
                if v then return v end
            end
        end
    end
    local nextCheck=0
    local function tick()
        local now=os.time()
        if now<nextCheck then return end
        nextCheck=now+1
        if not path then init(now) end
        rollover(now)
        if Engine.GetLevelNameShort()=="camp" then
            local ok,id=pcall(GameRules.GetMatchID)
            if ok and tonumber(id) and tonumber(id)>0 then
                local mid=string.format("%.0f",tonumber(id))
                if mid~=previous and (pending~=mid or untilAt<now+300) then
                    pending=mid untilAt=now+600 save()
                end
                if GameRules.GetGameState and GameRules.GetGameState()==5 then return end
            end
        end
        if pending=="0" or pending==previous or now>untilAt then return end
        local root=results()
        if not root then return end
        local id=digits(find(root,"MatchIDValue",9),2)
        if id~=pending then return end
        local tickets=find(root,"Tickets",9)
        if not tickets then return end
        local amount=tonumber(digits(find(tickets,"GameSummaryValue",4) or tickets,3))
        if not amount or amount<=0 then return end
        previous=id pending="0" untilAt=0
        last=amount sum=sum+amount
        save()
    end
    return function()
        local ok,err=pcall(tick)
        if not ok and changed~=tostring(err) then
            changed=tostring(err)
            if Log then Log.Write("[Combo Cogs] "..changed) end
            recent:ForceLocalization("Не удалось прочитать данные")
        end
    end
end
local ok,poll=pcall(setupCogs)
if ok then
    local prev=combo.OnFrame
    combo.OnFrame=function(...)
        if prev then prev(...) end
        poll()
    end
elseif Log then Log.Write(tostring(poll)) end
end
do
local function setupSwap()
    local group=PAGES.group("Carnival Core","Single shop swap")
    group:ForceLocalization("Замена предметов")
    local master=group:Switch("Включить",true)
    master:ToolTip("Управляет закреплением и заменой. При остановке до смены карточки проверь инвентарь.")
    -- Regular shop pools from battlepass.ru/dota2/temnyy-karnaval/balagan-bezumiya/geroi/
    -- Limited offers excluded. Indices correspond to the catalog below.
    local catalog={
        {"Abyssal Blade","panorama/images/items/abyssal_blade_png.vtex_c",false},
        {"Aeon Disk","panorama/images/items/aeon_disk_png.vtex_c",false},
        {"Aether Lens","panorama/images/items/aether_lens_png.vtex_c",false},
        {"Aghanim's Blessing","panorama/images/items/ultimate_scepter_2_png.vtex_c",false},
        {"Aghanim's Scepter","panorama/images/items/ultimate_scepter_png.vtex_c",false},
        {"Aghanim's Shard","panorama/images/items/aghanims_shard_png.vtex_c",false},
        {"Apex","panorama/images/items/apex_png.vtex_c",false},
        {"Arcane Blink","panorama/images/items/arcane_blink_png.vtex_c",false},
        {"Arcane Boots","panorama/images/items/arcane_boots_png.vtex_c",false},
        {"Arcanist's Armor","panorama/images/items/force_field_png.vtex_c",false},
        {"Armlet of Mordiggian","panorama/images/items/armlet_png.vtex_c",false},
        {"Assault Cuirass","panorama/images/items/assault_png.vtex_c",false},
        {"Ballista","panorama/images/items/ballista_png.vtex_c",false},
        {"Band of Elvenskin","panorama/images/items/boots_of_elves_png.vtex_c",false},
        {"Battle Fury","panorama/images/items/bfury_png.vtex_c",false},
        {"Belt of Strength","panorama/images/items/belt_of_strength_png.vtex_c",false},
        {"Black King Bar","panorama/images/items/black_king_bar_png.vtex_c",false},
        {"Blade Mail","panorama/images/items/blade_mail_png.vtex_c",false},
        {"Blade of Alacrity","panorama/images/items/blade_of_alacrity_png.vtex_c",false},
        {"Blades of Attack","panorama/images/items/blades_of_attack_png.vtex_c",false},
        {"Blink Dagger","panorama/images/items/blink_png.vtex_c",false},
        {"Blitz Knuckles","panorama/images/items/blitz_knuckles_png.vtex_c",false},
        {"Bloodslinger","panorama/images/items/bloodslinger_png.vtex_c",false},
        {"Bloodstone","panorama/images/items/bloodstone_png.vtex_c",false},
        {"Bloodthorn","panorama/images/items/bloodthorn_png.vtex_c",false},
        {"Book of the Dead","panorama/images/items/demonicon_png.vtex_c",false},
        {"Boots of Bearing","panorama/images/items/boots_of_bearing_png.vtex_c",false},
        {"Boots of Speed","panorama/images/items/boots_png.vtex_c",false},
        {"Boots of Travel","panorama/images/items/travel_boots_png.vtex_c",false},
        {"Boots of Travel 2","panorama/images/items/travel_boots_2_png.vtex_c",false},
        {"Bracer","panorama/images/items/bracer_png.vtex_c",false},
        {"Broadsword","panorama/images/items/broadsword_png.vtex_c",false},
        {"Broom Handle","panorama/images/items/broom_handle_png.vtex_c",false},
        {"Buckler","panorama/images/items/buckler_png.vtex_c",false},
        {"Butterfly","panorama/images/items/butterfly_png.vtex_c",false},
        {"Caduceus","panorama/images/items/caduceus_png.vtex_c",false},
        {"Chainmail","panorama/images/items/chainmail_png.vtex_c",false},
        {"Chasm Stone","panorama/images/items/chasm_stone_png.vtex_c",false},
        {"Circlet","panorama/images/items/circlet_png.vtex_c",false},
        {"Claymore","panorama/images/items/claymore_png.vtex_c",false},
        {"Cloak","panorama/images/items/cloak_png.vtex_c",false},
        {"Consecrated Wraps","panorama/images/items/consecrated_wraps_png.vtex_c",false},
        {"Crella's Crozier","panorama/images/items/crellas_crozier_png.vtex_c",false},
        {"Crimson Guard","panorama/images/items/crimson_guard_png.vtex_c",false},
        {"Crown","panorama/images/items/crown_png.vtex_c",false},
        {"Crystalys","panorama/images/items/lesser_crit_png.vtex_c",false},
        {"Daedalus","panorama/images/items/greater_crit_png.vtex_c",false},
        {"Dagon","panorama/images/items/dagon_png.vtex_c",false},
        {"Dagon 2","panorama/images/items/dagon_2_png.vtex_c",false},
        {"Dagon 3","panorama/images/items/dagon_3_png.vtex_c",false},
        {"Dagon 4","panorama/images/items/dagon_4_png.vtex_c",false},
        {"Dagon 5","panorama/images/items/dagon_5_png.vtex_c",false},
        {"Dagon Recipe","panorama/images/items/recipe_png.vtex_c",false},
        {"Demon Edge","panorama/images/items/demon_edge_png.vtex_c",false},
        {"Desolator","panorama/images/items/desolator_png.vtex_c",false},
        {"Devil's Will","panorama/images/items/dark_carnival_game_mode/devils_will_png.vtex_c",false},
        {"Diadem","panorama/images/items/diadem_png.vtex_c",false},
        {"Diffusal Blade","panorama/images/items/diffusal_blade_png.vtex_c",false},
        {"Disperser","panorama/images/items/disperser_png.vtex_c",false},
        {"Divine Rapier","panorama/images/items/rapier_png.vtex_c",false},
        {"Dragon Lance","panorama/images/items/dragon_lance_png.vtex_c",false},
        {"Drum of Endurance","panorama/images/items/ancient_janggo_png.vtex_c",false},
        {"Eaglesong","panorama/images/items/eagle_png.vtex_c",false},
        {"Echo Sabre","panorama/images/items/echo_sabre_png.vtex_c",false},
        {"Elven Tunic","panorama/images/items/dark_carnival_game_mode/dc_elven_tunic_png.vtex_c",false},
        {"Enchanted Quiver","panorama/images/items/dark_carnival_game_mode/dc_enchanted_quiver_png.vtex_c",false},
        {"Energy Booster","panorama/images/items/energy_booster_png.vtex_c",false},
        {"Essence Distiller","panorama/images/items/essence_distiller_png.vtex_c",false},
        {"Eternal Shroud","panorama/images/items/eternal_shroud_png.vtex_c",false},
        {"Ethereal Blade","panorama/images/items/ethereal_blade_png.vtex_c",false},
        {"Eul's Scepter of Divinity","panorama/images/items/cyclone_png.vtex_c",false},
        {"Eye of Skadi","panorama/images/items/skadi_png.vtex_c",false},
        {"Fairy's Trinket","panorama/images/items/dark_carnival_game_mode/dc_fairy_trinket_png.vtex_c",false},
        {"Falcon Blade","panorama/images/items/falcon_blade_png.vtex_c",false},
        {"Fluffy Hat","panorama/images/items/fluffy_hat_png.vtex_c",false},
        {"Force Boots","panorama/images/items/force_boots_png.vtex_c",false},
        {"Force Staff","panorama/images/items/force_staff_png.vtex_c",false},
        {"Gauntlets of Strength","panorama/images/items/gauntlets_png.vtex_c",false},
        {"Ghost Scepter","panorama/images/items/ghost_png.vtex_c",false},
        {"Giant's Ring","panorama/images/items/dark_carnival_game_mode/dc_giants_ring_png.vtex_c",false},
        {"Gleipnir","panorama/images/items/gungir_png.vtex_c",false},
        {"Glimmer Cape","panorama/images/items/glimmer_cape_png.vtex_c",false},
        {"Gloves of Haste","panorama/images/items/gloves_png.vtex_c",false},
        {"Guardian Greaves","panorama/images/items/guardian_greaves_png.vtex_c",false},
        {"Hand of Midas","panorama/images/items/hand_of_midas_png.vtex_c",false},
        {"Harpoon","panorama/images/items/harpoon_png.vtex_c",false},
        {"Havoc Hammer","panorama/images/items/havoc_hammer_png.vtex_c",false},
        {"Headdress","panorama/images/items/headdress_png.vtex_c",false},
        {"Heart of Tarrasque","panorama/images/items/heart_png.vtex_c",false},
        {"Heaven's Halberd","panorama/images/items/heavens_halberd_png.vtex_c",false},
        {"Helm of Iron Will","panorama/images/items/helm_of_iron_will_png.vtex_c",false},
        {"Helm of the Dominator","panorama/images/items/helm_of_the_dominator_png.vtex_c",false},
        {"Helm of the Overlord","panorama/images/items/helm_of_the_overlord_png.vtex_c",false},
        {"Holy Locket","panorama/images/items/holy_locket_png.vtex_c",false},
        {"Hurricane Pike","panorama/images/items/hurricane_pike_png.vtex_c",false},
        {"Hydra's Breath","panorama/images/items/hydras_breath_png.vtex_c",false},
        {"Hyperstone","panorama/images/items/hyperstone_png.vtex_c",false},
        {"Kaya","panorama/images/items/kaya_png.vtex_c",false},
        {"Kaya and Sange","panorama/images/items/kaya_and_sange_png.vtex_c",false},
        {"Keen Optic","panorama/images/items/keen_optic_png.vtex_c",false},
        {"Khanda","panorama/images/items/angels_demise_png.vtex_c",false},
        {"Linken's Sphere","panorama/images/items/sphere_png.vtex_c",false},
        {"Lotus Orb","panorama/images/items/lotus_orb_png.vtex_c",false},
        {"Maelstrom","panorama/images/items/maelstrom_png.vtex_c",false},
        {"Mage Slayer","panorama/images/items/mage_slayer_png.vtex_c",false},
        {"Magic Wand","panorama/images/items/magic_wand_png.vtex_c",false},
        {"Manta Style","panorama/images/items/manta_png.vtex_c",false},
        {"Mantle of Intelligence","panorama/images/items/mantle_png.vtex_c",false},
        {"Mask of Madness","panorama/images/items/mask_of_madness_png.vtex_c",false},
        {"Mekansm","panorama/images/items/mekansm_png.vtex_c",false},
        {"Meteor Hammer","panorama/images/items/meteor_hammer_png.vtex_c",false},
        {"Minotaur Horn","panorama/images/items/minotaur_horn_png.vtex_c",false},
        {"Mithril Hammer","panorama/images/items/mithril_hammer_png.vtex_c",false},
        {"Mjollnir","panorama/images/items/mjollnir_png.vtex_c",false},
        {"Monkey King Bar","panorama/images/items/monkey_king_bar_png.vtex_c",false},
        {"Moon Shard","panorama/images/items/moon_shard_png.vtex_c",false},
        {"Morbid Mask","panorama/images/items/lifesteal_png.vtex_c",false},
        {"Mystic Staff","panorama/images/items/mystic_staff_png.vtex_c",false},
        {"Necronomicon","panorama/images/items/necronomicon_png.vtex_c",false},
        {"Necronomicon 2","panorama/images/items/necronomicon_2_png.vtex_c",false},
        {"Necronomicon 3","panorama/images/items/necronomicon_3_png.vtex_c",false},
        {"Necronomicon Recipe","panorama/images/items/recipe_png.vtex_c",false},
        {"Null Talisman","panorama/images/items/null_talisman_png.vtex_c",false},
        {"Nullifier","panorama/images/items/nullifier_png.vtex_c",false},
        {"Oblivion Staff","panorama/images/items/oblivion_staff_png.vtex_c",false},
        {"Observer and Sentry Wards","panorama/images/items/ward_dispenser_png.vtex_c",false},
        {"Octarine Core","panorama/images/items/octarine_core_png.vtex_c",false},
        {"Ogre Axe","panorama/images/items/ogre_axe_png.vtex_c",false},
        {"Orb of Blight","panorama/images/items/blight_stone_png.vtex_c",false},
        {"Orb of Corrosion","panorama/images/items/orb_of_corrosion_png.vtex_c",false},
        {"Orb of Frost","panorama/images/items/orb_of_frost_png.vtex_c",false},
        {"Orb of Venom","panorama/images/items/orb_of_venom_png.vtex_c",false},
        {"Orchid Malevolence","panorama/images/items/orchid_png.vtex_c",false},
        {"Overwhelming Blink","panorama/images/items/overwhelming_blink_png.vtex_c",false},
        {"Paladin Sword","panorama/images/items/dark_carnival_game_mode/dc_paladin_sword_png.vtex_c",false},
        {"Parasma","panorama/images/items/devastator_png.vtex_c",false},
        {"Pavise","panorama/images/items/pavise_png.vtex_c",false},
        {"Pelt of the Old Wolf","panorama/images/items/pelt_of_the_old_wolf_png.vtex_c",false},
        {"Penta-Edged Sword","panorama/images/items/penta_edged_sword_png.vtex_c",false},
        {"Perseverance","panorama/images/items/pers_png.vtex_c",false},
        {"Phase Boots","panorama/images/items/phase_boots_png.vtex_c",false},
        {"Phylactery","panorama/images/items/phylactery_png.vtex_c",false},
        {"Pipe of Insight","panorama/images/items/pipe_png.vtex_c",false},
        {"Platemail","panorama/images/items/platemail_png.vtex_c",false},
        {"Point Booster","panorama/images/items/point_booster_png.vtex_c",false},
        {"Power Treads","panorama/images/items/power_treads_png.vtex_c",false},
        {"Prince's Knife","panorama/images/items/princes_knife_png.vtex_c",false},
        {"Quarterstaff","panorama/images/items/quarterstaff_png.vtex_c",false},
        {"Quelling Blade","panorama/images/items/quelling_blade_png.vtex_c",false},
        {"Quickening Charm","panorama/images/items/dark_carnival_game_mode/dc_quickening_charm_png.vtex_c",false},
        {"Radiance","panorama/images/items/radiance_png.vtex_c",false},
        {"Reaver","panorama/images/items/reaver_png.vtex_c",false},
        {"Refresher Orb","panorama/images/items/refresher_png.vtex_c",false},
        {"Ring of Basilius","panorama/images/items/ring_of_basilius_png.vtex_c",false},
        {"Ring of Health","panorama/images/items/ring_of_health_png.vtex_c",false},
        {"Ring of Protection","panorama/images/items/ring_of_protection_png.vtex_c",false},
        {"Ring of Regen","panorama/images/items/ring_of_regen_png.vtex_c",false},
        {"Ring of Tarrasque","panorama/images/items/ring_of_tarrasque_png.vtex_c",false},
        {"Ristul's Devotion","panorama/images/items/ristuls_devotion_png.vtex_c",false},
        {"Robe of the Magi","panorama/images/items/robe_png.vtex_c",false},
        {"Rod of Atos","panorama/images/items/rod_of_atos_png.vtex_c",false},
        {"Sabatons of Mordiggian","panorama/images/items/berserkers_sabatons_png.vtex_c",false},
        {"Sacred Relic","panorama/images/items/relic_png.vtex_c",false},
        {"Sage's Mask","panorama/images/items/sobi_mask_png.vtex_c",false},
        {"Sange","panorama/images/items/sange_png.vtex_c",false},
        {"Sange and Yasha","panorama/images/items/sange_and_yasha_png.vtex_c",false},
        {"Satanic","panorama/images/items/satanic_png.vtex_c",false},
        {"Scythe of Vyse","panorama/images/items/sheepstick_png.vtex_c",false},
        {"Shadow Amulet","panorama/images/items/shadow_amulet_png.vtex_c",false},
        {"Shadow Blade","panorama/images/items/invis_sword_png.vtex_c",false},
        {"Shawl","panorama/images/items/shawl_png.vtex_c",false},
        {"Shiva's Guard","panorama/images/items/shivas_guard_png.vtex_c",false},
        {"Silver Edge","panorama/images/items/silver_edge_png.vtex_c",false},
        {"Skull Basher","panorama/images/items/basher_png.vtex_c",false},
        {"Skypiercer","panorama/images/items/skypiercer_png.vtex_c",false},
        {"Slippers of Agility","panorama/images/items/slippers_png.vtex_c",false},
        {"Slippers of the Abyss","panorama/images/items/slippers_of_the_abyss_png.vtex_c",false},
        {"Solar Crest","panorama/images/items/solar_crest_png.vtex_c",false},
        {"Soul Booster","panorama/images/items/soul_booster_png.vtex_c",false},
        {"Soul Ring","panorama/images/items/soul_ring_png.vtex_c",false},
        {"Specialist's Array","panorama/images/items/specialists_array_png.vtex_c",false},
        {"Spell Prism","panorama/images/items/dark_carnival_game_mode/dc_spell_prism_png.vtex_c",false},
        {"Spirit Vessel","panorama/images/items/spirit_vessel_png.vtex_c",false},
        {"Splintmail","panorama/images/items/splintmail_png.vtex_c",false},
        {"Staff of Wizardry","panorama/images/items/staff_of_wizardry_png.vtex_c",false},
        {"Starforge","panorama/images/items/starforge_png.vtex_c",false},
        {"Swift Blink","panorama/images/items/swift_blink_png.vtex_c",false},
        {"Talisman of Evasion","panorama/images/items/talisman_of_evasion_png.vtex_c",false},
        {"Telescope","panorama/images/items/spy_gadget_png.vtex_c",false},
        {"Tiara of Selemene","panorama/images/items/tiara_of_selemene_png.vtex_c",false},
        {"Timeless Relic","panorama/images/items/dark_carnival_game_mode/dc_timeless_relic_png.vtex_c",false},
        {"Tranquil Boots","panorama/images/items/tranquil_boots_png.vtex_c",false},
        {"Treads of Ermacor","panorama/images/items/treads_of_ermacor_png.vtex_c",false},
        {"Trickster Cloak","panorama/images/items/dark_carnival_game_mode/dc_trickster_cloak_png.vtex_c",false},
        {"Trident","panorama/images/items/dark_carnival_game_mode/dc_trident_png.vtex_c",false},
        {"Ultimate Orb","panorama/images/items/ultimate_orb_png.vtex_c",false},
        {"Urn of Shadows","panorama/images/items/urn_of_shadows_png.vtex_c",false},
        {"Vambrace","panorama/images/items/vambrace_png.vtex_c",false},
        {"Vampire Fangs","panorama/images/items/vampire_fangs_png.vtex_c",false},
        {"Vanguard","panorama/images/items/vanguard_png.vtex_c",false},
        {"Veil of Discord","panorama/images/items/veil_of_discord_png.vtex_c",false},
        {"Vermillion Robe","panorama/images/items/dark_carnival_game_mode/vermillion_robe_png.vtex_c",false},
        {"Vindicator's Axe","panorama/images/items/vindicators_axe_png.vtex_c",false},
        {"Vitality Booster","panorama/images/items/vitality_booster_png.vtex_c",false},
        {"Vladmir's Offering","panorama/images/items/vladmir_png.vtex_c",false},
        {"Void Stone","panorama/images/items/void_stone_png.vtex_c",false},
        {"Voodoo Mask","panorama/images/items/voodoo_mask_png.vtex_c",false},
        {"Wand of the Brine","panorama/images/items/wand_of_the_brine_png.vtex_c",false},
        {"Watcher's Gaze","panorama/images/items/watchers_gaze_png.vtex_c",false},
        {"Wind Lace","panorama/images/items/wind_lace_png.vtex_c",false},
        {"Wind Waker","panorama/images/items/wind_waker_png.vtex_c",false},
        {"Witch Blade","panorama/images/items/witch_blade_png.vtex_c",false},
        {"Wizard Hat","panorama/images/items/wizard_hat_png.vtex_c",false},
        {"Wraith Band","panorama/images/items/wraith_band_png.vtex_c",false},
        {"Wraith Pact","panorama/images/items/wraith_pact_png.vtex_c",false},
        {"Yasha","panorama/images/items/yasha_png.vtex_c",false},
        {"Yasha and Kaya","panorama/images/items/yasha_and_kaya_png.vtex_c",false},
    }
    local pools={
        arc_warden={3,5,6,7,13,14,16,17,19,20,21,26,28,31,32,35,36,38,39,40,41,46,47,54,55,57,61,63,67,71,72,74,75,76,77,78,81,83,91,95,96,97,98,99,101,104,105,107,108,113,114,117,118,119,120,121,123,128,129,131,132,135,140,142,145,146,147,148,152,155,160,161,164,165,166,167,176,181,182,185,187,188,191,193,195,196,199,204,206,207,209,210,211,214,216,217},
        axe={5,6,7,10,11,12,14,16,17,19,20,21,28,31,32,33,34,37,38,39,40,41,42,44,45,61,63,64,65,71,75,78,80,83,86,87,91,97,108,112,113,117,118,123,128,134,135,139,140,141,143,144,145,146,149,151,152,154,155,156,158,159,160,162,163,164,165,166,167,171,172,176,182,184,185,188,191,193,196,199,200,202,204,205,206,207,210,211,214,216},
        bex={3,5,6,7,8,9,10,12,14,16,17,19,20,21,24,26,27,28,31,34,37,38,39,41,42,43,44,45,48,49,50,51,52,56,62,63,67,71,75,76,77,78,79,82,83,84,87,88,91,97,98,99,108,110,113,117,118,119,120,121,123,127,128,134,135,137,140,143,144,145,146,151,152,154,155,156,157,158,159,160,163,164,165,166,169,171,172,176,178,179,182,184,185,188,190,191,192,193,194,195,196,199,200,201,202,204,205,206,207,208,210,211,213,214,216,217},
        crystal_maiden={3,5,6,7,8,9,10,16,17,19,21,24,26,27,28,31,34,36,37,38,39,41,42,43,45,48,49,50,51,52,56,57,62,63,67,71,75,76,77,78,79,81,82,84,88,98,99,108,110,113,117,118,119,120,121,123,127,128,135,137,140,142,143,144,145,152,154,155,156,157,158,160,161,164,165,169,171,172,176,178,179,182,184,185,189,190,191,192,194,196,199,201,204,206,207,208,210,211,213,214},
        dark_seer={3,5,6,7,8,9,10,12,14,16,17,19,20,21,24,26,27,28,31,34,37,38,39,41,42,43,45,62,63,67,71,75,76,77,78,79,80,82,83,84,87,88,97,98,99,108,110,112,113,117,118,119,120,121,123,127,128,134,135,137,140,143,144,145,146,152,154,155,156,157,158,159,160,164,165,169,171,172,176,178,179,182,184,185,190,191,192,193,194,196,199,200,201,204,205,206,207,208,210,211,213,214},
        dawnbreaker={5,6,7,9,10,11,12,14,16,17,19,20,21,28,31,32,33,34,37,38,39,40,41,42,44,45,46,47,54,55,61,63,64,65,75,78,80,83,84,86,87,88,91,97,108,109,110,112,113,117,118,123,128,129,134,135,139,140,141,143,144,145,146,148,149,151,152,154,155,156,157,158,159,160,162,163,164,165,166,167,171,172,176,182,184,185,188,191,193,196,199,200,202,203,204,205,206,207,209,210,213,214,216},
        dazzle={3,5,6,7,8,9,10,14,16,17,19,20,21,26,27,28,31,34,36,37,39,40,41,42,45,46,47,54,55,57,61,62,63,67,71,75,76,77,78,82,83,84,88,91,95,98,99,108,110,113,118,119,120,121,123,127,128,129,137,140,142,143,145,146,152,154,155,156,157,158,160,164,165,166,169,171,176,178,179,182,185,189,190,191,192,193,194,195,196,204,206,208,209,210,211,213,214,216,217},
        gyrocopter={5,6,7,11,13,14,16,17,19,20,21,28,31,32,35,37,38,39,40,41,46,47,54,55,61,63,65,67,71,72,74,75,77,78,83,91,95,96,97,98,99,104,105,108,109,113,114,116,117,118,123,127,128,129,131,132,135,140,141,144,145,146,147,148,152,155,156,160,162,164,165,167,172,176,177,179,181,182,184,185,187,188,190,191,193,196,199,203,204,206,207,209,210,211,214,216},
        hoodwink={3,5,6,7,9,13,14,16,17,19,20,21,26,28,31,32,35,36,37,38,39,40,41,43,46,47,54,55,57,61,63,67,71,74,75,76,77,78,79,81,82,83,84,88,91,95,96,97,98,101,104,105,108,110,113,114,118,119,120,121,123,127,128,129,132,137,140,142,145,146,147,148,152,154,155,156,157,160,161,164,169,171,176,178,179,181,182,185,187,188,189,190,191,193,194,196,204,206,208,209,210,211,213,214,216,217},
        invoker={3,5,6,7,8,9,13,14,16,17,19,21,22,24,25,26,28,31,32,36,37,38,39,40,43,45,48,49,50,51,52,56,57,61,63,67,70,71,75,76,77,78,79,81,83,84,88,95,98,99,108,110,113,117,118,119,120,121,123,125,127,128,133,134,135,140,142,144,145,146,152,153,154,155,157,158,160,161,164,165,166,172,176,179,182,184,185,189,190,191,193,195,196,199,201,204,206,207,210,211,213,214,216,217},
        keeper_of_the_light={3,5,6,7,8,9,10,14,16,17,19,20,21,24,26,27,28,31,34,37,38,39,41,42,43,45,48,49,50,51,52,56,62,63,67,71,75,76,77,78,79,81,82,84,88,98,99,108,110,113,117,118,119,120,121,123,127,128,135,137,140,143,144,145,152,154,155,156,157,158,159,160,161,164,165,166,169,171,172,176,178,179,182,184,185,189,190,191,192,194,195,196,199,201,204,205,206,207,208,210,211,213,214,216,217},
        kez={5,6,7,11,14,15,16,17,19,20,21,28,31,32,33,34,35,37,39,40,41,46,47,54,55,57,61,63,64,65,67,71,72,74,75,78,83,86,91,97,98,99,104,105,107,108,109,113,114,116,117,118,123,127,128,129,131,132,135,139,140,141,145,146,147,148,149,152,154,155,156,159,160,162,163,164,165,166,167,176,177,179,182,184,185,187,188,190,193,195,196,199,203,204,205,206,207,209,210,211,214,216,217},
        kunkka={5,6,7,11,12,14,15,16,17,19,20,21,28,31,32,33,34,37,38,39,40,44,46,47,54,55,61,63,64,67,71,72,75,78,80,83,86,87,91,97,108,109,112,113,117,118,123,127,128,129,131,134,135,139,140,141,144,145,146,148,149,151,152,154,155,156,159,160,162,163,164,165,167,172,176,177,179,182,184,185,188,190,191,193,196,199,200,202,204,205,206,207,209,210,211,214},
        largo={3,5,6,7,9,10,12,16,17,19,20,24,26,27,28,31,34,36,37,38,39,40,41,42,44,45,46,57,62,63,67,71,75,76,77,78,80,82,84,87,88,91,97,98,99,101,108,110,113,117,118,119,120,121,123,127,128,135,137,140,142,143,144,145,151,152,154,155,156,157,158,159,160,163,164,165,169,171,172,176,178,179,182,184,185,188,189,190,191,192,194,196,199,200,201,202,204,205,206,207,208,210,211,213,214},
        legion_commander={5,6,7,10,11,12,14,15,16,17,19,20,21,28,31,32,33,34,35,37,38,39,40,41,42,44,45,46,47,54,55,61,63,64,65,78,80,83,86,87,91,97,108,109,112,113,117,118,123,128,129,134,135,139,140,141,143,144,145,146,148,149,151,152,154,155,156,158,159,160,162,163,164,165,166,167,171,176,177,182,184,185,188,193,196,199,200,202,203,204,205,206,207,209,210,214,216},
        lina={3,5,6,7,8,9,13,14,16,17,19,20,21,22,24,26,28,31,32,35,37,38,39,40,43,45,46,47,48,49,50,51,52,54,56,57,61,63,65,67,71,75,76,77,78,79,81,83,84,88,95,96,97,98,101,104,108,109,110,113,114,116,117,118,119,120,121,123,125,127,128,132,135,136,140,141,142,145,146,148,152,154,155,156,157,160,161,164,165,167,176,177,179,181,182,185,188,189,190,191,193,196,199,201,203,204,206,207,208,210,211,212,213,214,216,217},
        marci={5,6,7,10,11,14,16,17,19,20,21,28,31,32,33,34,35,37,39,40,41,42,44,45,46,47,54,61,63,64,65,67,71,74,75,78,80,83,86,91,97,104,105,108,109,112,113,114,116,117,118,123,127,128,132,134,135,139,140,141,143,145,146,147,148,149,151,152,154,155,156,158,159,160,162,163,164,165,166,167,171,176,177,179,182,184,185,188,190,193,196,199,200,202,203,204,205,206,207,210,211,214,216},
        mars={5,6,7,10,11,12,14,16,17,19,20,21,28,31,32,33,34,37,38,39,40,41,42,44,45,61,63,64,65,71,75,78,80,83,86,87,91,97,108,112,113,117,118,123,128,134,135,139,140,141,143,144,145,146,149,151,152,154,155,156,158,159,160,162,163,164,165,166,167,171,172,176,182,184,185,188,191,193,196,199,200,202,204,205,206,207,210,211,214,216},
        mirana={3,5,6,7,9,13,14,16,17,19,20,21,28,31,32,35,37,39,40,46,47,54,57,61,63,65,67,71,75,76,77,78,82,83,84,88,95,96,97,98,99,104,107,108,109,110,113,114,116,117,118,123,127,128,132,135,137,140,141,145,146,148,152,154,155,156,157,160,164,165,166,167,169,171,176,177,178,179,181,182,185,187,188,190,191,193,194,195,196,199,203,204,206,207,210,211,213,214,216,217},
        muerta={3,5,6,7,13,14,16,17,19,20,21,22,24,26,28,31,32,36,37,39,40,41,43,46,47,54,57,61,63,67,71,74,75,77,78,79,83,95,96,97,98,104,105,108,109,113,114,117,118,119,120,121,123,125,127,128,132,135,136,140,141,142,145,146,147,148,152,155,160,164,165,176,177,179,181,182,185,187,188,189,190,191,193,196,199,201,203,204,206,207,208,210,211,212,214,216,217},
        oracle={3,5,6,7,8,9,10,14,16,17,19,20,21,24,26,27,28,31,34,36,37,38,39,40,41,42,43,45,46,48,49,50,51,52,56,57,62,63,67,70,71,75,76,77,78,79,82,84,88,98,99,101,108,110,113,117,118,119,120,121,123,127,128,135,137,140,142,143,144,145,152,154,155,156,157,158,160,164,165,166,169,171,172,176,178,179,182,184,185,189,190,191,192,194,195,196,199,201,204,206,207,208,210,211,213,214,216,217},
        snapfire={3,5,6,7,13,14,16,17,19,20,24,26,28,31,32,36,37,38,39,40,46,47,54,55,57,61,63,67,71,75,76,77,78,80,81,82,83,87,91,95,96,97,98,99,104,108,109,113,114,117,118,119,120,121,123,127,128,129,132,135,137,140,141,142,145,146,148,152,155,156,160,161,164,165,167,169,171,176,177,178,179,181,182,185,188,189,190,191,193,194,196,199,201,203,204,206,207,208,209,210,211,213,214,216},
        sniper={3,5,6,7,11,13,14,16,17,19,20,21,22,28,31,32,35,37,39,40,46,47,54,55,57,61,63,65,67,71,72,75,77,78,83,91,95,96,97,98,99,101,104,108,109,113,114,115,116,117,118,123,128,129,131,132,135,140,141,142,145,146,148,152,155,156,160,162,164,165,167,176,177,181,182,185,187,188,189,191,193,196,199,203,206,207,209,210,211,214,216},
        spirit_breaker={5,6,7,10,11,12,14,16,17,19,20,21,28,31,34,37,38,39,41,42,44,45,54,63,65,67,71,74,75,78,80,82,83,87,91,97,98,99,105,108,109,112,113,117,118,123,127,128,132,134,135,137,140,141,143,144,145,147,148,151,152,154,155,156,158,159,160,162,163,164,165,166,169,171,172,176,177,178,179,182,184,185,188,190,191,194,195,196,199,200,202,203,204,205,206,207,210,211,213,214,216,217},
        techies={3,5,6,7,8,9,10,14,16,17,19,21,24,26,27,28,31,34,36,37,38,39,41,42,43,45,48,49,50,51,52,56,57,62,63,67,71,75,76,77,78,79,80,81,82,84,87,88,98,99,108,110,113,118,119,120,121,123,127,128,137,140,142,143,144,145,152,154,155,156,157,158,160,161,164,165,166,169,171,172,176,178,179,182,184,185,189,190,191,192,194,195,196,201,204,206,207,208,210,211,213,214,216,217},
        shredder={3,5,6,7,8,9,10,12,16,17,19,21,24,26,28,31,34,37,38,39,41,42,43,44,45,48,49,50,51,52,56,63,67,71,75,76,77,78,79,80,82,84,87,88,91,97,98,99,108,110,112,113,117,118,119,120,121,123,127,128,134,135,137,140,143,144,145,151,152,154,155,156,157,158,160,163,164,165,169,171,172,176,178,179,182,184,185,188,190,191,194,196,199,200,201,202,204,206,207,210,211,213,214},
        troll_warlord={5,6,7,11,13,14,15,16,17,19,20,21,28,31,32,33,34,35,37,39,40,41,46,47,54,55,61,63,64,65,71,72,74,75,78,80,83,86,91,96,97,104,105,108,109,113,114,116,117,118,123,128,129,131,132,135,139,140,141,145,146,147,148,149,152,154,155,156,159,160,162,163,164,165,166,167,176,177,181,182,184,185,187,188,193,196,199,203,205,206,207,209,210,211,214,216},
        ursa={5,6,7,11,14,15,16,17,19,20,21,28,31,32,33,34,35,37,39,40,41,46,47,54,55,61,63,64,65,71,72,74,75,78,80,83,86,91,97,104,105,108,109,113,114,116,117,118,123,128,129,131,132,135,139,140,141,145,146,147,148,149,152,154,155,156,159,160,162,163,164,165,166,167,176,177,182,184,185,187,188,193,196,199,203,205,206,207,209,210,211,214,216},
        venomancer={3,5,6,7,9,13,14,16,17,19,20,22,24,26,27,28,31,32,34,36,37,38,39,41,44,54,57,61,62,63,67,71,74,75,76,77,78,80,81,82,84,88,91,96,98,99,105,108,109,110,113,117,118,119,120,121,123,125,127,128,132,135,136,137,140,141,142,144,145,147,148,151,152,154,155,156,157,158,160,161,163,164,165,166,169,171,172,176,177,178,179,181,182,184,185,188,189,190,191,192,194,195,196,199,200,201,202,203,204,206,207,208,210,211,212,213,214,216,217},
        void_spirit={5,6,7,8,9,14,16,17,19,20,21,22,24,26,28,31,35,37,38,39,40,41,43,45,46,47,48,49,50,51,52,54,56,63,65,67,71,74,75,78,79,81,83,84,88,97,98,99,104,105,108,109,110,113,114,116,117,118,119,120,121,123,125,127,128,132,135,136,140,141,145,146,147,148,152,154,155,156,157,160,161,164,165,166,167,176,177,179,182,185,188,190,191,193,195,196,199,201,203,204,206,207,208,210,211,212,213,214,216,217},
        windrunner={5,6,7,13,14,16,17,19,20,21,22,28,31,32,37,39,40,41,46,47,54,55,61,63,65,67,71,72,74,75,77,78,82,83,91,95,96,97,98,99,104,105,108,109,113,114,115,116,117,118,123,127,128,129,131,132,135,137,140,145,146,147,148,152,155,156,160,164,165,166,167,169,171,176,178,179,181,182,185,187,188,190,193,194,195,196,199,203,204,206,207,209,210,211,213,214,216,217},
    }
    local filter=group:Switch("Только для героя",true)
    filter:ToolTip("Лавка героя и компоненты его сборки. Дополнительные компоненты из гайда могут не выпадать отдельно.")
    local status=group:Label("Все предметы")
    local entries=catalog
    local picker=group:MultiSelect("Shop target pictures",entries,false)
    picker:ForceLocalization("Нужные предметы")
    picker:ToolTip("Полный список с иконками. Ниже — сборка героя и её компоненты. Повторный выбор снимает цель.")
    local selected=group:Label("Без цели")
    local targets,releases,attempts,revision={},{},{},0
    local busy,applyChoice
    local function reflect()
        local list={}
        for _,e in ipairs(entries) do if targets[e[1]] then list[#list+1]=e[1] end end
        busy=true
        local ok,err=pcall(function()
            picker:Set(list)
            for _,e in ipairs(entries) do
                local on=targets[e[1]]==true
                if picker:Get(e[1])~=on then picker:Set(e[1],on) end
            end
        end)
        busy=false
        if not ok then error(err) end
        revision=revision+1
        selected:ForceLocalization(#list==0 and "Без цели" or #list==1 and list[1] or "Выбрано · "..#list)
    end
    picker:OneItemSelection(false)
    for _,v in ipairs(picker:ListEnabled()) do targets[v]=true end
    picker:SetCallback(function()
        if busy or not applyChoice then return end
        local set={}
        for _,e in ipairs(entries) do if picker:Get(e[1]) then set[e[1]]=true end end
        applyChoice(set)
    end,false)
    reflect()
    local lastPool,refreshAt
    local guideParts={}
    local function refresh(force)
        if not force and os.clock()<(refreshAt or 0) then return end
        refreshAt=os.clock()+0.5
        local hero=filter:Get() and Heroes.GetLocal()
        local key=hero and (NPC.GetUnitName(hero) or ""):gsub("^npc_dota_hero_","")
        local pool=pools[key]
        local baseCount=pool and #pool or 0
        if pool and guideParts[key] then
            local allowed={}
            for _,id in ipairs(pool) do allowed[id]=true end
            pool={}
            for i,row in ipairs(catalog) do
                if allowed[i] or guideParts[key][row[1]] then pool[#pool+1]=i end
            end
        end
        local id=pool and key or "*"
        if lastPool==id then return end
        local list,keep={},{}
        for i=1,pool and #pool or #catalog do
            local row=catalog[pool and pool[i] or i]
            local match=targets[row[1]]==true
            if match then keep[row[1]]=true end
            list[i]={row[1],row[2],match}
        end
        busy=true
        local ok=pcall(function()
            picker:Update(list,false)
            
        end)
        busy=false
        if not ok then
            targets={}
            status:ForceLocalization("Ошибка фильтра")
            return false
        end
        entries=list targets=keep lastPool=id
        reflect()
        local extra=#list-baseCount
        status:ForceLocalization(pool and ("Для героя · "..baseCount..(extra>0 and "  + "..extra.." из гайда" or "")) or "Все предметы · "..#list)
    end
    local plans={
        ["broom handle"]={{"item_ring_of_protection", "item_quelling_blade", "item_recipe_broom_handle"}, {175, 100, 325}, {"ring of protection", "quelling blade"}},
        ["elven tunic"]={{"item_pelt_of_the_old_wolf", "item_hyperstone", "item_talisman_of_evasion", "item_recipe_dc_elven_tunic"}, {1700, 2000, 1300, 500}, {"pelt of the old wolf", "hyperstone", "talisman of evasion"}},
        ["enchanted quiver"]={{"item_broadsword", "item_staff_of_wizardry", "item_recipe_dc_enchanted_quiver"}, {1000, 1000, 700}, {"broadsword", "staff of wizardry"}},
        ["fairy's trinket"]={{"item_fluffy_hat", "item_mantle", "item_recipe_dc_fairy_trinket"}, {250, 140, 460}, {"fluffy hat", "mantle of intelligence"}},
        ["giant's ring"]={{"item_ring_of_health", "item_reaver", "item_ogre_axe", "item_recipe_dc_giants_ring"}, {700, 2800, 1000, 1200}, {"ring of health", "reaver", "ogre axe"}},
        ["paladin sword"]={{"item_sange", "item_vampire_fangs", "item_recipe_dc_paladin_sword"}, {2000, 1850, 1000}, {"sange", "vampire fangs"}},
        ["pelt of the old wolf"]={{"item_wind_lace", "item_ring_of_protection", "item_talisman_of_evasion"}, {225, 175, 1300}, {"wind lace", "ring of protection", "talisman of evasion"}},
        ["slippers of the abyss"]={{"item_phase_boots", "item_mask_of_madness", "item_talisman_of_evasion", "item_recipe_slippers_of_the_abyss"}, {1450, 1800, 1300, 1150}, {"phase boots", "mask of madness", "talisman of evasion"}},
        ["spell prism"]={{"item_dc_quickening_charm", "item_ultimate_orb", "item_recipe_dc_spell_prism"}, {2000, 2800, 600}, {"quickening charm", "ultimate orb"}},
        ["timeless relic"]={{"item_dc_fairy_trinket", "item_mystic_staff", "item_recipe_dc_timeless_relic"}, {850, 2800, 1000}, {"fairy's trinket", "mystic staff"}},
        ["trickster cloak"]={{"item_solar_crest", "item_glimmer_cape", "item_recipe_dc_trickster_cloak"}, {2575, 2150, 1200}, {"solar crest", "glimmer cape"}},
        ["vampire fangs"]={{"item_lifesteal", "item_voodoo_mask", "item_recipe_vampire_fangs"}, {900, 650, 300}, {"morbid mask", "voodoo mask"}},
        ["wand of the brine"]={{"item_mystic_staff", "item_kaya", "item_recipe_wand_of_the_brine"}, {2800, 2000, 600}, {"mystic staff", "kaya"}},
        ["watcher's gaze"]={{"item_desolator", "item_helm_of_iron_will", "item_recipe_watchers_gaze"}, {3500, 975, 1500}, {"desolator", "helm of iron will"}},
        ["aghanim's scepter"]={{"item_point_booster", "item_staff_of_wizardry", "item_ogre_axe", "item_blade_of_alacrity"}, {1200, 1000, 1000, 1000}, {"point booster", "staff of wizardry", "ogre axe", "blade of alacrity"}},
        ["arcane blink"]={{"item_blink", "item_mystic_staff", "item_recipe_arcane_blink"}, {2250, 2800, 1750}, {"blink dagger", "mystic staff"}},
        ["armlet of mordiggian"]={{"item_helm_of_iron_will", "item_gloves", "item_blades_of_attack", "item_recipe_armlet"}, {975, 450, 450, 625}, {"helm of iron will", "gloves of haste", "blades of attack"}},
        ["assault cuirass"]={{"item_buckler", "item_hyperstone", "item_platemail", "item_recipe_assault"}, {425, 2000, 1400, 1300}, {"buckler", "hyperstone", "platemail"}},
        ["battle fury"]={{"item_pers", "item_broadsword", "item_broadsword", "item_quelling_blade", "item_recipe_bfury"}, {1400, 1000, 1000, 100, 400}, {"perseverance", "broadsword", "broadsword", "quelling blade"}},
        ["bloodslinger"]={{"item_sobi_mask", "item_mantle", "item_mantle", "item_blood_grenade", "item_recipe_bloodslinger"}, {175, 140, 140, 50, 420}, {"sage's mask", "mantle of intelligence", "mantle of intelligence", "blood grenade"}},
        ["bloodstone"]={{"item_veil_of_discord", "item_soul_booster"}, {1700, 3000}, {"veil of discord", "soul booster"}},
        ["bloodthorn"]={{"item_orchid", "item_oblivion_staff", "item_recipe_bloodthorn"}, {3275, 1625, 1350}, {"orchid malevolence", "oblivion staff"}},
        ["butterfly"]={{"item_eagle", "item_talisman_of_evasion", "item_quarterstaff"}, {2800, 1300, 900}, {"eaglesong", "talisman of evasion", "quarterstaff"}},
        ["consecrated wraps"]={{"item_vitality_booster", "item_shawl", "item_crown", "item_recipe_consecrated_wraps"}, {1000, 450, 450, 700}, {"vitality booster", "shawl", "crown"}},
        ["crella's crozier"]={{"item_ghost", "item_soul_booster", "item_recipe_crellas_crozier"}, {1500, 3000, 300}, {"ghost scepter", "soul booster"}},
        ["crimson guard"]={{"item_vanguard", "item_buckler", "item_helm_of_iron_will", "item_recipe_crimson_guard"}, {1700, 425, 975, 625}, {"vanguard", "buckler", "helm of iron will"}},
        ["desolator"]={{"item_mithril_hammer", "item_mithril_hammer", "item_blight_stone"}, {1600, 1600, 300}, {"mithril hammer", "mithril hammer", "orb of blight"}},
        ["drum of endurance"]={{"item_headdress", "item_belt_of_strength", "item_wind_lace", "item_recipe_ancient_janggo"}, {425, 450, 225, 525}, {"headdress", "belt of strength", "wind lace"}},
        ["echo sabre"]={{"item_ogre_axe", "item_broadsword", "item_void_stone"}, {1000, 1000, 700}, {"ogre axe", "broadsword", "void stone"}},
        ["essence distiller"]={{"item_urn_of_shadows", "item_chainmail", "item_wizard_hat", "item_recipe_essence_distiller"}, {875, 500, 250, 150}, {"urn of shadows", "chainmail", "wizard hat"}},
        ["ethereal blade"]={{"item_ultimate_orb", "item_ghost", "item_recipe_ethereal_blade"}, {2800, 1500, 900}, {"ultimate orb", "ghost scepter"}},
        ["eul's scepter of divinity"]={{"item_staff_of_wizardry", "item_void_stone", "item_wind_lace", "item_recipe_cyclone"}, {1000, 700, 225, 675}, {"staff of wizardry", "void stone", "wind lace"}},
        ["eye of skadi"]={{"item_ultimate_orb", "item_ultimate_orb", "item_orb_of_frost"}, {2800, 2800, 300}, {"ultimate orb", "ultimate orb", "orb of frost"}},
        ["falcon blade"]={{"item_blades_of_attack", "item_fluffy_hat", "item_sobi_mask", "item_recipe_falcon_blade"}, {450, 250, 175, 250}, {"blades of attack", "fluffy hat", "sage's mask"}},
        ["glimmer cape"]={{"item_shadow_amulet", "item_shawl", "item_recipe_glimmer_cape"}, {900, 450, 800}, {"shadow amulet", "shawl"}},
        ["harpoon"]={{"item_echo_sabre", "item_dragon_lance"}, {2700, 2000}, {"echo sabre", "dragon lance"}},
        ["hurricane pike"]={{"item_force_staff", "item_dragon_lance", "item_recipe_hurricane_pike"}, {2200, 2000, 350}, {"force staff", "dragon lance"}},
        ["kaya and sange"]={{"item_kaya", "item_sange"}, {2000, 2000}, {"kaya", "sange"}},
        ["khanda"]={{"item_phylactery", "item_soul_booster"}, {2600, 3000}, {"phylactery", "soul booster"}},
        ["lotus orb"]={{"item_pers", "item_platemail", "item_energy_booster", "item_recipe_lotus_orb"}, {1400, 1400, 800, 250}, {"perseverance", "platemail", "energy booster"}},
        ["mage slayer"]={{"item_pers", "item_cloak", "item_blades_of_attack", "item_orb_of_venom"}, {1400, 900, 450, 350}, {"perseverance", "cloak", "blades of attack", "orb of venom"}},
        ["mask of madness"]={{"item_lifesteal", "item_quarterstaff"}, {900, 900}, {"morbid mask", "quarterstaff"}},
        ["mjollnir"]={{"item_maelstrom", "item_hyperstone", "item_recipe_mjollnir"}, {2950, 2000, 550}, {"maelstrom", "hyperstone"}},
        ["moon shard"]={{"item_hyperstone", "item_hyperstone"}, {2000, 2000}, {"hyperstone", "hyperstone"}},
        ["nullifier"]={{"item_relic", "item_splintmail"}, {3400, 950}, {"sacred relic", "splintmail"}},
        ["oblivion staff"]={{"item_blitz_knuckles", "item_robe", "item_sobi_mask"}, {1000, 450, 175}, {"blitz knuckles", "robe of the magi", "sage's mask"}},
        ["orb of corrosion"]={{"item_orb_of_frost", "item_blight_stone", "item_slippers", "item_slippers"}, {300, 300, 140, 140}, {"orb of frost", "orb of blight", "slippers of agility", "slippers of agility"}},
        ["overwhelming blink"]={{"item_blink", "item_reaver", "item_recipe_overwhelming_blink"}, {2250, 2800, 1750}, {"blink dagger", "reaver"}},
        ["pavise"]={{"item_wizard_hat", "item_fluffy_hat", "item_ring_of_protection", "item_recipe_pavise"}, {250, 250, 175, 575}, {"wizard hat", "fluffy hat", "ring of protection"}},
        ["perseverance"]={{"item_ring_of_health", "item_void_stone"}, {700, 700}, {"ring of health", "void stone"}},
        ["radiance"]={{"item_relic", "item_talisman_of_evasion"}, {3400, 1300}, {"sacred relic", "talisman of evasion"}},
        ["ristul's devotion"]={{"item_vladmir", "item_splintmail", "item_voodoo_mask"}, {2200, 950, 650}, {"vladmir's offering", "splintmail", "voodoo mask"}},
        ["sange and yasha"]={{"item_sange", "item_yasha"}, {2000, 2000}, {"sange", "yasha"}},
        ["shadow blade"]={{"item_claymore", "item_blitz_knuckles", "item_shadow_amulet"}, {1350, 1000, 900}, {"claymore", "blitz knuckles", "shadow amulet"}},
        ["silver edge"]={{"item_invis_sword", "item_demon_edge", "item_recipe_silver_edge"}, {3250, 2200, 250}, {"shadow blade", "demon edge"}},
        ["skypiercer"]={{"item_heavens_halberd", "item_sange", "item_talisman_of_evasion", "item_recipe_skypiercer"}, {2400, 2000, 1300, 300}, {"heaven's halberd", "sange", "talisman of evasion"}},
        ["solar crest"]={{"item_pavise", "item_chainmail", "item_wind_lace", "item_recipe_solar_crest"}, {1250, 500, 225, 600}, {"pavise", "chainmail", "wind lace"}},
        ["soul booster"]={{"item_point_booster", "item_vitality_booster", "item_energy_booster"}, {1200, 1000, 800}, {"point booster", "vitality booster", "energy booster"}},
        ["soul ring"]={{"item_ring_of_protection", "item_gauntlets", "item_gauntlets", "item_recipe_soul_ring"}, {175, 140, 140, 350}, {"ring of protection", "gauntlets of strength", "gauntlets of strength"}},
        ["spirit vessel"]={{"item_urn_of_shadows", "item_diadem", "item_recipe_spirit_vessel"}, {875, 1000, 850}, {"urn of shadows", "diadem"}},
        ["swift blink"]={{"item_blink", "item_eagle", "item_recipe_swift_blink"}, {2250, 2800, 1750}, {"blink dagger", "eaglesong"}},
        ["vanguard"]={{"item_vitality_booster", "item_ring_of_health"}, {1000, 700}, {"vitality booster", "ring of health"}},
        ["veil of discord"]={{"item_voodoo_mask", "item_robe", "item_fluffy_hat", "item_recipe_veil_of_discord"}, {650, 450, 250, 350}, {"voodoo mask", "robe of the magi", "fluffy hat"}},
        ["vladmir's offering"]={{"item_buckler", "item_ring_of_basilius", "item_lifesteal", "item_blades_of_attack"}, {425, 425, 900, 450}, {"buckler", "ring of basilius", "morbid mask", "blades of attack"}},
        ["wind waker"]={{"item_cyclone", "item_mystic_staff", "item_recipe_wind_waker"}, {2600, 2800, 1400}, {"eul's scepter of divinity", "mystic staff"}},
        ["yasha and kaya"]={{"item_yasha", "item_kaya"}, {2000, 2000}, {"yasha", "kaya"}},
        ["satanic"]={{"item_reaver","item_claymore","item_lifesteal"},{2800,1350,900},{"reaver","claymore","morbid mask"}},
        ["monkey king bar"]={{"item_demon_edge","item_blitz_knuckles","item_quarterstaff","item_recipe_monkey_king_bar"},{2200,1000,900,900},{"demon edge","blitz knuckles","quarterstaff"}},
        ["abyssal blade"]={{"item_basher", "item_dragon_lance", "item_recipe_abyssal_blade"}, {2875, 2000, 1275}, {"skull basher", "dragon lance"}},
        ["aeon disk"]={{"item_vitality_booster", "item_energy_booster", "item_recipe_aeon_disk"}, {1000, 800, 1200}, {"vitality booster", "energy booster"}},
        ["aether lens"]={{"item_energy_booster", "item_void_stone", "item_recipe_aether_lens"}, {800, 700, 600}, {"energy booster", "void stone"}},
        ["black king bar"]={{"item_mithril_hammer", "item_ogre_axe", "item_recipe_black_king_bar"}, {1600, 1000, 1450}, {"mithril hammer", "ogre axe"}},
        ["blade mail"]={{"item_broadsword", "item_splintmail", "item_recipe_blade_mail"}, {1000, 950, 400}, {"broadsword", "splintmail"}},
        ["bracer"]={{"item_circlet", "item_gauntlets", "item_recipe_bracer"}, {155, 140, 210}, {"circlet", "gauntlets of strength"}},
        ["caduceus"]={{"item_force_staff", "item_phylactery", "item_recipe_caduceus"}, {2200, 2600, 600}, {"force staff", "phylactery"}},
        ["crystalys"]={{"item_claymore", "item_blades_of_attack", "item_recipe_lesser_crit"}, {1350, 450, 200}, {"claymore", "blades of attack"}},
        ["daedalus"]={{"item_lesser_crit", "item_demon_edge", "item_recipe_greater_crit"}, {2000, 2200, 1000}, {"crystalys", "demon edge"}},
        ["diffusal blade"]={{"item_blade_of_alacrity", "item_robe", "item_recipe_diffusal_blade"}, {1000, 450, 1050}, {"blade of alacrity", "robe of the magi"}},
        ["disperser"]={{"item_diffusal_blade", "item_eagle", "item_recipe_disperser"}, {2500, 2800, 800}, {"diffusal blade", "eaglesong"}},
        ["dragon lance"]={{"item_blade_of_alacrity", "item_belt_of_strength", "item_recipe_dragon_lance"}, {1000, 450, 550}, {"blade of alacrity", "belt of strength"}},
        ["force staff"]={{"item_staff_of_wizardry", "item_fluffy_hat", "item_recipe_force_staff"}, {1000, 250, 950}, {"staff of wizardry", "fluffy hat"}},
        ["guardian greaves"]={{"item_arcane_boots", "item_mekansm", "item_recipe_guardian_greaves"}, {1500, 1775, 1075}, {"arcane boots", "mekansm"}},
        ["heart of tarrasque"]={{"item_reaver", "item_ring_of_tarrasque", "item_recipe_heart"}, {2800, 1700, 800}, {"reaver", "ring of tarrasque"}},
        ["heaven's halberd"]={{"item_ogre_axe", "item_helm_of_iron_will", "item_recipe_heavens_halberd"}, {1000, 975, 425}, {"ogre axe", "helm of iron will"}},
        ["helm of the dominator"]={{"item_helm_of_iron_will", "item_crown", "item_recipe_helm_of_the_dominator"}, {975, 450, 1125}, {"helm of iron will", "crown"}},
        ["helm of the overlord"]={{"item_helm_of_the_dominator", "item_ultimate_orb", "item_recipe_helm_of_the_overlord"}, {2550, 2800, 300}, {"helm of the dominator", "ultimate orb"}},
        ["holy locket"]={{"item_magic_wand", "item_crown", "item_recipe_holy_locket"}, {460, 450, 1340}, {"magic wand", "crown"}},
        ["kaya"]={{"item_staff_of_wizardry", "item_robe", "item_recipe_kaya"}, {1000, 450, 550}, {"staff of wizardry", "robe of the magi"}},
        ["maelstrom"]={{"item_mithril_hammer", "item_gloves", "item_recipe_maelstrom"}, {1600, 450, 900}, {"mithril hammer", "gloves of haste"}},
        ["manta style"]={{"item_yasha", "item_diadem", "item_recipe_manta"}, {2000, 1000, 1550}, {"yasha", "diadem"}},
        ["mekansm"]={{"item_headdress", "item_chainmail", "item_recipe_mekansm"}, {340, 500, 850}, {"headdress", "chainmail"}},
        ["meteor hammer"]={{"item_kaya", "item_crown", "item_recipe_meteor_hammer"}, {2000, 450, 300}, {"kaya", "crown"}},
        ["necronomicon"]={{"item_staff_of_wizardry", "item_belt_of_strength", "item_recipe_necronomicon"}, {1000, 450, 1250}, {"staff of wizardry", "belt of strength"}},
        ["null talisman"]={{"item_circlet", "item_mantle", "item_recipe_null_talisman"}, {155, 140, 210}, {"circlet", "mantle of intelligence"}},
        ["orchid malevolence"]={{"item_oblivion_staff", "item_claymore", "item_recipe_orchid"}, {1625, 1350, 300}, {"oblivion staff", "claymore"}},
        ["parasma"]={{"item_witch_blade", "item_mystic_staff", "item_recipe_devastator"}, {2775, 2800, 400}, {"witch blade", "mystic staff"}},
        ["phylactery"]={{"item_pers", "item_diadem", "item_recipe_phylactery"}, {1400, 1000, 200}, {"perseverance", "diadem"}},
        ["refresher orb"]={{"item_ring_of_tarrasque", "item_tiara_of_selemene", "item_recipe_refresher"}, {1700, 1700, 1600}, {"ring of tarrasque", "tiara of selemene"}},
        ["rod of atos"]={{"item_staff_of_wizardry", "item_vitality_booster", "item_recipe_rod_of_atos"}, {1000, 1000, 250}, {"staff of wizardry", "vitality booster"}},
        ["sange"]={{"item_ogre_axe", "item_belt_of_strength", "item_recipe_sange"}, {1000, 450, 550}, {"ogre axe", "belt of strength"}},
        ["scythe of vyse"]={{"item_mystic_staff", "item_tiara_of_selemene", "item_recipe_sheepstick"}, {2800, 1700, 700}, {"mystic staff", "tiara of selemene"}},
        ["skull basher"]={{"item_mithril_hammer", "item_belt_of_strength", "item_recipe_basher"}, {1600, 450, 825}, {"mithril hammer", "belt of strength"}},
        ["specialist's array"]={{"item_blade_of_alacrity", "item_broadsword", "item_recipe_specialists_array"}, {1000, 1000, 550}, {"blade of alacrity", "broadsword"}},
        ["starforge"]={{"item_meteor_hammer", "item_ultimate_orb", "item_recipe_starforge"}, {2750, 2800, 450}, {"meteor hammer", "ultimate orb"}},
        ["witch blade"]={{"item_oblivion_staff", "item_chainmail", "item_recipe_witch_blade"}, {1625, 500, 650}, {"oblivion staff", "chainmail"}},
        ["wraith band"]={{"item_circlet", "item_slippers", "item_recipe_wraith_band"}, {155, 140, 210}, {"circlet", "slippers of agility"}},
        ["wraith pact"]={{"item_vladmir", "item_point_booster", "item_recipe_wraith_pact"}, {2200, 1200, 400}, {"vladmir's offering", "point booster"}},
        ["yasha"]={{"item_blade_of_alacrity", "item_boots_of_elves", "item_recipe_yasha"}, {1000, 450, 550}, {"blade of alacrity", "band of elvenskin"}},
    }
    local pin=group:Switch("Закреплять цель",false)
    local source=group:Combo("Заменить",{"Автовыбор","Карточка 1","Карточка 2","Карточка 3","Карточка 4"},0)
    local info=group:Label("Выбери цель")
    local label=group:Label("Замена по кнопке")
    local state,requested,names,costs,parts,current,lastPin,nextCheck
    local function show(text) label:ForceLocalization(text) end
    applyChoice=function(set)
        if state or requested then reflect() return end
        if type(set)=="string" then
            local name=set
            set={}
            for k in pairs(targets) do set[k]=true end
            set[name]=not targets[name] or nil
        end
        for name in pairs(targets) do
            if not set[name] and master:Get() then releases[name]=true attempts[name]=nil end
        end
        for name in pairs(set) do
            releases[name]=nil
            if not targets[name] then pin:Set(true) attempts[name]=nil end
        end
        targets=set
        reflect()
        nextCheck=nil
        show(next(targets) and "Замена по кнопке" or "Выбор снят")
    end
    local clear=group:Button("Снять все и открепить",function() applyChoice({}) end,false,1.0)
    local function stop(msg)
        state=nil requested=false show(msg)
    end
    local function valid(p) return p and p:IsValid() and p:IsVisible() end
    local function scan(p,skip,depth)
        if depth>10 or not valid(p) or p:GetID()==skip or p:GetPanelType()=="DOTADarkCarnivalAugmentDetails" then return "" end
        local text=""
        if p:GetPanelType()=="Label" then text=(p:GetText() or ""):gsub("<[^>]+>",""):lower() end
        for i=0,p:GetChildCount()-1 do text=text.." "..scan(p:GetChild(i),skip,depth+1) end
        return text
    end
    local function shop()
        if Engine.GetLevelNameShort()~="camp" then return end
        local hud=Panorama.GetPanelByName("DotaHud",false)
        if not valid(hud) then return end
        local root=hud:FindChildTraverse("CustomUIRoot")
        if not valid(root) or not root:HasClass("ShopIsOpen") then return end
        local box=root:FindChildTraverse("BasicItemsContainer")
        if valid(box) then return box end
    end
    local function makeGuide()
local heroes={{"Arc Warden","arc_warden","B","37%",{"Daedalus 65%","Power Treads 63%","Hydra's Breath 55%","Mjollnir 48%","Satanic 34%","Aghanim's Scepter 27%","Trident 35%","Ballista 20%","Treads of Ermacor 18%"},{"Legion Commander 45%","Kunkka 36%","Axe 36%","Lina 33%"},{"Spark Wraith, затем Magnetic Field, затем Flux","Spark Wraith, затем Flux, затем Magnetic Field","Magnetic Field, затем Spark Wraith, затем Flux"},{"Spark Wraith   1, 3, 5, 7","Magnetic Field   2, 4, 8, 9","Flux   10, 11, 13, 14","Tempest Double   6, 12, 15"},{"Длительность   Flux  6 → 12","Доп. скорость атаки   Magnetic Field  120 → 200","Радиус попадания   Spark Wraith  225 → 450","Число рун   Runic Infusion  2 → 4","Дальность применения   Tempest Double  700 → 1000"},"heroes/npc_dota_hero_arc_warden",{"items/greater_crit","items/power_treads","items/hydras_breath","items/mjollnir","items/satanic","items/ultimate_scepter","items/dark_carnival_game_mode/dc_trident","items/ballista","items/treads_of_ermacor"},{{"spellicons/arc_warden_spark_wraith","spellicons/arc_warden_magnetic_field","spellicons/arc_warden_flux"},{"spellicons/arc_warden_spark_wraith","spellicons/arc_warden_flux","spellicons/arc_warden_magnetic_field"},{"spellicons/arc_warden_magnetic_field","spellicons/arc_warden_spark_wraith","spellicons/arc_warden_flux"}},{"spellicons/arc_warden_spark_wraith","spellicons/arc_warden_magnetic_field","spellicons/arc_warden_flux","spellicons/arc_warden_tempest_double"},{"spellicons/arc_warden_flux","spellicons/arc_warden_magnetic_field","spellicons/arc_warden_spark_wraith","spellicons/arc_warden_runic_infusion","spellicons/arc_warden_tempest_double"}},{"Axe","axe","A","42%",{"Aghanim's Scepter 66%","Ristul's Devotion 39%","Shiva's Guard 37%","Assault Cuirass 36%","Sabatons of Mordiggian 36%","Crimson Guard 27%","Giant's Ring 21%","Havoc Hammer 15%","Treads of Ermacor 14%"},{"Largo 49%","Legion Commander 48%","Timbersaw 46%","Marci 45%"},{"Counter Helix, затем Battle Hunger, затем Berserker's Call","Counter Helix, затем Berserker's Call, затем Battle Hunger","Battle Hunger, затем Counter Helix, затем Berserker's Call"},{"Counter Helix   1, 3, 5, 7","Battle Hunger   2, 4, 8, 9","Berserker's Call   10, 11, 13, 14","Culling Blade   6, 12, 15"},{"Доп. броня   Berserker's Call  15 → 35","Лечение в секунду   Battle Hunger  24 → 39","Урон   Counter Helix  160 → 290","Урон   Culling Blade  350 → 670"},"heroes/npc_dota_hero_axe",{"items/ultimate_scepter","items/ristuls_devotion","items/shivas_guard","items/assault","items/berserkers_sabatons","items/crimson_guard","items/dark_carnival_game_mode/dc_giants_ring","items/havoc_hammer","items/treads_of_ermacor"},{{"spellicons/axe_counter_helix","spellicons/axe_battle_hunger","spellicons/axe_berserkers_call"},{"spellicons/axe_counter_helix","spellicons/axe_berserkers_call","spellicons/axe_battle_hunger"},{"spellicons/axe_battle_hunger","spellicons/axe_counter_helix","spellicons/axe_berserkers_call"}},{"spellicons/axe_counter_helix","spellicons/axe_battle_hunger","spellicons/axe_berserkers_call","spellicons/axe_culling_blade"},{"spellicons/axe_berserkers_call","spellicons/axe_battle_hunger","spellicons/axe_counter_helix","spellicons/axe_culling_blade"}},{"Bex & Bogg","bex","C","33%",{"Aghanim's Scepter 54%","Octarine Core 43%","Ristul's Devotion 27%","Shiva's Guard 26%","Wind Waker 22%","Bloodstone 21%","Boots of Bearing 20%","Spell Prism 19%","Trident 19%"},{"Legion Commander 40%","Windranger 36%","Timbersaw 36%","Dark Seer 35%"},{"Shriek of Shuggoth, затем Cosmic Horrors, затем Eldritch Grasp","Cosmic Horrors, затем Shriek of Shuggoth, затем Eldritch Grasp","Cosmic Horrors, затем Eldritch Grasp, затем Shriek of Shuggoth"},{"Shriek of Shuggoth   1, 3, 5, 7","Cosmic Horrors   2, 4, 8, 9","Eldritch Grasp   10, 11, 13, 14","The Howling Mass   6, 12, 15"},{"Урон от попадания   Cosmic Horrors  125 → 325","Урон от притягивания   Eldritch Grasp  150 → 400","Урон за волну   Shriek of Shuggoth  40 → 70","Длительность замедления   Tendril from Beyond  0,25 → 0,75","Радиус урона   The Howling Mass  250 → 375","Магический урон от атак жертвы   Mouth of Madness  20 → 70"},"heroes/npc_dota_hero_bex",{"items/ultimate_scepter","items/octarine_core","items/ristuls_devotion","items/shivas_guard","items/wind_waker","items/bloodstone","items/boots_of_bearing","items/dark_carnival_game_mode/dc_spell_prism","items/dark_carnival_game_mode/dc_trident"},{{"spellicons/bex_shriek","spellicons/bex_cosmic_horrors","spellicons/bex_eldritch_grasp"},{"spellicons/bex_cosmic_horrors","spellicons/bex_shriek","spellicons/bex_eldritch_grasp"},{"spellicons/bex_cosmic_horrors","spellicons/bex_eldritch_grasp","spellicons/bex_shriek"}},{"spellicons/bex_shriek","spellicons/bex_cosmic_horrors","spellicons/bex_eldritch_grasp","spellicons/bex_howling_mass"},{"spellicons/bex_cosmic_horrors","spellicons/bex_eldritch_grasp","spellicons/bex_shriek","spellicons/bex_tendril","spellicons/bex_howling_mass","spellicons/bex_madness"}},{"Crystal Maiden","crystal_maiden","A","41%",{"Aghanim's Scepter 74%","Octarine Core 46%","Kaya and Sange 28%","Shiva's Guard 28%","Guardian Greaves 22%","Wind Waker 21%","Boots of Bearing 34%","Spell Prism 21%","Wand of the Brine 18%"},{"Largo 50%","Legion Commander 47%","Venomancer 46%","Marci 46%"},{"Crystal Nova, затем Arcane Aura, затем Frostbite","Crystal Nova, затем Frostbite, затем Arcane Aura","Arcane Aura, затем Crystal Nova, затем Frostbite"},{"Crystal Nova   1, 3, 5, 7","Arcane Aura   2, 8, 9, 10","Frostbite   4, 11, 13, 14","Freezing Field   6, 12, 15"},{"Урон   Crystal Nova  260 → 510","Длительность   Frostbite  3 → 5,5","Доп. восстановление маны   Arcane Aura  2,5 → 4,25","Урон от взрыва   Freezing Field  225 → 375"},"heroes/npc_dota_hero_crystal_maiden",{"items/ultimate_scepter","items/octarine_core","items/kaya_and_sange","items/shivas_guard","items/guardian_greaves","items/wind_waker","items/boots_of_bearing","items/dark_carnival_game_mode/dc_spell_prism","items/wand_of_the_brine"},{{"spellicons/crystal_maiden_crystal_nova","spellicons/crystal_maiden_brilliance_aura","spellicons/crystal_maiden_frostbite"},{"spellicons/crystal_maiden_crystal_nova","spellicons/crystal_maiden_frostbite","spellicons/crystal_maiden_brilliance_aura"},{"spellicons/crystal_maiden_brilliance_aura","spellicons/crystal_maiden_crystal_nova","spellicons/crystal_maiden_frostbite"}},{"spellicons/crystal_maiden_crystal_nova","spellicons/crystal_maiden_brilliance_aura","spellicons/crystal_maiden_frostbite","spellicons/crystal_maiden_freezing_field"},{"spellicons/crystal_maiden_crystal_nova","spellicons/crystal_maiden_frostbite","spellicons/crystal_maiden_brilliance_aura","spellicons/crystal_maiden_freezing_field"}},{"Dark Seer","dark_seer","S+","47%",{"Aghanim's Scepter 57%","Shiva's Guard 42%","Ristul's Devotion 41%","Octarine Core 38%","Kaya and Sange 30%","Guardian Greaves 30%","Boots of Bearing 24%","Spell Prism 16%","Giant's Ring 13%"},{"Largo 54%","Legion Commander 52%","Marci 51%","Venomancer 50%"},{"Ion Shell, затем Vacuum, затем Surge","Ion Shell, затем Surge, затем Vacuum","Vacuum, затем Ion Shell, затем Surge"},{"Ion Shell   1, 3, 5, 7","Vacuum   2, 4, 8, 9","Surge   10, 11, 13, 14","Wall of Replica   6, 12, 15"},{"Урон   Vacuum  340 → 615","Урон в секунду   Ion Shell  80 → 140","Длительность   Surge  6 → 8,5","Макс. длительность оглушения   Normal Punch  1,25 → 2,5","Урон   Wall of Replica  55 → 130"},"heroes/npc_dota_hero_dark_seer",{"items/ultimate_scepter","items/shivas_guard","items/ristuls_devotion","items/octarine_core","items/kaya_and_sange","items/guardian_greaves","items/boots_of_bearing","items/dark_carnival_game_mode/dc_spell_prism","items/dark_carnival_game_mode/dc_giants_ring"},{{"spellicons/dark_seer_ion_shell","spellicons/dark_seer_vacuum","spellicons/dark_seer_surge"},{"spellicons/dark_seer_ion_shell","spellicons/dark_seer_surge","spellicons/dark_seer_vacuum"},{"spellicons/dark_seer_vacuum","spellicons/dark_seer_ion_shell","spellicons/dark_seer_surge"}},{"spellicons/dark_seer_ion_shell","spellicons/dark_seer_vacuum","spellicons/dark_seer_surge","spellicons/dark_seer_wall_of_replica"},{"spellicons/dark_seer_vacuum","spellicons/dark_seer_ion_shell","spellicons/dark_seer_surge","spellicons/dark_seer_normal_punch","spellicons/dark_seer_wall_of_replica"}},{"Dawnbreaker","dawnbreaker","C","35%",{"Daedalus 46%","Sabatons of Mordiggian 39%","Ristul's Devotion 38%","Assault Cuirass 33%","Aghanim's Scepter 29%","Echo Sabre 26%","Treads of Ermacor 23%","Watcher's Gaze 22%","Arcanist's Armor 13%"},{"Legion Commander 43%","Windranger 38%","Snapfire 35%","Kunkka 34%"},{"Starbreaker, затем Luminosity, затем Celestial Hammer","Luminosity, затем Starbreaker, затем Celestial Hammer","Celestial Hammer, затем Starbreaker, затем Luminosity"},{"Starbreaker   1, 3, 5, 7","Luminosity   2, 4, 8, 9","Celestial Hammer   10, 11, 13, 14","Solar Guardian   6, 12, 15"},{"Доп. урон от взмахов и удара   Starbreaker  65 → 165","Лечение от капитанов   Luminosity  25% → 41%","Урон молота   Celestial Hammer  140 → 310","Урон за пульсацию   Solar Guardian  70 → 130"},"heroes/npc_dota_hero_dawnbreaker",{"items/greater_crit","items/berserkers_sabatons","items/ristuls_devotion","items/assault","items/ultimate_scepter","items/echo_sabre","items/treads_of_ermacor","items/watchers_gaze","items/force_field"},{{"spellicons/dawnbreaker_fire_wreath","spellicons/dawnbreaker_luminosity","spellicons/dawnbreaker_celestial_hammer"},{"spellicons/dawnbreaker_luminosity","spellicons/dawnbreaker_fire_wreath","spellicons/dawnbreaker_celestial_hammer"},{"spellicons/dawnbreaker_celestial_hammer","spellicons/dawnbreaker_fire_wreath","spellicons/dawnbreaker_luminosity"}},{"spellicons/dawnbreaker_fire_wreath","spellicons/dawnbreaker_luminosity","spellicons/dawnbreaker_celestial_hammer","spellicons/dawnbreaker_solar_guardian"},{"spellicons/dawnbreaker_fire_wreath","spellicons/dawnbreaker_luminosity","spellicons/dawnbreaker_celestial_hammer","spellicons/dawnbreaker_solar_guardian"}},{"Dazzle","dazzle","C","34%",{"Aghanim's Scepter 66%","Octarine Core 64%","Guardian Greaves 36%","Wind Waker 31%","Daedalus 18%","Power Treads 14%","Spell Prism 38%","Trident 24%","Trickster Cloak 17%"},{"Legion Commander 42%","Axe 34%","Kunkka 33%","Troll Warlord 33%"},{"Shadow Wave, затем Poison Touch, затем Shallow Grave","Shadow Wave, затем Shallow Grave, затем Poison Touch","Poison Touch, затем Shadow Wave, затем Shallow Grave"},{"Shadow Wave   1, 3, 5, 7","Poison Touch   2, 8, 9, 10","Shallow Grave   4, 11, 13, 14","Nothl Projection   6, 12, 15"},{"Урон в секунду   Poison Touch  52 → 92","Лечение/урон   Shadow Wave  175 → 325","Дальность применения   Nothl Projection  450 → 700","Усиление лечения за 10% отсутствующего здоровья   Shallow Grave  9% → 24%"},"heroes/npc_dota_hero_dazzle",{"items/ultimate_scepter","items/octarine_core","items/guardian_greaves","items/wind_waker","items/greater_crit","items/power_treads","items/dark_carnival_game_mode/dc_spell_prism","items/dark_carnival_game_mode/dc_trident","items/dark_carnival_game_mode/dc_trickster_cloak"},{{"spellicons/dazzle_shadow_wave","spellicons/dazzle_poison_touch","spellicons/dazzle_shallow_grave"},{"spellicons/dazzle_shadow_wave","spellicons/dazzle_shallow_grave","spellicons/dazzle_poison_touch"},{"spellicons/dazzle_poison_touch","spellicons/dazzle_shadow_wave","spellicons/dazzle_shallow_grave"}},{"spellicons/dazzle_shadow_wave","spellicons/dazzle_poison_touch","spellicons/dazzle_shallow_grave","spellicons/dazzle_nothl_projection"},{"spellicons/dazzle_poison_touch","spellicons/dazzle_shadow_wave","spellicons/dazzle_nothl_projection","spellicons/dazzle_shallow_grave"}},{"Gyrocopter","gyrocopter","S","44%",{"Daedalus 58%","Satanic 50%","Hydra's Breath 49%","Aghanim's Scepter 45%","Butterfly 38%","Power Treads 35%","Treads of Ermacor 13%","Ballista 10%","Slippers of the Abyss 7%"},{"Largo 52%","Legion Commander 51%","Marci 48%","Dark Seer 48%"},{"Flak Cannon, затем Rocket Barrage, затем Homing Missile","Rocket Barrage, затем Flak Cannon, затем Homing Missile","Flak Cannon, затем Homing Missile, затем Rocket Barrage"},{"Flak Cannon   1, 3, 5, 7","Rocket Barrage   2, 4, 8, 9","Homing Missile   10, 11, 13, 14","Call Down   6, 12, 15"},{"Ракет в секунду   Rocket Barrage  10 → 17","Урон   Homing Missile  360 → 610","Число доп. целей   Flak Cannon  7 → 12","Число турелей   Side Gunner  1 → 2","Доп. скорость за героя   Afterburner  1 → 5","Число ударов   Call Down  3 → 7"},"heroes/npc_dota_hero_gyrocopter",{"items/greater_crit","items/satanic","items/hydras_breath","items/ultimate_scepter","items/butterfly","items/power_treads","items/treads_of_ermacor","items/ballista","items/slippers_of_the_abyss"},{{"spellicons/gyrocopter_flak_cannon","spellicons/gyrocopter_rocket_barrage","spellicons/gyrocopter_homing_missile"},{"spellicons/gyrocopter_rocket_barrage","spellicons/gyrocopter_flak_cannon","spellicons/gyrocopter_homing_missile"},{"spellicons/gyrocopter_flak_cannon","spellicons/gyrocopter_homing_missile","spellicons/gyrocopter_rocket_barrage"}},{"spellicons/gyrocopter_flak_cannon","spellicons/gyrocopter_rocket_barrage","spellicons/gyrocopter_homing_missile","spellicons/gyrocopter_call_down"},{"spellicons/gyrocopter_rocket_barrage","spellicons/gyrocopter_homing_missile","spellicons/gyrocopter_flak_cannon","spellicons/gyrocopter_side_gunner_spawn_ability","spellicons/gyrocopter_afterburner","spellicons/gyrocopter_call_down"}},{"Hoodwink","hoodwink","S","45%",{"Daedalus 73%","Hydra's Breath 59%","Mjollnir 57%","Power Treads 43%","Butterfly 38%","Desolator 21%","Watcher's Gaze 33%","Treads of Ermacor 25%","Ballista 15%"},{"Largo 52%","Legion Commander 52%","Marci 50%","Dark Seer 50%"},{"Acorn Shot, затем Bushwhack, затем Scurry","Acorn Shot, затем Scurry, затем Bushwhack","Bushwhack, затем Acorn Shot, затем Scurry"},{"Acorn Shot   1, 3, 5, 7","Bushwhack   2, 4, 8, 9","Scurry   10, 11, 13, 14","Sharpshooter   6, 12, 15"},{"Базовый урон   Acorn Shot  180 → 330","Суммарный урон   Bushwhack  360 → 680","Длительность   Scurry  5 → 8","Урон от Sharpshooter   Decoy  60% → 104%","Урон   Hunter's Boomerang  200 → 450","Макс. урон   Sharpshooter  1200 → 2300"},"heroes/npc_dota_hero_hoodwink",{"items/greater_crit","items/hydras_breath","items/mjollnir","items/power_treads","items/butterfly","items/desolator","items/watchers_gaze","items/treads_of_ermacor","items/ballista"},{{"spellicons/hoodwink_acorn_shot","spellicons/hoodwink_bushwhack","spellicons/hoodwink_scurry"},{"spellicons/hoodwink_acorn_shot","spellicons/hoodwink_scurry","spellicons/hoodwink_bushwhack"},{"spellicons/hoodwink_bushwhack","spellicons/hoodwink_acorn_shot","spellicons/hoodwink_scurry"}},{"spellicons/hoodwink_acorn_shot","spellicons/hoodwink_bushwhack","spellicons/hoodwink_scurry","spellicons/hoodwink_sharpshooter"},{"spellicons/hoodwink_acorn_shot","spellicons/hoodwink_bushwhack","spellicons/hoodwink_scurry","spellicons/hoodwink_decoy","spellicons/hoodwink_hunters_boomerang","spellicons/hoodwink_sharpshooter"}},{"Invoker","invoker","C","30%",{"Octarine Core 56%","Aghanim's Scepter 52%","Wind Waker 27%","Power Treads 26%","Shiva's Guard 19%","Guardian Greaves 14%","Trident 31%","Spell Prism 29%","Treads of Ermacor 19%"},{"Legion Commander 36%","Timbersaw 32%","Windranger 32%","Snapfire 30%"},{"Exort, затем Wex, затем Quas","Exort, затем Quas, затем Wex","Wex, затем Exort, затем Quas"},{},{"Урон от заморозки (Quas)   Cold Snap  92 → 132","Базовый урон   Tornado  50 → 370","Мана за крипа   E.M.P.  5 → 10","Урон от касания (Exort)   Chaos Meteor  215 → 465","Радиус   Sun Strike  175 → 255","Скорость владельца (Wex)   Ghost Walk  20% → 40%","Длительность   Alacrity  9 → 13","Здоровье (Quas)   Forge Spirit  1100 → 1600","Урон в секунду (Exort)   Ice Wall  78 → 128","Урон (Exort)   Deafening Blast  390 → 640"},"heroes/npc_dota_hero_invoker",{"items/octarine_core","items/ultimate_scepter","items/wind_waker","items/power_treads","items/shivas_guard","items/guardian_greaves","items/dark_carnival_game_mode/dc_trident","items/dark_carnival_game_mode/dc_spell_prism","items/treads_of_ermacor"},{{"spellicons/invoker_exort","spellicons/invoker_wex","spellicons/invoker_quas"},{"spellicons/invoker_exort","spellicons/invoker_quas","spellicons/invoker_wex"},{"spellicons/invoker_wex","spellicons/invoker_exort","spellicons/invoker_quas"}},{},{"spellicons/invoker_cold_snap","spellicons/invoker_tornado","spellicons/invoker_emp","spellicons/invoker_chaos_meteor","spellicons/invoker_sun_strike","spellicons/invoker_ghost_walk","spellicons/invoker_alacrity","spellicons/invoker_forge_spirit","spellicons/invoker_ice_wall","spellicons/invoker_deafening_blast"}},{"Keeper of the Light","keeper_of_the_light","B","37%",{"Octarine Core 55%","Aghanim's Scepter 43%","Wind Waker 40%","Ristul's Devotion 28%","Guardian Greaves 17%","Eul's Scepter of Divinity 12%","Boots of Bearing 33%","Spell Prism 32%","Trident 23%"},{"Legion Commander 44%","Gyrocopter 36%","Sniper 33%"},{"Illuminate, затем Chakra Magic, затем Blinding Light","Chakra Magic, затем Illuminate, затем Blinding Light","Illuminate, затем Blinding Light, затем Chakra Magic"},{"Illuminate   1, 3, 5, 7","Chakra Magic   2, 4, 8, 9","Blinding Light   10, 11, 13, 14","Spirit Form   6, 12, 15"},{"Макс. урон   Illuminate  500 → 900"},"heroes/npc_dota_hero_keeper_of_the_light",{"items/octarine_core","items/ultimate_scepter","items/wind_waker","items/ristuls_devotion","items/guardian_greaves","items/cyclone","items/boots_of_bearing","items/dark_carnival_game_mode/dc_spell_prism","items/dark_carnival_game_mode/dc_trident"},{{"spellicons/keeper_of_the_light_illuminate","spellicons/keeper_of_the_light_chakra_magic","spellicons/keeper_of_the_light_blinding_light"},{"spellicons/keeper_of_the_light_chakra_magic","spellicons/keeper_of_the_light_illuminate","spellicons/keeper_of_the_light_blinding_light"},{"spellicons/keeper_of_the_light_illuminate","spellicons/keeper_of_the_light_blinding_light","spellicons/keeper_of_the_light_chakra_magic"}},{"spellicons/keeper_of_the_light_illuminate","spellicons/keeper_of_the_light_chakra_magic","spellicons/keeper_of_the_light_blinding_light","spellicons/keeper_of_the_light_spirit_form"},{"spellicons/keeper_of_the_light_illuminate"}},{"Kez","kez","S","42%",{"Daedalus 72%","Satanic 47%","Aghanim's Scepter 38%","Butterfly 36%","Power Treads 33%","Desolator 22%","Watcher's Gaze 34%","Trident 27%","Treads of Ermacor 23%"},{"Legion Commander 50%","Dark Seer 46%","Timbersaw 45%","Venomancer 45%"},{"Echo Slash, затем Kazurai Katana, затем Grappling Claw","Echo Slash, затем Grappling Claw, затем Kazurai Katana","Kazurai Katana, затем Echo Slash, затем Grappling Claw"},{"Echo Slash   1, 3, 5, 7","Kazurai Katana   2, 4, 8, 9","Grappling Claw   10, 11, 13, 14","Raptor Dance   6, 12, 15"},{"Число выпадов   Echo Slash  2 → 4","Скорость притягивания   Grappling Claw  1800 → 3400","Урон в секунду   Kazurai Katana  12% → 18%","Число ударов   Raptor Dance  4 → 8","Урон повторных атак   Falcon Rush  45% → 60%","Число отскоков   Talon Toss  4 → 8","Шанс критической атаки   Shodo Sai  25% → 34%","Доп. скорость передвижения   Raven's Veil  35% → 60%"},"heroes/npc_dota_hero_kez",{"items/greater_crit","items/satanic","items/ultimate_scepter","items/butterfly","items/power_treads","items/desolator","items/watchers_gaze","items/dark_carnival_game_mode/dc_trident","items/treads_of_ermacor"},{{"spellicons/kez_echo_slash","spellicons/kez_kazurai_katana","spellicons/kez_grappling_claw"},{"spellicons/kez_echo_slash","spellicons/kez_grappling_claw","spellicons/kez_kazurai_katana"},{"spellicons/kez_kazurai_katana","spellicons/kez_echo_slash","spellicons/kez_grappling_claw"}},{"spellicons/kez_echo_slash","spellicons/kez_kazurai_katana","spellicons/kez_grappling_claw","spellicons/kez_raptor_dance"},{"spellicons/kez_echo_slash","spellicons/kez_grappling_claw","spellicons/kez_kazurai_katana","spellicons/kez_raptor_dance","spellicons/kez_falcon_rush","spellicons/kez_talon_toss","spellicons/kez_shodo_sai","spellicons/kez_ravens_veil"}},{"Kunkka","kunkka","S","44%",{"Aghanim's Scepter 64%","Daedalus 42%","Octarine Core 41%","Ristul's Devotion 37%","Sabatons of Mordiggian 34%","Shiva's Guard 28%","Spell Prism 17%","Watcher's Gaze 11%","Giant's Ring 11%"},{"Largo 52%","Legion Commander 50%","Marci 49%","Dark Seer 47%"},{"Tidebringer, затем Torrent, затем X Marks the Spot","Torrent, затем Tidebringer, затем X Marks the Spot","Tidebringer, затем X Marks the Spot, затем Torrent"},{"Tidebringer   1, 3, 5, 7","Torrent   2, 4, 8, 9","X Marks the Spot   10, 11, 13, 14","Ghostship   6, 12, 15"},{"Урон   Torrent  320 → 570","Урон от возвращения   X Marks the Spot  375 → 695","Дополнительный урон   Tidebringer  140 → 270","Откладываемый урон   Admiral's Rum  18% → 27%","Урон   Tidal Wave  180 → 430","Длительность оглушения   Ghostship  1,2 → 3,7"},"heroes/npc_dota_hero_kunkka",{"items/ultimate_scepter","items/greater_crit","items/octarine_core","items/ristuls_devotion","items/berserkers_sabatons","items/shivas_guard","items/dark_carnival_game_mode/dc_spell_prism","items/watchers_gaze","items/dark_carnival_game_mode/dc_giants_ring"},{{"spellicons/kunkka_tidebringer","spellicons/kunkka_torrent","spellicons/kunkka_x_marks_the_spot"},{"spellicons/kunkka_torrent","spellicons/kunkka_tidebringer","spellicons/kunkka_x_marks_the_spot"},{"spellicons/kunkka_tidebringer","spellicons/kunkka_x_marks_the_spot","spellicons/kunkka_torrent"}},{"spellicons/kunkka_tidebringer","spellicons/kunkka_torrent","spellicons/kunkka_x_marks_the_spot","spellicons/kunkka_ghostship"},{"spellicons/kunkka_torrent","spellicons/kunkka_x_marks_the_spot","spellicons/kunkka_tidebringer","spellicons/kunkka_admirals_rum","spellicons/kunkka_tidal_wave","spellicons/kunkka_ghostship"}},{"Largo","largo","S+","49%",{"Aghanim's Scepter 81%","Kaya and Sange 58%","Guardian Greaves 48%","Ristul's Devotion 47%","Shiva's Guard 33%","Bloodstone 30%","Boots of Bearing 18%","Giant's Ring 11%","Wand of the Brine 11%"},{"Timbersaw 56%","Legion Commander 55%","Dark Seer 54%","Hoodwink 52%"},{"Frogstomp, затем Croak of Genius, затем Catchy Lick","Croak of Genius, затем Frogstomp, затем Catchy Lick","Frogstomp, затем Catchy Lick, затем Croak of Genius"},{"Frogstomp   1, 3, 5, 7","Croak of Genius   2, 4, 8, 9","Catchy Lick   10, 11, 13, 14","Amphibian Rhapsody   6, 12, 15"},{"Урон   Catchy Lick  340 → 660","Число притопов   Frogstomp  7 → 10","Уменьшение расхода маны   Croak of Genius  15% → 22%"},"heroes/npc_dota_hero_largo",{"items/ultimate_scepter","items/kaya_and_sange","items/guardian_greaves","items/ristuls_devotion","items/shivas_guard","items/bloodstone","items/boots_of_bearing","items/dark_carnival_game_mode/dc_giants_ring","items/wand_of_the_brine"},{{"spellicons/largo_frogstomp","spellicons/largo_croak_of_genius","spellicons/largo_catchy_lick"},{"spellicons/largo_croak_of_genius","spellicons/largo_frogstomp","spellicons/largo_catchy_lick"},{"spellicons/largo_frogstomp","spellicons/largo_catchy_lick","spellicons/largo_croak_of_genius"}},{"spellicons/largo_frogstomp","spellicons/largo_croak_of_genius","spellicons/largo_catchy_lick","spellicons/largo_amphibian_rhapsody"},{"spellicons/largo_catchy_lick","spellicons/largo_frogstomp","spellicons/largo_croak_of_genius"}},{"Legion Commander","legion_commander","S+","48%",{"Daedalus 52%","Assault Cuirass 47%","Sabatons of Mordiggian 41%","Ristul's Devotion 38%","Satanic 32%","Aghanim's Scepter 29%","Watcher's Gaze 21%","Treads of Ermacor 12%","Giant's Ring 10%"},{"Largo 55%","Marci 54%","Mirana 53%","Hoodwink 52%"},{"Overwhelming Odds, затем Moment of Courage, затем Press The Attack","Moment of Courage, затем Overwhelming Odds, затем Press The Attack","Overwhelming Odds, затем Press The Attack, затем Moment of Courage"},{"Overwhelming Odds   1, 3, 5, 7","Moment of Courage   2, 4, 8, 9","Press The Attack   10, 11, 13, 14","Gladiators, Unite!   6, 12, 15"},{"Доп. скорость атаки   Overwhelming Odds  125 → 225","Доля урона от атаки   Moment of Courage  100% → 150%","Доп. скорость передвижения   Press The Attack  22% → 34%","Доп. урон за убитого крипа   Gladiators, Unite!  1 → 2"},"heroes/npc_dota_hero_legion_commander",{"items/greater_crit","items/assault","items/berserkers_sabatons","items/ristuls_devotion","items/satanic","items/ultimate_scepter","items/watchers_gaze","items/treads_of_ermacor","items/dark_carnival_game_mode/dc_giants_ring"},{{"spellicons/legion_commander_overwhelming_odds","spellicons/legion_commander_moment_of_courage","spellicons/legion_commander_press_the_attack"},{"spellicons/legion_commander_moment_of_courage","spellicons/legion_commander_overwhelming_odds","spellicons/legion_commander_press_the_attack"},{"spellicons/legion_commander_overwhelming_odds","spellicons/legion_commander_press_the_attack","spellicons/legion_commander_moment_of_courage"}},{"spellicons/legion_commander_overwhelming_odds","spellicons/legion_commander_moment_of_courage","spellicons/legion_commander_press_the_attack","spellicons/legion_commander_gladiators_unite"},{"spellicons/legion_commander_overwhelming_odds","spellicons/legion_commander_moment_of_courage","spellicons/legion_commander_press_the_attack","spellicons/legion_commander_gladiators_unite"}},{"Lina","lina","S","42%",{"Daedalus 47%","Hydra's Breath 43%","Mjollnir 38%","Satanic 34%","Aghanim's Scepter 32%","Power Treads 31%","Treads of Ermacor 11%","Spell Prism 10%","Ballista 8%"},{"Largo 50%","Legion Commander 48%","Dark Seer 47%","Marci 46%"},{"Dragon Slave, затем Fiery Soul, затем Light Strike Array","Dragon Slave, затем Light Strike Array, затем Fiery Soul","Fiery Soul, затем Dragon Slave, затем Light Strike Array"},{"Dragon Slave   1, 3, 5, 7","Fiery Soul   2, 4, 8, 9","Light Strike Array   10, 11, 13, 14","Laguna Blade   6, 12, 15"},{"Урон   Dragon Slave  245 → 565","Урон   Light Strike Array  215 → 465","Макс. эффектов   Fiery Soul  7 → 11","Длительность   Flame Cloak  8 → 11","Урон   Laguna Blade  750 → 1125"},"heroes/npc_dota_hero_lina",{"items/greater_crit","items/hydras_breath","items/mjollnir","items/satanic","items/ultimate_scepter","items/power_treads","items/treads_of_ermacor","items/dark_carnival_game_mode/dc_spell_prism","items/ballista"},{{"spellicons/lina_dragon_slave","spellicons/lina_fiery_soul","spellicons/lina_light_strike_array"},{"spellicons/lina_dragon_slave","spellicons/lina_light_strike_array","spellicons/lina_fiery_soul"},{"spellicons/lina_fiery_soul","spellicons/lina_dragon_slave","spellicons/lina_light_strike_array"}},{"spellicons/lina_dragon_slave","spellicons/lina_fiery_soul","spellicons/lina_light_strike_array","spellicons/lina_laguna_blade"},{"spellicons/lina_dragon_slave","spellicons/lina_light_strike_array","spellicons/lina_fiery_soul","spellicons/lina_flame_cloak","spellicons/lina_laguna_blade"}},{"Marci","marci","S+","47%",{"Daedalus 75%","Aghanim's Scepter 64%","Sabatons of Mordiggian 40%","Satanic 40%","Sange and Yasha 28%","Ristul's Devotion 27%","Treads of Ermacor 18%","Penta-Edged Sword 11%","Paladin Sword 10%"},{"Legion Commander 54%","Dark Seer 51%","Hoodwink 50%","Timbersaw 50%"},{"Bodyguard, затем Rebound, затем Dispose","Rebound, затем Bodyguard, затем Dispose","Bodyguard, затем Dispose, затем Rebound"},{"Bodyguard   1, 3, 5, 7","Rebound   2, 4, 8, 9","Dispose   10, 11, 13, 14","Unleash   6, 12, 15"},{"Урон   Dispose  400 → 720","Вампиризм   Bodyguard  30% → 48%","Урон по области   Rebound  300 → 620","Урон   Special Delivery  100 → 350","Урон от пульсации   Unleash  150 → 275"},"heroes/npc_dota_hero_marci",{"items/greater_crit","items/ultimate_scepter","items/berserkers_sabatons","items/satanic","items/sange_and_yasha","items/ristuls_devotion","items/treads_of_ermacor","items/penta_edged_sword","items/dark_carnival_game_mode/dc_paladin_sword"},{{"spellicons/marci_bodyguard","spellicons/marci_companion_run","spellicons/marci_grapple"},{"spellicons/marci_companion_run","spellicons/marci_bodyguard","spellicons/marci_grapple"},{"spellicons/marci_bodyguard","spellicons/marci_grapple","spellicons/marci_companion_run"}},{"spellicons/marci_bodyguard","spellicons/marci_companion_run","spellicons/marci_grapple","spellicons/marci_unleash"},{"spellicons/marci_grapple","spellicons/marci_bodyguard","spellicons/marci_companion_run","spellicons/marci_special_delivery","spellicons/marci_unleash"}},{"Mars","mars","C","34%",{"Aghanim's Scepter 74%","Ristul's Devotion 56%","Sabatons of Mordiggian 34%","Assault Cuirass 23%","Wind Waker 19%","Phase Boots 18%","Spell Prism 35%","Arcanist's Armor 21%","Treads of Ermacor 20%"},{"Legion Commander 42%","Timbersaw 37%","Windranger 37%","Dark Seer 34%"},{"God's Rebuke, затем Spear of Mars, затем Bulwark","Spear of Mars, затем God's Rebuke, затем Bulwark","God's Rebuke, затем Bulwark, затем Spear of Mars"},{"God's Rebuke   1, 3, 5, 7","Spear of Mars   2, 4, 8, 9","Bulwark   10, 11, 13, 14","Arena of Blood   6, 12, 15"},{"Максимум целей-капитанов   Spear of Mars  2 → 4","Доп. урон капитанам и боссам   God's Rebuke  200 → 325","Доп. броня   Bulwark  4 → 13","Усиление за крипа   Dauntless  1% → 3%","Урон от копий   Arena of Blood  260 → 460"},"heroes/npc_dota_hero_mars",{"items/ultimate_scepter","items/ristuls_devotion","items/berserkers_sabatons","items/assault","items/wind_waker","items/phase_boots","items/dark_carnival_game_mode/dc_spell_prism","items/force_field","items/treads_of_ermacor"},{{"spellicons/mars_gods_rebuke","spellicons/mars_spear","spellicons/mars_bulwark"},{"spellicons/mars_spear","spellicons/mars_gods_rebuke","spellicons/mars_bulwark"},{"spellicons/mars_gods_rebuke","spellicons/mars_bulwark","spellicons/mars_spear"}},{"spellicons/mars_gods_rebuke","spellicons/mars_spear","spellicons/mars_bulwark","spellicons/mars_arena_of_blood"},{"spellicons/mars_spear","spellicons/mars_gods_rebuke","spellicons/mars_bulwark","spellicons/mars_dauntless","spellicons/mars_arena_of_blood"}},{"Mirana","mirana","S","45%",{"Daedalus 53%","Hydra's Breath 48%","Mjollnir 37%","Aghanim's Scepter 33%","Satanic 30%","Power Treads 28%","Trident 25%","Treads of Ermacor 24%","Ballista 17%"},{"Legion Commander 53%","Dark Seer 50%","Hoodwink 49%","Venomancer 47%"},{"Starstorm, затем Leap, затем Sacred Arrow","Starstorm, затем Sacred Arrow, затем Leap","Sacred Arrow, затем Starstorm, затем Leap"},{"Starstorm   1, 3, 5, 7","Leap   2, 4, 8, 9","Sacred Arrow   10, 11, 13, 14","Solar Flare   6, 12, 15"},{"Урон   Starstorm  300 → 620","Макс. дополнительный урон   Sacred Arrow  180 → 500","Доп. урон   Celestial Quiver  20 → 50","Макс. зарядов   Leap  2 → 4","Макс. скорость атаки   Solar Flare  150 → 200"},"heroes/npc_dota_hero_mirana",{"items/greater_crit","items/hydras_breath","items/mjollnir","items/ultimate_scepter","items/satanic","items/power_treads","items/dark_carnival_game_mode/dc_trident","items/treads_of_ermacor","items/ballista"},{{"spellicons/mirana_starfall","spellicons/mirana_leap","spellicons/mirana_arrow"},{"spellicons/mirana_starfall","spellicons/mirana_arrow","spellicons/mirana_leap"},{"spellicons/mirana_arrow","spellicons/mirana_starfall","spellicons/mirana_leap"}},{"spellicons/mirana_starfall","spellicons/mirana_leap","spellicons/mirana_arrow","spellicons/mirana_solar_flare"},{"spellicons/mirana_starfall","spellicons/mirana_arrow","spellicons/mirana_celestial_quiver","spellicons/mirana_leap","spellicons/mirana_solar_flare"}},{"Muerta","muerta","A","42%",{"Daedalus 84%","Hydra's Breath 72%","Mjollnir 71%","Power Treads 40%","Parasma 33%","Yasha and Kaya 15%","Ballista 28%","Slippers of the Abyss 21%","Treads of Ermacor 19%"},{"Largo 50%","Legion Commander 49%","Dark Seer 49%","Marci 46%"},{"Gunslinger, затем Dead Shot, затем The Calling","Dead Shot, затем Gunslinger, затем The Calling","Gunslinger, затем The Calling, затем Dead Shot"},{"Gunslinger   1, 3, 5, 7","Dead Shot   2, 4, 8, 9","The Calling   10, 11, 13, 14","Pierce the Veil   6, 12, 15"},{"Радиус   Dead Shot  115 → 215","Урон   Spectral Blast  150 → 400","Число призраков   The Calling  4 → 7","Доп. базовый урон   Pierce the Veil  60% → 75%"},"heroes/npc_dota_hero_muerta",{"items/greater_crit","items/hydras_breath","items/mjollnir","items/power_treads","items/devastator","items/yasha_and_kaya","items/ballista","items/slippers_of_the_abyss","items/treads_of_ermacor"},{{"spellicons/muerta_gunslinger","spellicons/muerta_dead_shot","spellicons/muerta_the_calling"},{"spellicons/muerta_dead_shot","spellicons/muerta_gunslinger","spellicons/muerta_the_calling"},{"spellicons/muerta_gunslinger","spellicons/muerta_the_calling","spellicons/muerta_dead_shot"}},{"spellicons/muerta_gunslinger","spellicons/muerta_dead_shot","spellicons/muerta_the_calling","spellicons/muerta_pierce_the_veil"},{"spellicons/muerta_dead_shot","spellicons/muerta_spectral_slug","spellicons/muerta_the_calling","spellicons/muerta_pierce_the_veil"}},{"Oracle","oracle","A","41%",{"Octarine Core 63%","Guardian Greaves 42%","Wind Waker 40%","Aghanim's Scepter 38%","Aether Lens 14%","Eul's Scepter of Divinity 12%","Spell Prism 39%","Trickster Cloak 23%","Boots of Bearing 20%"},{"Sniper 38%"},{"Purifying Flames, затем Fate's Edict, затем Fortune's End","Fortune's End, затем Purifying Flames, затем Fate's Edict","Purifying Flames, затем Fortune's End, затем Fate's Edict"},{"Purifying Flames   2, 3, 5, 7","Fate's Edict   4, 8, 9, 10","Fortune's End   1, 11, 13, 14","False Promise   6, 12, 15"},{"Мин. длительность оцепенения   Fortune's End  0,75 → 2","Длительность   Fate's Edict  4,5 → 6,5","Урон   Purifying Flames  360 → 680","Урон/лечение в секунду   Rain of Destiny  30 → 50","Увеличение лечения   False Promise  100% → 150%"},"heroes/npc_dota_hero_oracle",{"items/octarine_core","items/guardian_greaves","items/wind_waker","items/ultimate_scepter","items/aether_lens","items/cyclone","items/dark_carnival_game_mode/dc_spell_prism","items/dark_carnival_game_mode/dc_trickster_cloak","items/boots_of_bearing"},{{"spellicons/oracle_purifying_flames","spellicons/oracle_fates_edict","spellicons/oracle_fortunes_end"},{"spellicons/oracle_fortunes_end","spellicons/oracle_purifying_flames","spellicons/oracle_fates_edict"},{"spellicons/oracle_purifying_flames","spellicons/oracle_fortunes_end","spellicons/oracle_fates_edict"}},{"spellicons/oracle_purifying_flames","spellicons/oracle_fates_edict","spellicons/oracle_fortunes_end","spellicons/oracle_false_promise"},{"spellicons/oracle_fortunes_end","spellicons/oracle_fates_edict","spellicons/oracle_purifying_flames","spellicons/oracle_rain_of_destiny","spellicons/oracle_false_promise"}},{"Snapfire","snapfire","A","40%",{"Daedalus 79%","Hydra's Breath 56%","Satanic 42%","Mjollnir 34%","Power Treads 31%","Desolator 23%","Watcher's Gaze 40%","Ballista 23%","Treads of Ermacor 21%"},{"Largo 47%","Legion Commander 47%","Marci 46%","Dark Seer 45%"},{"Lil' Shredder, затем Scatterblast, затем Firesnap Cookie","Scatterblast, затем Lil' Shredder, затем Firesnap Cookie","Scatterblast, затем Firesnap Cookie, затем Lil' Shredder"},{"Lil' Shredder   1, 3, 5, 7","Scatterblast   2, 4, 8, 9","Firesnap Cookie   10, 11, 13, 14","Mortimer Kisses   6, 12, 15"},{"Урон   Scatterblast  280 → 600","Урон от приземления   Firesnap Cookie  270 → 590","Базовый урон   Lil' Shredder  65 → 115","Урон в секунду от лужи   Mortimer Kisses  100 → 205"},"heroes/npc_dota_hero_snapfire",{"items/greater_crit","items/hydras_breath","items/satanic","items/mjollnir","items/power_treads","items/desolator","items/watchers_gaze","items/ballista","items/treads_of_ermacor"},{{"spellicons/snapfire_lil_shredder","spellicons/snapfire_scatterblast","spellicons/snapfire_firesnap_cookie"},{"spellicons/snapfire_scatterblast","spellicons/snapfire_lil_shredder","spellicons/snapfire_firesnap_cookie"},{"spellicons/snapfire_scatterblast","spellicons/snapfire_firesnap_cookie","spellicons/snapfire_lil_shredder"}},{"spellicons/snapfire_lil_shredder","spellicons/snapfire_scatterblast","spellicons/snapfire_firesnap_cookie","spellicons/snapfire_mortimer_kisses"},{"spellicons/snapfire_scatterblast","spellicons/snapfire_firesnap_cookie","spellicons/snapfire_lil_shredder","spellicons/snapfire_mortimer_kisses"}},{"Sniper","sniper","S","43%",{"Hydra's Breath 68%","Daedalus 67%","Mjollnir 44%","Satanic 38%","Power Treads 37%","Butterfly 33%","Treads of Ermacor 19%","Watcher's Gaze 19%","Ballista 15%"},{"Largo 50%","Legion Commander 49%","Dark Seer 48%","Marci 47%"},{"Shrapnel, затем Headshot, затем Take Aim","Shrapnel, затем Take Aim, затем Headshot","Headshot, затем Take Aim, затем Shrapnel"},{"Shrapnel   1, 3, 5, 7","Headshot   2, 4, 8, 9","Take Aim   10, 11, 13, 14","Assassinate   6, 12, 15"},{"Урон   Headshot  110 → 185","Урон   Shrapnel  75 → 160","Длительность   Take Aim  4 → 8","Урон   Assassinate  500 → 900","Урон   Concussive Grenade  200 → 450"},"heroes/npc_dota_hero_sniper",{"items/hydras_breath","items/greater_crit","items/mjollnir","items/satanic","items/power_treads","items/butterfly","items/treads_of_ermacor","items/watchers_gaze","items/ballista"},{{"spellicons/sniper_shrapnel","spellicons/sniper_headshot","spellicons/sniper_take_aim"},{"spellicons/sniper_shrapnel","spellicons/sniper_take_aim","spellicons/sniper_headshot"},{"spellicons/sniper_headshot","spellicons/sniper_take_aim","spellicons/sniper_shrapnel"}},{"spellicons/sniper_shrapnel","spellicons/sniper_headshot","spellicons/sniper_take_aim","spellicons/sniper_assassinate"},{"spellicons/sniper_headshot","spellicons/sniper_shrapnel","spellicons/sniper_take_aim","spellicons/sniper_assassinate","spellicons/sniper_concussive_grenade"}},{"Spirit Breaker","spirit_breaker","C","26%",{"Aghanim's Scepter 67%","Octarine Core 44%","Sabatons of Mordiggian 41%","Phase Boots 32%","Ristul's Devotion 28%","Wind Waker 27%","Trident 47%","Spell Prism 17%","Slippers of the Abyss 16%"},{"Legion Commander 33%","Windranger 30%","Timbersaw 29%","Snapfire 28%"},{"Charge of Darkness, затем Greater Bash, затем Bulldoze","Greater Bash, затем Charge of Darkness, затем Bulldoze","Charge of Darkness, затем Bulldoze, затем Greater Bash"},{"Charge of Darkness   2, 3, 5, 7","Greater Bash   1, 4, 8, 9","Bulldoze   10, 11, 13, 14","Nether Strike   6, 12, 15"},{"Доп. скорость при разбеге   Charge of Darkness  425 → 675","Скорость передвижения   Bulldoze  20% → 32%","Доп. урон вместо оглушения   Greater Bash  50% → 75%","Дополнительный урон   Nether Strike  350 → 650","Доп. скорость от крипов   Empowering Haste  2% → 4,5%"},"heroes/npc_dota_hero_spirit_breaker",{"items/ultimate_scepter","items/octarine_core","items/berserkers_sabatons","items/phase_boots","items/ristuls_devotion","items/wind_waker","items/dark_carnival_game_mode/dc_trident","items/dark_carnival_game_mode/dc_spell_prism","items/slippers_of_the_abyss"},{{"spellicons/spirit_breaker_charge_of_darkness","spellicons/spirit_breaker_greater_bash","spellicons/spirit_breaker_bulldoze"},{"spellicons/spirit_breaker_greater_bash","spellicons/spirit_breaker_charge_of_darkness","spellicons/spirit_breaker_bulldoze"},{"spellicons/spirit_breaker_charge_of_darkness","spellicons/spirit_breaker_bulldoze","spellicons/spirit_breaker_greater_bash"}},{"spellicons/spirit_breaker_charge_of_darkness","spellicons/spirit_breaker_greater_bash","spellicons/spirit_breaker_bulldoze","spellicons/spirit_breaker_nether_strike"},{"spellicons/spirit_breaker_charge_of_darkness","spellicons/spirit_breaker_bulldoze","spellicons/spirit_breaker_greater_bash","spellicons/spirit_breaker_nether_strike","spellicons/spirit_breaker_bull_rush"}},{"Techies","techies","S","42%",{"Octarine Core 60%","Aghanim's Scepter 44%","Guardian Greaves 29%","Wind Waker 26%","Bloodstone 23%","Shiva's Guard 18%","Spell Prism 30%","Trident 29%","Boots of Bearing 21%"},{"Legion Commander 48%","Timbersaw 45%","Hoodwink 45%","Gyrocopter 43%"},{"Sticky Bomb, затем Blast Off!, затем Reactive Tazer","Blast Off!, затем Sticky Bomb, затем Reactive Tazer","Sticky Bomb, затем Reactive Tazer, затем Blast Off!"},{"Sticky Bomb   1, 3, 5, 7","Blast Off!   2, 4, 8, 9","Reactive Tazer   10, 11, 13, 14","Proximity Mines   6, 12, 15"},{"Урон   Reactive Tazer  210 → 460","Урон   Sticky Bomb  320 → 570","Полный урон   Blast Off!  500 → 1005","Макс. зарядов   Proximity Mines  3 → 5"},"heroes/npc_dota_hero_techies",{"items/octarine_core","items/ultimate_scepter","items/guardian_greaves","items/wind_waker","items/bloodstone","items/shivas_guard","items/dark_carnival_game_mode/dc_spell_prism","items/dark_carnival_game_mode/dc_trident","items/boots_of_bearing"},{{"spellicons/techies_sticky_bomb","spellicons/techies_suicide","spellicons/techies_reactive_tazer"},{"spellicons/techies_suicide","spellicons/techies_sticky_bomb","spellicons/techies_reactive_tazer"},{"spellicons/techies_sticky_bomb","spellicons/techies_reactive_tazer","spellicons/techies_suicide"}},{"spellicons/techies_sticky_bomb","spellicons/techies_suicide","spellicons/techies_reactive_tazer","spellicons/techies_land_mines"},{"spellicons/techies_reactive_tazer","spellicons/techies_sticky_bomb","spellicons/techies_suicide","spellicons/techies_land_mines"}},{"Timbersaw","shredder","S+","45%",{"Kaya and Sange 56%","Aghanim's Scepter 50%","Guardian Greaves 49%","Shiva's Guard 45%","Octarine Core 36%","Bloodstone 33%","Giant's Ring 14%","Spell Prism 13%","Havoc Hammer 9%"},{"Largo 56%","Legion Commander 51%","Marci 50%","Venomancer 50%"},{"Whirling Death, затем Reactive Armor, затем Timber Chain","Reactive Armor, затем Whirling Death, затем Timber Chain","Whirling Death, затем Timber Chain, затем Reactive Armor"},{"Whirling Death   1, 3, 5, 7","Reactive Armor   2, 4, 8, 9","Timber Chain   10, 11, 13, 14","Chakram   6, 12, 15"},{"Урон   Whirling Death  270 → 520","Урон   Timber Chain  225 → 475","Доп. броня   Reactive Armor  0,7 → 1,15","Урон в секунду   Flamethrower  70 → 130","Моментальный урон   Chakram  275 → 475"},"heroes/npc_dota_hero_shredder",{"items/kaya_and_sange","items/ultimate_scepter","items/guardian_greaves","items/shivas_guard","items/octarine_core","items/bloodstone","items/dark_carnival_game_mode/dc_giants_ring","items/dark_carnival_game_mode/dc_spell_prism","items/havoc_hammer"},{{"spellicons/shredder_whirling_death","spellicons/shredder_reactive_armor","spellicons/shredder_timber_chain"},{"spellicons/shredder_reactive_armor","spellicons/shredder_whirling_death","spellicons/shredder_timber_chain"},{"spellicons/shredder_whirling_death","spellicons/shredder_timber_chain","spellicons/shredder_reactive_armor"}},{"spellicons/shredder_whirling_death","spellicons/shredder_reactive_armor","spellicons/shredder_timber_chain","spellicons/shredder_chakram"},{"spellicons/shredder_whirling_death","spellicons/shredder_timber_chain","spellicons/shredder_reactive_armor","spellicons/shredder_flamethrower","spellicons/shredder_chakram"}},{"Troll Warlord","troll_warlord","B","39%",{"Daedalus 56%","Satanic 46%","Aghanim's Scepter 38%","Butterfly 32%","Mjollnir 27%","Sange and Yasha 27%","Watcher's Gaze 18%","Treads of Ermacor 17%","Spell Prism 12%"},{"Legion Commander 46%","Largo 45%","Marci 44%","Dark Seer 43%"},{"Whirling Axes (Ranged), затем Fervor, затем Berserker's Rage","Whirling Axes (Ranged), затем Berserker's Rage, затем Fervor","Fervor, затем Whirling Axes (Ranged), затем Berserker's Rage"},{"Whirling Axes (Ranged)   1, 3, 5, 7","Fervor   2, 4, 8, 9","Berserker's Rage   10, 11, 13, 14","Battle Trance   6, 12, 15"},{"Урон   Whirling Axes (дальний бой)  120 → 370","Урон   Whirling Axes (ближний бой)  210 → 460","Макс. число эффектов   Fervor  10 → 12","Доп. скорость передвижения   Berserker's Rage  30 → 50","Перезарядка   Battle Trance  70 → 56"},"heroes/npc_dota_hero_troll_warlord",{"items/greater_crit","items/satanic","items/ultimate_scepter","items/butterfly","items/mjollnir","items/sange_and_yasha","items/watchers_gaze","items/treads_of_ermacor","items/dark_carnival_game_mode/dc_spell_prism"},{{"spellicons/troll_warlord_whirling_axes_ranged","spellicons/troll_warlord_fervor","spellicons/troll_warlord_berserkers_rage"},{"spellicons/troll_warlord_whirling_axes_ranged","spellicons/troll_warlord_berserkers_rage","spellicons/troll_warlord_fervor"},{"spellicons/troll_warlord_fervor","spellicons/troll_warlord_whirling_axes_ranged","spellicons/troll_warlord_berserkers_rage"}},{"spellicons/troll_warlord_whirling_axes_ranged","spellicons/troll_warlord_fervor","spellicons/troll_warlord_berserkers_rage","spellicons/troll_warlord_battle_trance"},{"spellicons/troll_warlord_whirling_axes_ranged","spellicons/troll_warlord_whirling_axes_melee","spellicons/troll_warlord_fervor","spellicons/troll_warlord_berserkers_rage","spellicons/troll_warlord_battle_trance"}},{"Ursa","ursa","C","31%",{"Daedalus 60%","Satanic 46%","Battle Fury 32%","Aghanim's Scepter 30%","Sabatons of Mordiggian 23%","Sange and Yasha 23%","Watcher's Gaze 24%","Treads of Ermacor 23%","Slippers of the Abyss 17%"},{"Legion Commander 39%","Timbersaw 34%","Windranger 34%","Hoodwink 31%"},{"Fury Swipes, затем Overpower, затем Earthshock","Earthshock, затем Fury Swipes, затем Overpower","Overpower, затем Fury Swipes, затем Earthshock"},{"Fury Swipes   1, 3, 5, 7","Overpower   2, 4, 8, 9","Earthshock   10, 11, 13, 14","Enrage   6, 12, 15"},{"Дальность прыжка   Earthshock  250 → 420","Максимум эффектов   Fury Swipes  9 → 13","Атак   Overpower  6 → 8","Длительность   Enrage  5 → 6,5"},"heroes/npc_dota_hero_ursa",{"items/greater_crit","items/satanic","items/bfury","items/ultimate_scepter","items/berserkers_sabatons","items/sange_and_yasha","items/watchers_gaze","items/treads_of_ermacor","items/slippers_of_the_abyss"},{{"spellicons/ursa_fury_swipes","spellicons/ursa_overpower","spellicons/ursa_earthshock"},{"spellicons/ursa_earthshock","spellicons/ursa_fury_swipes","spellicons/ursa_overpower"},{"spellicons/ursa_overpower","spellicons/ursa_fury_swipes","spellicons/ursa_earthshock"}},{"spellicons/ursa_fury_swipes","spellicons/ursa_overpower","spellicons/ursa_earthshock","spellicons/ursa_enrage"},{"spellicons/ursa_earthshock","spellicons/ursa_fury_swipes","spellicons/ursa_overpower","spellicons/ursa_enrage"}},{"Venomancer","venomancer","S+","45%",{"Aghanim's Scepter 56%","Octarine Core 51%","Guardian Greaves 25%","Bloodstone 24%","Shiva's Guard 20%","Hydra's Breath 19%","Boots of Bearing 28%","Trident 24%","Spell Prism 18%"},{"Legion Commander 51%","Dark Seer 50%","Marci 50%","Timbersaw 50%"},{"Plague Ward, затем Venomous Gale, затем Snakekiss","Plague Ward, затем Snakekiss, затем Venomous Gale","Snakekiss, затем Venomous Gale, затем Plague Ward"},{"Plague Ward   1, 3, 5, 7","Venomous Gale   2, 4, 8, 9","Snakekiss   10, 11, 13, 14","Noxious Plague   6, 12, 15"},{"Длительность   Snakekiss  7 → 10","Урон от попадания   Venomous Gale  100 → 290","Урон тотема   Plague Ward  80 → 150","Начальный урон   Noxious Plague  250 → 475"},"heroes/npc_dota_hero_venomancer",{"items/ultimate_scepter","items/octarine_core","items/guardian_greaves","items/bloodstone","items/shivas_guard","items/hydras_breath","items/boots_of_bearing","items/dark_carnival_game_mode/dc_trident","items/dark_carnival_game_mode/dc_spell_prism"},{{"spellicons/venomancer_plague_ward","spellicons/venomancer_venomous_gale","spellicons/venomancer_snakebite"},{"spellicons/venomancer_plague_ward","spellicons/venomancer_snakebite","spellicons/venomancer_venomous_gale"},{"spellicons/venomancer_snakebite","spellicons/venomancer_venomous_gale","spellicons/venomancer_plague_ward"}},{"spellicons/venomancer_plague_ward","spellicons/venomancer_venomous_gale","spellicons/venomancer_snakebite","spellicons/venomancer_noxious_plague"},{"spellicons/venomancer_snakebite","spellicons/venomancer_venomous_gale","spellicons/venomancer_plague_ward","spellicons/venomancer_noxious_plague"}},{"Void Spirit","void_spirit","S","42%",{"Aghanim's Scepter 56%","Octarine Core 47%","Daedalus 42%","Power Treads 30%","Parasma 23%","Phase Boots 15%","Trident 54%","Treads of Ermacor 25%","Spell Prism 22%"},{"Legion Commander 49%","Dark Seer 47%","Hoodwink 46%","Venomancer 45%"},{"Resonant Pulse, затем Aether Remnant, затем Dissimilate","Resonant Pulse, затем Dissimilate, затем Aether Remnant","Aether Remnant, затем Resonant Pulse, затем Dissimilate"},{"Resonant Pulse   1, 3, 5, 7","Aether Remnant   2, 4, 8, 9","Dissimilate   10, 11, 13, 14","Astral Step   6, 12, 15"},{"Длительность притягивания   Aether Remnant  1,6 → 2,8","Базовое здоровье барьера   Resonant Pulse  100 → 300","Доп. урон за единицу атрибута   Intrinsic Edge  15% → 25%","Доп. действенность предметов   Astral Step  25% → 50%"},"heroes/npc_dota_hero_void_spirit",{"items/ultimate_scepter","items/octarine_core","items/greater_crit","items/power_treads","items/devastator","items/phase_boots","items/dark_carnival_game_mode/dc_trident","items/treads_of_ermacor","items/dark_carnival_game_mode/dc_spell_prism"},{{"spellicons/void_spirit_resonant_pulse","spellicons/void_spirit_aether_remnant","spellicons/void_spirit_dissimilate"},{"spellicons/void_spirit_resonant_pulse","spellicons/void_spirit_dissimilate","spellicons/void_spirit_aether_remnant"},{"spellicons/void_spirit_aether_remnant","spellicons/void_spirit_resonant_pulse","spellicons/void_spirit_dissimilate"}},{"spellicons/void_spirit_resonant_pulse","spellicons/void_spirit_aether_remnant","spellicons/void_spirit_dissimilate","spellicons/void_spirit_astral_step"},{"spellicons/void_spirit_aether_remnant","spellicons/void_spirit_resonant_pulse","spellicons/void_spirit_intrinsic_edge","spellicons/void_spirit_astral_step"}},{"Windranger","windrunner","B","37%",{"Daedalus 79%","Hydra's Breath 59%","Power Treads 51%","Mjollnir 44%","Satanic 41%","Desolator 18%","Treads of Ermacor 26%","Watcher's Gaze 25%","Ballista 24%"},{"Legion Commander 45%","Dark Seer 40%","Timbersaw 40%","Void Spirit 38%"},{"Powershot, затем Windrun, затем Shackleshot","Windrun, затем Powershot, затем Shackleshot","Powershot, затем Shackleshot, затем Windrun"},{"Powershot   1, 3, 5, 7","Windrun   2, 4, 8, 9","Shackleshot   10, 11, 13, 14","Focus Fire   6, 12, 15"},{"Урон   Shackleshot  225 → 475","Длит. замедления   Powershot  3 → 6,5","Доп. скорость передвижения   Windrun  50% → 75%","Длительность   Focus Fire  16 → 21","Длительность   Tailwind  2,5 → 3,75"},"heroes/npc_dota_hero_windrunner",{"items/greater_crit","items/hydras_breath","items/power_treads","items/mjollnir","items/satanic","items/desolator","items/treads_of_ermacor","items/watchers_gaze","items/ballista"},{{"spellicons/windrunner_powershot","spellicons/windrunner_windrun","spellicons/windrunner_shackleshot"},{"spellicons/windrunner_windrun","spellicons/windrunner_powershot","spellicons/windrunner_shackleshot"},{"spellicons/windrunner_powershot","spellicons/windrunner_shackleshot","spellicons/windrunner_windrun"}},{"spellicons/windrunner_powershot","spellicons/windrunner_windrun","spellicons/windrunner_shackleshot","spellicons/windrunner_focusfire"},{"spellicons/windrunner_shackleshot","spellicons/windrunner_powershot","spellicons/windrunner_windrun","spellicons/windrunner_focusfire","spellicons/windrunner_tailwind"}}}
local recipes={{"Watcher's Gaze","Урон",{"1 500","5 975"},{"Desolator","Helm of Iron Will"},{"+80 к урону","+8 к броне","+8 к восстановлению здоровья","Перезарядка 45 сек.","Мана 75"},"items/watchers_gaze",{"items/desolator","items/helm_of_iron_will"}},{"Paladin Sword","Урон",{"1 000","4 950"},{"Sange","Vampire Fangs","Morbid Mask","Voodoo Mask"},{"+45 к урону","+20 к силе","+30% к сопротивлению замедлениям","+15% к пополнению здоровья","+20% к вампиризму","+10% к вампиризму заклинаниями"},"items/dark_carnival_game_mode/dc_paladin_sword",{"items/sange","items/vampire_fangs","items/lifesteal","items/voodoo_mask"}},{"Prince's Knife","Урон",{"750","4 700"},{"Falcon Blade","Mage Slayer"},{"+200 к здоровью","+18% к сопротивлению магии","+5,5 к восстановлению здоровья","+4,3 к восстановлению маны","+26 к урону","Перезарядка 10 сек."},"items/princes_knife",{"items/falcon_blade","items/mage_slayer"}},{"Vindicator's Axe","Урон",{"250","6 250"},{"Mask of Madness","Demon Edge","Yasha"},{"+60 к урону","+30 к скорости атаки","+22% к вампиризму","+20 к ловкости","+9% к скорости передвижения","Перезарядка 16 сек.","Мана 25"},"items/vindicators_axe",{"items/mask_of_madness","items/demon_edge","items/yasha"}},{"Ballista","Урон",{"1 800","6 500"},{"Enchanted Quiver","Dragon Lance","Broadsword","Staff of Wizardry"},{"+15 к урону","+15 к ловкости","+10 к силе","+10 к интеллекту","+400 к дальности атаки (в дальнем бою)","Перезарядка 4 сек."},"items/ballista",{"items/dark_carnival_game_mode/dc_enchanted_quiver","items/dragon_lance","items/broadsword","items/staff_of_wizardry"}},{"Penta-Edged Sword","Урон",{"1 500","6 500"},{"Broom Handle","Broadsword","Sacred Relic","Ring of Protection","Quelling Blade"},{"+87 к урону","+7 к броне","+100 к дальности атаки (в ближнем бою)","Перезарядка 5 сек."},"items/penta_edged_sword",{"items/broom_handle","items/broadsword","items/relic","items/ring_of_protection","items/quelling_blade"}},{"Khanda","Урон",{"4 600"},{"Phylactery","Crystalys"},{"+6 ко всем атрибутам","+5,5 к восстановлению здоровья","+2,25 к восстановлению маны","+32 к урону","Перезарядка 8 сек."},"items/angels_demise",{"items/phylactery","items/lesser_crit"}},{"Giant's Ring","Выживание",{"1 200","5 700"},{"Ring of Health","Reaver","Ogre Axe"},{"+40 к силе","+5 к восстановлению здоровья"},"items/dark_carnival_game_mode/dc_giants_ring",{"items/ring_of_health","items/reaver","items/ogre_axe"}},{"Vermillion Robe","Выживание",{"1 000","9 425"},{"Radiance","Crimson Guard"},{"+300 к здоровью","+10 к восстановлению здоровья","+6 к броне","+60 к урону","+25% к уклонению","Перезарядка 30 сек.","Мана 75"},"items/dark_carnival_game_mode/vermillion_robe",{"items/radiance","items/crimson_guard"}},{"Minotaur Horn","Выживание",{"3 925"},{"Sange","Vanguard","Wind Lace"},{"+20 к силе","+25% к сопротивлению замедлениям","+350 к здоровью","+6 к восстановлению здоровья","+25 к скорости передвижения","Перезарядка 16 сек."},"items/minotaur_horn",{"items/sange","items/vanguard","items/wind_lace"}},{"Arcanist's Armor","Выживание",{"1 500","8 250"},{"Consecrated Wraps","Pipe of Insight","Buckler"},{"+250 к здоровью","+5 ко всем атрибутам","+5 к броне","+15 к восстановлению здоровья","+30% к сопротивлению магии","Перезарядка 50 сек.","Мана 150"},"items/force_field",{"items/consecrated_wraps","items/pipe","items/buckler"}},{"Trickster Cloak","Выживание",{"1 200","5 925"},{"Solar Crest","Glimmer Cape"},{"+10 к броне","+35 к скорости передвижения","+25% к сопротивлению магии","+225 к здоровью","+225 к мане","Перезарядка 16 сек.","Мана 150"},"items/dark_carnival_game_mode/dc_trickster_cloak",{"items/solar_crest","items/glimmer_cape"}},{"Elven Tunic","Выживание",{"500","5 500"},{"Pelt of the Old Wolf","Hyperstone","Talisman of Evasion","Wind Lace","Ring of Protection","Talisman of Evasion"},{"+6 к броне","+30 к скорости передвижения","+30% к уклонению","+60 к скорости атаки"},"items/dark_carnival_game_mode/dc_elven_tunic",{"items/pelt_of_the_old_wolf","items/hyperstone","items/talisman_of_evasion","items/wind_lace","items/ring_of_protection","items/talisman_of_evasion"}},{"Spell Prism","Магия",{"600","5 400"},{"Quickening Charm","Ultimate Orb","Perseverance"},{"+15 ко всем атрибутам","+20% к уменьшению перезарядок заклинаний","+8 к восстановлению здоровья","+4 к восстановлению маны"},"items/dark_carnival_game_mode/dc_spell_prism",{"items/dark_carnival_game_mode/dc_quickening_charm","items/ultimate_orb","items/pers"}},{"Wand of the Brine","Магия",{"600","5 500"},{"Mystic Staff","Kaya"},{"+50 к интеллекту","+10% к урону от заклинаний","+20% к усилению восстановления маны","Перезарядка 20 сек.","Мана 150"},"items/wand_of_the_brine",{"items/mystic_staff","items/kaya"}},{"Devil's Will","Магия",{"1 100","8 500"},{"Dagon"},{"+11 ко всем атрибутам","+250 к здоровью","+475 к мане","+210 к дальности заклинаний","Перезарядка 12 сек.","Мана 220"},"items/dark_carnival_game_mode/devils_will",{"items/dagon_5"}},{"Book of the Dead","Магия",{"1 250","6 450"},{"Necronomicon"},{"+35 к силе","+45 к интеллекту","Перезарядка 30 сек.","Мана 150"},"items/demonicon",{"items/necronomicon_3"}},{"Havoc Hammer","Магия",{"5 300"},{"Reaver","Chasm Stone","Mithril Hammer"},{"+35 к урону","+35 к силе","+60 к радиусу заклинаний","Перезарядка 10 сек."},"items/havoc_hammer",{"items/reaver","items/chasm_stone","items/mithril_hammer"}},{"Timeless Relic","Магия",{"1 000","4 650"},{"Fairy's Trinket","Mystic Staff","Fluffy Hat","Mantle of Intelligence"},{"+225 к здоровью","+35 к интеллекту","+15% к урону от заклинаний","+15% к длительности отрицательных эффектов","+5% к уменьшению расхода маны"},"items/dark_carnival_game_mode/dc_timeless_relic",{"items/dark_carnival_game_mode/dc_fairy_trinket","items/mystic_staff","items/fluffy_hat","items/mantle"}},{"Telescope","Магия",{"5 675"},{"Keen Optic","Aether Lens","Ultimate Orb","Sage's Mask","Mantle of Intelligence"},{"+325 к мане","+4 к восстановлению маны","+20 к интеллекту","+15 к ловкости","+15 к силе","+150 к дальности заклинаний","Доп. дальность атаки (в дальнем бою) 150","Доп. дальность заклинаний от ауры 150"},"items/spy_gadget",{"items/keen_optic","items/aether_lens","items/ultimate_orb","items/sobi_mask","items/mantle"}},{"Slippers of the Abyss","Скорость",{"1 150","5 800"},{"Phase Boots","Mask of Madness","Talisman of Evasion"},{"+65 к скорости передвижения","+50 к урону (ближний бой)","+25 к урону (дальний бой)","+6 к броне","+25% к вампиризму","+20% к уклонению","Перезарядка 8 сек.","Мана 20"},"items/slippers_of_the_abyss",{"items/phase_boots","items/mask_of_madness","items/talisman_of_evasion"}},{"Force Boots","Скорость",{"4 800"},{"Boots of Speed","Force Staff","Aether Lens"},{"+115 к скорости передвижения","+30 к восстановлению здоровья","+175 к здоровью","+10 к интеллекту","+300 к мане","+2,5 к восстановлению маны","Перезарядка 8 сек.","Мана 75"},"items/force_boots",{"items/boots","items/force_staff","items/aether_lens"}},{"Trident","Атрибуты",{"1 000","7 000"},{"Kaya","Sange","Yasha","Kaya and Sange","Yasha","Sange and Yasha","Kaya","Yasha and Kaya","Sange"},{"+30 к силе","+30 к ловкости","+30 к интеллекту","+30 к урону","+30% к сопротивлению эффектам","+30% к сопротивлению замедлениям","+30% к пополнению здоровья","+30 к скорости атаки","+15% к скорости передвижения","+15% к урону от заклинаний","+30% к усилению восстановления маны","+30% к скорости применения заклинаний"},"items/dark_carnival_game_mode/dc_trident",{"items/kaya","items/sange","items/yasha","items/kaya_and_sange","items/yasha","items/sange_and_yasha","items/kaya","items/yasha_and_kaya","items/sange"}},{"Apex","Атрибуты",{"3 000","7 800"},{"Vambrace","Reaver","Vambrace","Mystic Staff","Vambrace","Eaglesong","Bracer","Bracer"},{"+15 к выбранному атрибуту","+10 ко всем атрибутам"},"items/apex",{"items/vambrace","items/reaver","items/vambrace","items/mystic_staff","items/vambrace","items/eagle","items/bracer","items/bracer"}},{"Treads of Ermacor","Атрибуты",{"2 000","5 400"},{"Power Treads","Vambrace","Bracer","Bracer"},{"+70 к скорости передвижения","+30 к скорости атаки","+12 ко всем атрибутам","+30 к выбранному атрибуту"},"items/treads_of_ermacor",{"items/power_treads","items/vambrace","items/bracer","items/bracer"}},{"Quickening Charm","Атрибуты",{"600","2 000"},{"Perseverance"},{"+12% к уменьшению перезарядок заклинаний","+7,5 к восстановлению здоровья","+2,75 к восстановлению маны"},"items/dark_carnival_game_mode/dc_quickening_charm",{"items/pers"}},{"Fairy's Trinket","Атрибуты",{"460","850"},{"Fluffy Hat","Mantle of Intelligence"},{"+175 к здоровью","+5 к интеллекту","+5% к урону от заклинаний","+5% к уменьшению расхода маны"},"items/dark_carnival_game_mode/dc_fairy_trinket",{"items/fluffy_hat","items/mantle"}},{"Pelt of the Old Wolf","Атрибуты",{"1 700"},{"Wind Lace","Ring of Protection","Talisman of Evasion"},{"+4 к броне","+25 к скорости передвижения","+16% к уклонению"},"items/pelt_of_the_old_wolf",{"items/wind_lace","items/ring_of_protection","items/talisman_of_evasion"}},{"Broom Handle","Атрибуты",{"325","600"},{"Ring of Protection","Quelling Blade"},{"+50 к дальности атаки (в ближнем бою)","+10 к урону","+4 к броне"},"items/broom_handle",{"items/ring_of_protection","items/quelling_blade"}},{"Vampire Fangs","Атрибуты",{"300","1 850"},{"Morbid Mask","Voodoo Mask"},{"+16% к вампиризму","+12% к вампиризму заклинаниями"},"items/vampire_fangs",{"items/lifesteal","items/voodoo_mask"}},{"Enchanted Quiver","Атрибуты",{"700","2 700"},{"Broadsword","Staff of Wizardry"},{"+16 к урону","+12 к интеллекту","+85 к дальности атаки (в дальнем бою)","Перезарядка 4 сек."},"items/dark_carnival_game_mode/dc_enchanted_quiver",{"items/broadsword","items/staff_of_wizardry"}},{"Vambrace","Атрибуты",{"990","2 000"},{"Bracer","Bracer","Null Talisman","Null Talisman","Wraith Band","Wraith Band"},{"+15 к выбранному атрибуту","+10 ко всем атрибутам"},"items/vambrace",{"items/bracer","items/bracer","items/null_talisman","items/null_talisman","items/wraith_band","items/wraith_band"}},{"Keen Optic","Атрибуты",{"200","600"},{"Sage's Mask","Mantle of Intelligence"},{"+1,4 к восстановлению маны","+5 к интеллекту","+85 к дальности заклинаний"},"items/keen_optic",{"items/sobi_mask","items/mantle"}}}
local teams={{"58%","Sniper","Gyrocopter","Legion Commander","Hoodwink"},{"58%","Kunkka","Sniper","Legion Commander","Hoodwink"},{"57%","Sniper","Timbersaw","Legion Commander","Hoodwink"},{"57%","Sniper","Dark Seer","Gyrocopter","Legion Commander"},{"56%","Sniper","Gyrocopter","Timbersaw","Legion Commander"},{"56%","Sniper","Venomancer","Gyrocopter","Legion Commander"},{"56%","Kunkka","Sniper","Gyrocopter","Legion Commander"},{"56%","Kunkka","Gyrocopter","Legion Commander","Hoodwink"},{"55%","Kunkka","Sniper","Legion Commander","Muerta"},{"55%","Lina","Dark Seer","Gyrocopter","Legion Commander"},{"55%","Lina","Sniper","Dark Seer","Legion Commander"},{"55%","Lina","Sniper","Legion Commander","Hoodwink"}}
local book={
["items/abyssal_blade"]={"Abyssal Blade", "items/abyssal_blade", 6150, 1275, {{"items/basher", "items/dragon_lance"}}},
["items/basher"]={"Skull Basher", "items/basher", 2875, 825, {{"items/mithril_hammer", "items/belt_of_strength"}}},
["items/aeon_disk"]={"Aeon Disk", "items/aeon_disk", 3000, 1200, {{"items/vitality_booster", "items/energy_booster"}}},
["items/ultimate_scepter_2"]={"Aghanim's Blessing", "items/ultimate_scepter_2", 5800, 1600, {{"items/ultimate_scepter"}}},
["items/aghanims_shard"]={"Aghanim's Shard", "items/aghanims_shard", 1400, 0, {}},
["items/arcane_blink"]={"Arcane Blink", "items/arcane_blink", 6800, 1750, {{"items/blink", "items/mystic_staff"}}},
["items/blink"]={"Blink Dagger", "items/blink", 2250, 0, {}},
["items/black_king_bar"]={"Black King Bar", "items/black_king_bar", 4050, 1450, {{"items/mithril_hammer", "items/ogre_axe"}}},
["items/blade_mail"]={"Blade Mail", "items/blade_mail", 2350, 400, {{"items/broadsword", "items/splintmail"}}},
["items/bloodslinger"]={"Bloodslinger", "items/bloodslinger", 925, 420, {{"items/sobi_mask", "items/mantle", "items/mantle", "items/blood_grenade"}}},
["items/blood_grenade"]={"Blood Grenade", "items/blood_grenade", 50, 0, {}},
["items/bloodthorn"]={"Bloodthorn", "items/bloodthorn", 6250, 1350, {{"items/orchid", "items/oblivion_staff"}}},
["items/orchid"]={"Orchid Malevolence", "items/orchid", 3275, 300, {{"items/oblivion_staff", "items/claymore"}}},
["items/travel_boots"]={"Boots of Travel", "items/travel_boots", 2500, 2000, {{"items/boots"}}},
["items/travel_boots_2"]={"Boots of Travel 2", "items/travel_boots_2", 4500, 0, {{"items/travel_boots", "items/recipe_travel_boots"}}},
["items/recipe_travel_boots"]={"Boots of Travel Recipe", "items/recipe", 2000, 0, {}},
["items/caduceus"]={"Caduceus", "items/caduceus", 5400, 600, {{"items/force_staff", "items/phylactery"}}},
["items/crellas_crozier"]={"Crella's Crozier", "items/crellas_crozier", 4800, 300, {{"items/ghost", "items/soul_booster"}}},
["items/ghost"]={"Ghost Scepter", "items/ghost", 1500, 0, {}},
["items/diffusal_blade"]={"Diffusal Blade", "items/diffusal_blade", 2500, 1050, {{"items/blade_of_alacrity", "items/robe"}}},
["items/disperser"]={"Disperser", "items/disperser", 6100, 800, {{"items/diffusal_blade", "items/eagle"}}},
["items/rapier"]={"Divine Rapier", "items/rapier", 5600, 0, {{"items/relic", "items/demon_edge"}}},
["items/essence_distiller"]={"Essence Distiller", "items/essence_distiller", 1775, 150, {{"items/urn_of_shadows", "items/chainmail", "items/wizard_hat"}}},
["items/urn_of_shadows"]={"Urn of Shadows", "items/urn_of_shadows", 875, 370, {{"items/sobi_mask", "items/ring_of_protection", "items/circlet"}}},
["items/eternal_shroud"]={"Eternal Shroud", "items/eternal_shroud", 3900, 900, {{"items/cloak", "items/ogre_axe", "items/vitality_booster"}}},
["items/ethereal_blade"]={"Ethereal Blade", "items/ethereal_blade", 5200, 900, {{"items/ultimate_orb", "items/ghost"}}},
["items/skadi"]={"Eye of Skadi", "items/skadi", 5900, 0, {{"items/ultimate_orb", "items/ultimate_orb", "items/orb_of_frost"}}},
["items/orb_of_frost"]={"Orb of Frost", "items/orb_of_frost", 300, 0, {}},
["items/gungir"]={"Gleipnir", "items/gungir", 4650, 300, {{"items/rod_of_atos", "items/point_booster", "items/chasm_stone"}}},
["items/rod_of_atos"]={"Rod of Atos", "items/rod_of_atos", 2250, 250, {{"items/staff_of_wizardry", "items/vitality_booster"}}},
["items/hand_of_midas"]={"Hand of Midas", "items/hand_of_midas", 2200, 1750, {{"items/gloves"}}},
["items/harpoon"]={"Harpoon", "items/harpoon", 4700, 0, {{"items/echo_sabre", "items/dragon_lance"}}},
["items/heart"]={"Heart of Tarrasque", "items/heart", 5300, 800, {{"items/reaver", "items/ring_of_tarrasque"}}},
["items/heavens_halberd"]={"Heaven's Halberd", "items/heavens_halberd", 2400, 425, {{"items/ogre_axe", "items/helm_of_iron_will"}}},
["items/helm_of_the_dominator"]={"Helm of the Dominator", "items/helm_of_the_dominator", 2550, 1125, {{"items/helm_of_iron_will", "items/crown"}}},
["items/helm_of_the_overlord"]={"Helm of the Overlord", "items/helm_of_the_overlord", 5650, 300, {{"items/helm_of_the_dominator", "items/ultimate_orb"}}},
["items/holy_locket"]={"Holy Locket", "items/holy_locket", 2250, 1340, {{"items/magic_wand", "items/crown"}}},
["items/magic_wand"]={"Magic Wand", "items/magic_wand", 460, 150, {{"items/magic_stick", "items/branches", "items/branches"}}},
["items/magic_stick"]={"Magic Stick", "items/magic_stick", 200, 0, {}},
["items/branches"]={"Iron Branch", "items/branches", 55, 0, {}},
["items/hurricane_pike"]={"Hurricane Pike", "items/hurricane_pike", 4550, 350, {{"items/force_staff", "items/dragon_lance"}}},
["items/sphere"]={"Linken's Sphere", "items/sphere", 4800, 600, {{"items/pers", "items/ultimate_orb"}}},
["items/lotus_orb"]={"Lotus Orb", "items/lotus_orb", 3850, 250, {{"items/pers", "items/platemail", "items/energy_booster"}}},
["items/manta"]={"Manta Style", "items/manta", 4550, 1550, {{"items/yasha", "items/diadem"}}},
["items/meteor_hammer"]={"Meteor Hammer", "items/meteor_hammer", 2750, 300, {{"items/kaya", "items/crown"}}},
["items/monkey_king_bar"]={"Monkey King Bar", "items/monkey_king_bar", 5000, 900, {{"items/demon_edge", "items/blitz_knuckles", "items/quarterstaff"}}},
["items/moon_shard"]={"Moon Shard", "items/moon_shard", 4000, 0, {{"items/hyperstone", "items/hyperstone"}}},
["items/nullifier"]={"Nullifier", "items/nullifier", 4350, 0, {{"items/relic", "items/splintmail"}}},
["items/ward_dispenser"]={"Observer and Sentry Wards", "items/ward_dispenser", 50, 0, {{"items/ward_sentry", "items/ward_observer"}}},
["items/ward_sentry"]={"Sentry Ward", "items/ward_sentry", 50, 0, {}},
["items/ward_observer"]={"Observer Ward", "items/ward_observer", 0, 0, {}},
["items/orb_of_corrosion"]={"Orb of Corrosion", "items/orb_of_corrosion", 880, 0, {{"items/orb_of_frost", "items/blight_stone", "items/slippers", "items/slippers"}}},
["items/overwhelming_blink"]={"Overwhelming Blink", "items/overwhelming_blink", 6800, 1750, {{"items/blink", "items/reaver"}}},
["items/refresher"]={"Refresher Orb", "items/refresher", 5000, 1600, {{"items/ring_of_tarrasque", "items/tiara_of_selemene"}}},
["items/sheepstick"]={"Scythe of Vyse", "items/sheepstick", 5200, 700, {{"items/mystic_staff", "items/tiara_of_selemene"}}},
["items/invis_sword"]={"Shadow Blade", "items/invis_sword", 3250, 0, {{"items/claymore", "items/blitz_knuckles", "items/shadow_amulet"}}},
["items/silver_edge"]={"Silver Edge", "items/silver_edge", 5700, 250, {{"items/invis_sword", "items/demon_edge"}}},
["items/skypiercer"]={"Skypiercer", "items/skypiercer", 6000, 300, {{"items/heavens_halberd", "items/sange", "items/talisman_of_evasion"}}},
["items/soul_ring"]={"Soul Ring", "items/soul_ring", 805, 350, {{"items/ring_of_protection", "items/gauntlets", "items/gauntlets"}}},
["items/spirit_vessel"]={"Spirit Vessel", "items/spirit_vessel", 2725, 850, {{"items/urn_of_shadows", "items/diadem"}}},
["items/starforge"]={"Starforge", "items/starforge", 6000, 450, {{"items/meteor_hammer", "items/ultimate_orb"}}},
["items/swift_blink"]={"Swift Blink", "items/swift_blink", 6800, 1750, {{"items/blink", "items/eagle"}}},
["items/wraith_pact"]={"Wraith Pact", "items/wraith_pact", 3800, 400, {{"items/vladmir", "items/point_booster"}}},
["items/watchers_gaze"]={"Watcher's Gaze","items/watchers_gaze",5975,1500,{{"items/desolator","items/helm_of_iron_will"}}},
["items/dark_carnival_game_mode/dc_paladin_sword"]={"Paladin Sword","items/dark_carnival_game_mode/dc_paladin_sword",4950,1000,{{"items/sange","items/vampire_fangs"}}},
["items/princes_knife"]={"Prince's Knife","items/princes_knife",4700,750,{{"items/falcon_blade","items/mage_slayer"}}},
["items/vindicators_axe"]={"Vindicator's Axe","items/vindicators_axe",6250,250,{{"items/mask_of_madness","items/demon_edge","items/yasha"}}},
["items/ballista"]={"Ballista","items/ballista",6500,1800,{{"items/dark_carnival_game_mode/dc_enchanted_quiver","items/dragon_lance"}}},
["items/penta_edged_sword"]={"Penta-Edged Sword","items/penta_edged_sword",6500,1500,{{"items/broom_handle","items/broadsword","items/relic"}}},
["items/angels_demise"]={"Khanda","items/angels_demise",4600,0,{{"items/phylactery","items/lesser_crit"}}},
["items/dark_carnival_game_mode/dc_giants_ring"]={"Giant's Ring","items/dark_carnival_game_mode/dc_giants_ring",5700,1200,{{"items/ring_of_health","items/reaver","items/ogre_axe"}}},
["items/dark_carnival_game_mode/vermillion_robe"]={"Vermillion Robe","items/dark_carnival_game_mode/vermillion_robe",9425,1000,{{"items/radiance","items/crimson_guard"}}},
["items/minotaur_horn"]={"Minotaur Horn","items/minotaur_horn",3925,0,{{"items/sange","items/vanguard","items/wind_lace"}}},
["items/force_field"]={"Arcanist's Armor","items/force_field",8250,1500,{{"items/consecrated_wraps","items/pipe","items/buckler"}}},
["items/dark_carnival_game_mode/dc_trickster_cloak"]={"Trickster Cloak","items/dark_carnival_game_mode/dc_trickster_cloak",5925,1200,{{"items/solar_crest","items/glimmer_cape"}}},
["items/dark_carnival_game_mode/dc_elven_tunic"]={"Elven Tunic","items/dark_carnival_game_mode/dc_elven_tunic",5500,500,{{"items/pelt_of_the_old_wolf","items/hyperstone","items/talisman_of_evasion"}}},
["items/dark_carnival_game_mode/dc_spell_prism"]={"Spell Prism","items/dark_carnival_game_mode/dc_spell_prism",5400,600,{{"items/dark_carnival_game_mode/dc_quickening_charm","items/ultimate_orb"}}},
["items/wand_of_the_brine"]={"Wand of the Brine","items/wand_of_the_brine",5500,600,{{"items/mystic_staff","items/kaya"}}},
["items/dark_carnival_game_mode/devils_will"]={"Devil's Will","items/dark_carnival_game_mode/devils_will",8500,1100,{{"items/dagon_5"}}},
["items/demonicon"]={"Book of the Dead","items/demonicon",6450,1250,{{"items/necronomicon_3"}}},
["items/havoc_hammer"]={"Havoc Hammer","items/havoc_hammer",5300,0,{{"items/reaver","items/chasm_stone","items/mithril_hammer"}}},
["items/dark_carnival_game_mode/dc_timeless_relic"]={"Timeless Relic","items/dark_carnival_game_mode/dc_timeless_relic",4650,1000,{{"items/dark_carnival_game_mode/dc_fairy_trinket","items/mystic_staff"}}},
["items/spy_gadget"]={"Telescope","items/spy_gadget",5675,0,{{"items/keen_optic","items/aether_lens","items/ultimate_orb"}}},
["items/slippers_of_the_abyss"]={"Slippers of the Abyss","items/slippers_of_the_abyss",5800,1150,{{"items/phase_boots","items/mask_of_madness","items/talisman_of_evasion"}}},
["items/force_boots"]={"Force Boots","items/force_boots",4800,0,{{"items/boots","items/force_staff","items/aether_lens"}}},
["items/dark_carnival_game_mode/dc_trident"]={"Trident","items/dark_carnival_game_mode/dc_trident",7000,1000,{{"items/kaya","items/sange","items/yasha"},{"items/kaya_and_sange","items/yasha"},{"items/sange_and_yasha","items/kaya"},{"items/yasha_and_kaya","items/sange"}}},
["items/apex"]={"Apex","items/apex",7800,3000,{{"items/vambrace","items/reaver"},{"items/vambrace","items/mystic_staff"},{"items/vambrace","items/eagle"}}},
["items/treads_of_ermacor"]={"Treads of Ermacor","items/treads_of_ermacor",5400,2000,{{"items/power_treads","items/vambrace"}}},
["items/dark_carnival_game_mode/dc_quickening_charm"]={"Quickening Charm","items/dark_carnival_game_mode/dc_quickening_charm",2000,600,{{"items/pers"}}},
["items/dark_carnival_game_mode/dc_fairy_trinket"]={"Fairy's Trinket","items/dark_carnival_game_mode/dc_fairy_trinket",850,460,{{"items/fluffy_hat","items/mantle"}}},
["items/pelt_of_the_old_wolf"]={"Pelt of the Old Wolf","items/pelt_of_the_old_wolf",1700,0,{{"items/wind_lace","items/ring_of_protection","items/talisman_of_evasion"}}},
["items/broom_handle"]={"Broom Handle","items/broom_handle",600,325,{{"items/ring_of_protection","items/quelling_blade"}}},
["items/vampire_fangs"]={"Vampire Fangs","items/vampire_fangs",1850,300,{{"items/lifesteal","items/voodoo_mask"}}},
["items/dark_carnival_game_mode/dc_enchanted_quiver"]={"Enchanted Quiver","items/dark_carnival_game_mode/dc_enchanted_quiver",2700,700,{{"items/broadsword","items/staff_of_wizardry"}}},
["items/vambrace"]={"Vambrace","items/vambrace",2000,990,{{"items/bracer","items/bracer"},{"items/null_talisman","items/null_talisman"},{"items/wraith_band","items/wraith_band"}}},
["items/keen_optic"]={"Keen Optic","items/keen_optic",600,200,{{"items/sobi_mask","items/mantle"}}},
["items/desolator"]={"Desolator","items/desolator",3500,0,{{"items/mithril_hammer","items/mithril_hammer","items/blight_stone"}}},
["items/mithril_hammer"]={"Mithril Hammer","items/mithril_hammer",1600,0,{}},
["items/blight_stone"]={"Orb of Blight","items/blight_stone",300,0,{}},
["items/helm_of_iron_will"]={"Helm of Iron Will","items/helm_of_iron_will",975,0,{}},
["items/sange"]={"Sange","items/sange",2000,550,{{"items/ogre_axe","items/belt_of_strength"}}},
["items/ogre_axe"]={"Ogre Axe","items/ogre_axe",1000,0,{}},
["items/belt_of_strength"]={"Belt of Strength","items/belt_of_strength",450,0,{}},
["items/falcon_blade"]={"Falcon Blade","items/falcon_blade",1125,250,{{"items/blades_of_attack","items/fluffy_hat","items/sobi_mask"}}},
["items/blades_of_attack"]={"Blades of Attack","items/blades_of_attack",450,0,{}},
["items/fluffy_hat"]={"Fluffy Hat","items/fluffy_hat",250,0,{}},
["items/sobi_mask"]={"Sage's Mask","items/sobi_mask",175,0,{}},
["items/mage_slayer"]={"Mage Slayer","items/mage_slayer",3100,0,{{"items/pers","items/cloak","items/blades_of_attack","items/orb_of_venom"}}},
["items/pers"]={"Perseverance","items/pers",1400,0,{{"items/ring_of_health","items/void_stone"}}},
["items/ring_of_health"]={"Ring of Health","items/ring_of_health",700,0,{}},
["items/void_stone"]={"Void Stone","items/void_stone",700,0,{}},
["items/cloak"]={"Cloak","items/cloak",900,0,{}},
["items/orb_of_venom"]={"Orb of Venom","items/orb_of_venom",350,0,{}},
["items/mask_of_madness"]={"Mask of Madness","items/mask_of_madness",1800,0,{{"items/lifesteal","items/quarterstaff"}}},
["items/lifesteal"]={"Morbid Mask","items/lifesteal",900,0,{}},
["items/quarterstaff"]={"Quarterstaff","items/quarterstaff",900,0,{}},
["items/demon_edge"]={"Demon Edge","items/demon_edge",2200,0,{}},
["items/yasha"]={"Yasha","items/yasha",2000,550,{{"items/blade_of_alacrity","items/boots_of_elves"}}},
["items/blade_of_alacrity"]={"Blade of Alacrity","items/blade_of_alacrity",1000,0,{}},
["items/boots_of_elves"]={"Band of Elvenskin","items/boots_of_elves",450,0,{}},
["items/dragon_lance"]={"Dragon Lance","items/dragon_lance",2000,550,{{"items/blade_of_alacrity","items/belt_of_strength"}}},
["items/broadsword"]={"Broadsword","items/broadsword",1000,0,{}},
["items/relic"]={"Sacred Relic","items/relic",3400,0,{}},
["items/phylactery"]={"Phylactery","items/phylactery",2600,200,{{"items/pers","items/diadem"}}},
["items/diadem"]={"Diadem","items/diadem",1000,0,{}},
["items/lesser_crit"]={"Crystalys","items/lesser_crit",2000,200,{{"items/claymore","items/blades_of_attack"}}},
["items/claymore"]={"Claymore","items/claymore",1350,0,{}},
["items/reaver"]={"Reaver","items/reaver",2800,0,{}},
["items/radiance"]={"Radiance","items/radiance",4700,0,{{"items/relic","items/talisman_of_evasion"}}},
["items/talisman_of_evasion"]={"Talisman of Evasion","items/talisman_of_evasion",1300,0,{}},
["items/crimson_guard"]={"Crimson Guard","items/crimson_guard",3725,625,{{"items/vanguard","items/buckler","items/helm_of_iron_will"}}},
["items/vanguard"]={"Vanguard","items/vanguard",1700,0,{{"items/vitality_booster","items/ring_of_health"}}},
["items/vitality_booster"]={"Vitality Booster","items/vitality_booster",1000,0,{}},
["items/buckler"]={"Buckler","items/buckler",425,250,{{"items/ring_of_protection"}}},
["items/ring_of_protection"]={"Ring of Protection","items/ring_of_protection",175,0,{}},
["items/wind_lace"]={"Wind Lace","items/wind_lace",225,0,{}},
["items/consecrated_wraps"]={"Consecrated Wraps","items/consecrated_wraps",2600,700,{{"items/vitality_booster","items/shawl","items/crown"}}},
["items/shawl"]={"Shawl","items/shawl",450,0,{}},
["items/crown"]={"Crown","items/crown",450,0,{}},
["items/pipe"]={"Pipe of Insight","items/pipe",3725,675,{{"items/ring_of_tarrasque","items/cloak","items/shawl"}}},
["items/ring_of_tarrasque"]={"Ring of Tarrasque","items/ring_of_tarrasque",1700,0,{}},
["items/solar_crest"]={"Solar Crest","items/solar_crest",2575,600,{{"items/pavise","items/chainmail","items/wind_lace"}}},
["items/pavise"]={"Pavise","items/pavise",1250,575,{{"items/wizard_hat","items/fluffy_hat","items/ring_of_protection"}}},
["items/wizard_hat"]={"Wizard Hat","items/wizard_hat",250,0,{}},
["items/chainmail"]={"Chainmail","items/chainmail",500,0,{}},
["items/glimmer_cape"]={"Glimmer Cape","items/glimmer_cape",2150,800,{{"items/shadow_amulet","items/shawl"}}},
["items/shadow_amulet"]={"Shadow Amulet","items/shadow_amulet",900,0,{}},
["items/hyperstone"]={"Hyperstone","items/hyperstone",2000,0,{}},
["items/ultimate_orb"]={"Ultimate Orb","items/ultimate_orb",2800,0,{}},
["items/mystic_staff"]={"Mystic Staff","items/mystic_staff",2800,0,{}},
["items/kaya"]={"Kaya","items/kaya",2000,550,{{"items/staff_of_wizardry","items/robe"}}},
["items/staff_of_wizardry"]={"Staff of Wizardry","items/staff_of_wizardry",1000,0,{}},
["items/robe"]={"Robe of the Magi","items/robe",450,0,{}},
["items/dagon_5"]={"Dagon","items/dagon_5",7400,0,{{"items/dagon_4","items/recipe_dagon"}}},
["items/dagon_4"]={"Dagon","items/dagon_4",6300,0,{{"items/dagon_3","items/recipe_dagon"}}},
["items/dagon_3"]={"Dagon","items/dagon_3",5200,0,{{"items/dagon_2","items/recipe_dagon"}}},
["items/dagon_2"]={"Dagon","items/dagon_2",4100,0,{{"items/dagon","items/recipe_dagon"}}},
["items/dagon"]={"Dagon","items/dagon",3000,1100,{{"items/point_booster","items/crown","items/wizard_hat"}}},
["items/point_booster"]={"Point Booster","items/point_booster",1200,0,{}},
["items/recipe_dagon"]={"Dagon Recipe","items/recipe",1100,0,{}},
["items/necronomicon_3"]={"Necronomicon","items/necronomicon_3",5200,0,{{"items/necronomicon_2","items/recipe_necronomicon"}}},
["items/necronomicon_2"]={"Necronomicon","items/necronomicon_2",3950,0,{{"items/necronomicon","items/recipe_necronomicon"}}},
["items/necronomicon"]={"Necronomicon","items/necronomicon",2700,1250,{{"items/staff_of_wizardry","items/belt_of_strength"}}},
["items/recipe_necronomicon"]={"Necronomicon Recipe","items/recipe",1250,0,{}},
["items/chasm_stone"]={"Chasm Stone","items/chasm_stone",900,0,{}},
["items/aether_lens"]={"Aether Lens","items/aether_lens",2100,600,{{"items/energy_booster","items/void_stone"}}},
["items/energy_booster"]={"Energy Booster","items/energy_booster",800,0,{}},
["items/phase_boots"]={"Phase Boots","items/phase_boots",1450,0,{{"items/boots","items/chainmail","items/blades_of_attack"}}},
["items/boots"]={"Boots of Speed","items/boots",500,0,{}},
["items/force_staff"]={"Force Staff","items/force_staff",2200,950,{{"items/staff_of_wizardry","items/fluffy_hat"}}},
["items/kaya_and_sange"]={"Kaya and Sange","items/kaya_and_sange",4000,0,{{"items/kaya","items/sange"}}},
["items/sange_and_yasha"]={"Sange and Yasha","items/sange_and_yasha",4000,0,{{"items/sange","items/yasha"}}},
["items/yasha_and_kaya"]={"Yasha and Kaya","items/yasha_and_kaya",4000,0,{{"items/yasha","items/kaya"}}},
["items/eagle"]={"Eaglesong","items/eagle",2800,0,{}},
["items/power_treads"]={"Power Treads","items/power_treads",1400,0,{{"items/boots","items/gloves","items/belt_of_strength"},{"items/boots","items/gloves","items/robe"},{"items/boots","items/gloves","items/boots_of_elves"}}},
["items/gloves"]={"Gloves of Haste","items/gloves",450,0,{}},
["items/mantle"]={"Mantle of Intelligence","items/mantle",140,0,{}},
["items/quelling_blade"]={"Quelling Blade","items/quelling_blade",100,0,{}},
["items/voodoo_mask"]={"Voodoo Mask","items/voodoo_mask",650,0,{}},
["items/bracer"]={"Bracer","items/bracer",505,210,{{"items/circlet","items/gauntlets"}}},
["items/circlet"]={"Circlet","items/circlet",155,0,{}},
["items/gauntlets"]={"Gauntlets of Strength","items/gauntlets",140,0,{}},
["items/null_talisman"]={"Null Talisman","items/null_talisman",505,210,{{"items/circlet","items/mantle"}}},
["items/wraith_band"]={"Wraith Band","items/wraith_band",505,210,{{"items/circlet","items/slippers"}}},
["items/slippers"]={"Slippers of Agility","items/slippers",140,0,{}},
["items/greater_crit"]={"Daedalus","items/greater_crit",5200,1000,{{"items/lesser_crit","items/demon_edge"}}},
["items/hydras_breath"]={"Hydra's Breath","items/hydras_breath",5900,1000,{{"items/specialists_array","items/dragon_lance","items/orb_of_venom"}}},
["items/specialists_array"]={"Specialist's Array","items/specialists_array",2550,550,{{"items/blade_of_alacrity","items/broadsword"}}},
["items/mjollnir"]={"Mjollnir","items/mjollnir",5500,550,{{"items/maelstrom","items/hyperstone"}}},
["items/maelstrom"]={"Maelstrom","items/maelstrom",2950,900,{{"items/mithril_hammer","items/gloves"}}},
["items/satanic"]={"Satanic","items/satanic",5050,0,{{"items/reaver","items/claymore","items/lifesteal"}}},
["items/ultimate_scepter"]={"Aghanim's Scepter","items/ultimate_scepter",4200,0,{{"items/point_booster","items/staff_of_wizardry","items/ogre_axe","items/blade_of_alacrity"}}},
["items/ristuls_devotion"]={"Ristul's Devotion","items/ristuls_devotion",3800,0,{{"items/vladmir","items/splintmail","items/voodoo_mask"}}},
["items/vladmir"]={"Vladmir's Offering","items/vladmir",2200,0,{{"items/buckler","items/ring_of_basilius","items/lifesteal","items/blades_of_attack"}}},
["items/ring_of_basilius"]={"Ring of Basilius","items/ring_of_basilius",425,250,{{"items/sobi_mask"}}},
["items/splintmail"]={"Splintmail","items/splintmail",950,0,{}},
["items/shivas_guard"]={"Shiva's Guard","items/shivas_guard",4500,1250,{{"items/platemail","items/splintmail","items/chasm_stone"}}},
["items/platemail"]={"Platemail","items/platemail",1400,0,{}},
["items/assault"]={"Assault Cuirass","items/assault",5125,1300,{{"items/buckler","items/hyperstone","items/platemail"}}},
["items/berserkers_sabatons"]={"Sabatons of Mordiggian","items/berserkers_sabatons",5950,2000,{{"items/phase_boots","items/armlet"}}},
["items/armlet"]={"Armlet of Mordiggian","items/armlet",2500,625,{{"items/helm_of_iron_will","items/gloves","items/blades_of_attack"}}},
["items/octarine_core"]={"Octarine Core","items/octarine_core",5100,400,{{"items/soul_booster","items/tiara_of_selemene"}}},
["items/soul_booster"]={"Soul Booster","items/soul_booster",3000,0,{{"items/point_booster","items/vitality_booster","items/energy_booster"}}},
["items/tiara_of_selemene"]={"Tiara of Selemene","items/tiara_of_selemene",1700,0,{}},
["items/wind_waker"]={"Wind Waker","items/wind_waker",6800,1400,{{"items/cyclone","items/mystic_staff"}}},
["items/cyclone"]={"Eul's Scepter of Divinity","items/cyclone",2600,675,{{"items/staff_of_wizardry","items/void_stone","items/wind_lace"}}},
["items/bloodstone"]={"Bloodstone","items/bloodstone",4700,0,{{"items/veil_of_discord","items/soul_booster"}}},
["items/veil_of_discord"]={"Veil of Discord","items/veil_of_discord",1700,350,{{"items/voodoo_mask","items/robe","items/fluffy_hat"}}},
["items/boots_of_bearing"]={"Boots of Bearing","items/boots_of_bearing",4225,0,{{"items/tranquil_boots","items/ancient_janggo","items/ring_of_tarrasque"}}},
["items/tranquil_boots"]={"Tranquil Boots","items/tranquil_boots",900,0,{{"items/boots","items/wind_lace","items/ring_of_regen"}}},
["items/ring_of_regen"]={"Ring of Regen","items/ring_of_regen",175,0,{}},
["items/ancient_janggo"]={"Drum of Endurance","items/ancient_janggo",1625,525,{{"items/headdress","items/belt_of_strength","items/wind_lace"}}},
["items/headdress"]={"Headdress","items/headdress",425,250,{{"items/ring_of_regen"}}},
["items/guardian_greaves"]={"Guardian Greaves","items/guardian_greaves",4350,1075,{{"items/arcane_boots","items/mekansm"}}},
["items/arcane_boots"]={"Arcane Boots","items/arcane_boots",1500,325,{{"items/boots","items/ring_of_basilius","items/wizard_hat"}}},
["items/mekansm"]={"Mekansm","items/mekansm",1775,850,{{"items/headdress","items/chainmail"}}},
["items/echo_sabre"]={"Echo Sabre","items/echo_sabre",2700,0,{{"items/ogre_axe","items/broadsword","items/void_stone"}}},
["items/butterfly"]={"Butterfly","items/butterfly",5000,0,{{"items/eagle","items/talisman_of_evasion","items/quarterstaff"}}},
["items/devastator"]={"Parasma","items/devastator",5975,400,{{"items/witch_blade","items/mystic_staff"}}},
["items/witch_blade"]={"Witch Blade","items/witch_blade",2775,650,{{"items/oblivion_staff","items/chainmail"}}},
["items/oblivion_staff"]={"Oblivion Staff","items/oblivion_staff",1625,0,{{"items/blitz_knuckles","items/robe","items/sobi_mask"}}},
["items/blitz_knuckles"]={"Blitz Knuckles","items/blitz_knuckles",1000,0,{}},
["items/bfury"]={"Battle Fury","items/bfury",3900,400,{{"items/pers","items/broadsword","items/broadsword","items/quelling_blade"}}},
}
local index={}
for i,h in ipairs(heroes) do index[h[2]]=i end
local byName,byPath={},{}
for _,entry in ipairs(catalog) do
 local path=entry[2]:match("^panorama/images/(.-)_png.vtex_c$")
 if path=="items/recipe" then path=entry[1]=="Dagon Recipe" and "items/recipe_dagon" or "items/recipe_necronomicon" end
 if path and book[path] then byName[entry[1]]=path byPath[path]=entry[1] end
end
for _,hero in ipairs(heroes) do
 local partsForHero={}
 for _,path in ipairs(hero[11]) do
  local item=book[path]
  if item then
   for _,variant in ipairs(item[5]) do
    for _,part in ipairs(variant) do
     local name=byPath[part]
     if name then partsForHero[name]=true end
    end
   end
  end
 end
 guideParts[hero[2]]=partsForHero
end
local blocks={}
local updating=false
local signature
local function handle(row)
 if updating or not master:Get() then return end
 local choice,off
 for _,item in ipairs(row.items) do
  local value=row.widget:Get(item[1])
  if value~=item[3] then
   if value then choice=item elseif item[3] then off=item.target end
  end
 end
 if not choice and not off then return end
 signature=nil
 if choice then
  for _,e in ipairs(entries) do
   if e[1]==choice.target then applyChoice(e[1]) return end
  end
  show(choice.target and "Вне фильтра героя" or "Не продаётся отдельно")
 elseif off then applyChoice(off) end
end
local function makeRow(id)
 local row={items={},widget=group:MultiSelect(id,{},true)}
 row.widget:Visible(false)
 row.widget:OneItemSelection(false)
 row.widget:DragAllowed(false)
 row.widget:SetCallback(function() handle(row) end,false)
 return row
end
for i=1,9 do
 local block={}
 if i==1 or i==7 then
  block.head=group:Label(i==1 and "К концу забега · доля победителей" or "Лавка события")
  block.head:Visible(false)
 end
 block.main=makeRow("Build item "..i)
 block.parts=makeRow("Build parts "..i)
 blocks[i]=block
end
local function entry(path,label)
 local v=book[path]
 local name=byPath[path]
 return {label or name or v[1],"panorama/images/"..v[2].."_png.vtex_c",targets[name]==true,target=name}
end
local function updateRow(row,label,data,tip)
 local widget=row.widget
 row.items=data
 if #data==0 then widget:Visible(false) return end
 local list,enabled={},{}
 for i,v in ipairs(data) do
  list[i]={v[1],v[2],v[3]}
  if v[3] then enabled[#enabled+1]=v[1] end
 end
 widget:Update(list,true,false)
 for _,v in ipairs(data) do widget:Set(v[1],v[3]) end
 widget:ForceLocalization(label)
 widget:ToolTip(tip)
 widget:Visible(true)
end
local function rebuild(h)
 for i,b in ipairs(blocks) do
  local id=h and h[11][i]
  local item=id and book[id]
  if b.head then b.head:Visible(item~=nil) end
  if not item then
   b.main.widget:Visible(false) b.parts.widget:Visible(false)
  else
   local lines,parts={},{}
   for j,variant in ipairs(item[5]) do
    local names={}
    for k,path in ipairs(variant) do
     local c=book[path]
     names[k]=byPath[path] or c[1]
     if j==1 then parts[k]=entry(path,names[k].." · "..k) end
    end
    lines[j]=table.concat(names," + ")
   end
   if item[4]>0 then
    parts[#parts+1]={"Рецепт · "..item[4],"panorama/images/items/recipe_png.vtex_c",false}
   end
   local text=#lines>0 and table.concat(lines,"\nили ") or "Покупается целиком"
   if item[4]>0 then text=text.."\nДоплата · "..item[4].." зол." end
   updateRow(b.main,h[5][i],{entry(id)},text)
   updateRow(b.parts,#lines>1 and "Состав 1" or "Состав",parts,text)
  end
 end
end
return function(enabled)
 local me=enabled and Heroes.GetLocal()
 local key=me and (NPC.GetUnitName(me) or ""):gsub("^npc_dota_hero_","") or "-"
 local stamp=key.."/"..tostring(revision).."/"..tostring(lastPool)
 if stamp==signature then return end
 updating=true
 local ok,err=pcall(rebuild,heroes[index[key]])
 updating=false
 signature=stamp
 if not ok and Log then Log.Write("[Build] "..tostring(err)) end
end
    end
    local function title(card)
        if not valid(card) then return end
        local t=card:FindChildTraverse("BasicItemName")
        if not valid(t) then
            local function find(p,d)
                if d>6 or not valid(p) or p:GetID()=="ItemComponentContainer" then return end
                if p:HasClass("BasicItemName") then return p end
                for i=0,p:GetChildCount()-1 do
                    local v=find(p:GetChild(i),d+1)
                    if v then return v end
                end
            end
            t=find(card,0)
        end
        if t then return (t:GetText() or ""):gsub("<[^>]+>",""):match("^%s*(.-)%s*$"):lower() end
    end
    local function pinButton(p,d)
        if d>7 or not valid(p) or p:GetID()=="ItemComponentContainer" then return end
        local kind=p:GetPanelType()
        if (kind=="Button" or kind=="ToggleButton") and
           (p:GetID()=="LockButton" or p:HasClass("ItemLockButton") or p:HasClass("LockButton")) then return p end
        for i=0,p:GetChildCount()-1 do
            local btn=pinButton(p:GetChild(i),d+1)
            if btn then return btn end
        end
    end
    local function locked(card)
        local b=pinButton(card,0)
        return card:HasClass("IsPinned") or card:HasClass("Pinned") or card:HasClass("Locked")
            or (b and (b:HasClass("Locked") or b:HasClass("IsPinned"))),b
    end
    local pinError,verifyOff
    local function locate(box,target)
        local found,all,index=nil,true,nil
        for i=0,box:GetChildCount()-1 do
            local c=box:GetChild(i)
            local name=title(c)
            if valid(c) and (not name or name=="") then all=false end
            if name==target then
                if locked(c) then return c,true,i end
                found=c index=i
            end
        end
        return found,all,index
    end
    local function watch()
        if os.clock()<(nextCheck or 0) then return end
        nextCheck=os.clock()+0.35
        if verifyOff then
            local old=verifyOff
            verifyOff=nil
            local box=shop()
            local card=box and box:GetChild(old.index)
            if card and title(card)==old.name and not locked(card) then show("Откреплено")
            else show("Проверь открепление") end
        end
        local box=shop()
        if not box then
            if next(releases) then show("Лавка закрыта · проверь закреп") end
            releases={}
            info:ForceLocalization("Открой лавку") return
        end
        local target,c,index,removing
        for name in pairs(releases) do
            releases[name]=nil
            local card,_,i=locate(box,name:lower())
            if card and locked(card) then target,c,index,removing=name,card,i,true break end
        end
        if not removing then
            removing=false
            local count,done,present=0,0,0
            local lookup={}
            for name in pairs(targets) do lookup[name:lower()]=name count=count+1 end
            if count==0 then info:ForceLocalization("Без целей · ручная замена") return end
            local seen,candidates={},{}
            for i=0,box:GetChildCount()-1 do
                local card=box:GetChild(i)
                local name=lookup[title(card)]
                if name then
                    local fixed,button=locked(card)
                    if fixed then seen[name]=true attempts[name]=nil
                    elseif seen[name]==nil then seen[name]=false end
                    if not fixed and not candidates[name] and attempts[name]~=i and valid(button) and not button:HasClass("Disabled") then
                        candidates[name]={card,i}
                    end
                end
            end
            for name in pairs(targets) do
                if seen[name]==nil then attempts[name]=nil
                else present=present+1 if seen[name] then done=done+1 end end
            end
            if not pin:Get() then attempts={} info:ForceLocalization("В лавке · "..present.." / "..count) return end
            for name,v in pairs(candidates) do if not seen[name] then target,c,index=name,v[1],v[2] break end end if not c then
                info:ForceLocalization("Закреплено · "..done.." / "..count..(present>done and " · проверь" or "")) return
            end
            attempts[target]=index
        end
        local fixed,b=locked(c)
        if removing and not fixed then show("Карточка не закреплена") return end
        if fixed and not removing then info:ForceLocalization("Цель закреплена") return end
        if not removing and not pin:Get() then info:ForceLocalization("Цель в лавке") lastPin=nil return end
        if not valid(b) then info:ForceLocalization("Не вижу кнопку закрепления") return end
        if b:HasClass("Disabled") then info:ForceLocalization("Закрепление недоступно") return end
        local hud=Panorama.GetPanelByName("DotaHud",false)
        if not valid(hud) or index==nil then return end
        lastPin=target
        pinError=nil
        info:ForceLocalization(removing and "Открепляю" or "Закрепляю цель")
        local js=[=[(function(i,wanted,remove){
            var hud=$.GetContextPanel();
            var root=hud.FindChildTraverse("CustomUIRoot");
            if(!root || !root.BHasClass("ShopIsOpen")) return;
            var box=root.FindChildTraverse("BasicItemsContainer");
            if(!box || i>=box.GetChildCount())return;
            var c=box.GetChild(i);
            if(!c || c.visible===false)return;
            function find(p,id,cls,d){
                if(!p || d>7 || p.id==="ItemComponentContainer")return null;
                if(p.id===id || p.BHasClass(cls))return p;
                for(var j=0;j<p.GetChildCount();j++){
                    var r=find(p.GetChild(j),id,cls,d+1);
                    if(r)return r;
                }
                return null;
            }
            var b=find(c,"LockButton","ItemLockButton",0);
            if(!b)return;
            b.RemoveClass("H4PinSent");
            b.RemoveClass("H4PinBlocked");
            b.AddClass("H4PinSeen");
            var t=find(c,"BasicItemName","BasicItemName",0);
            if(!t || String(t.text||"").replace(/<[^>]*>/g,"").trim().toLowerCase()!==wanted)return;
            var fixed=c.BHasClass("IsPinned") || c.BHasClass("Locked") || c.BHasClass("Pinned") || b.BHasClass("Locked") || b.BHasClass("IsPinned");
            if(fixed!==remove || b.visible===false || b.enabled===false || b.BHasClass("Disabled")){
                b.AddClass("H4PinBlocked");return;
            }
            $.DispatchEvent("Activated",b,"mouse");
            b.AddClass("H4PinSent");
        })(]=]..index..","..string.format("%q",target:lower())..","..tostring(removing)..");"
        local ok,result=pcall(Engine.RunScript,js,hud)
        if not ok or result==false then pinError="Ошибка нажатия кнопки" end
        if removing then
            verifyOff={name=target:lower(),index=index}
            show(pinError or "Проверяю открепление")
        end
    end
    local function price(p,d)
        if d>9 or not valid(p) or p:GetPanelType()=="DOTADarkCarnivalAugmentDetails" then return end
        if p:GetID()=="BasicItemGoldLabel" or p:HasClass("BasicItemGoldLabel") then
            return tonumber((p:GetText() or ""):gsub("[^0-9]",""),10)
        end
        for i=0,p:GetChildCount()-1 do
            local n=price(p:GetChild(i),d+1)
            if n then return n end
        end
    end
    local function cardTotal(p,d)
        if d>9 or not valid(p) or p:GetID()=="ItemComponentContainer" then return end
        if p:GetID()=="TreeCostLabel" or p:HasClass("TreeCostLabel") then
            local digits=(p:GetText() or ""):gsub("<[^>]+>",""):gsub("[^0-9]","")
            return tonumber(digits)
        end
        for i=0,p:GetChildCount()-1 do
            local n=cardTotal(p:GetChild(i),d+1)
            if n then return n end
        end
    end
    local baseCosts
    local function rowFor(card,k,preview)
        if title(card)~=current or locked(card) then return end
        local rows=card:FindChildTraverse("ItemComponentContainer")
        if not valid(rows) then return end
        local count=0
        for i=0,rows:GetChildCount()-1 do
            local row=rows:GetChild(i)
            if valid(row) then
                count=count+1
                if count==k then
                    if not preview and (row:HasClass("Disabled") or row:HasClass("RecipeLocked") or row:HasClass("Locked")) then return end
                    local text=scan(row,nil,0)
                    if names[k]:find("^item_recipe_") then
                        if not row:HasClass("IsRecipe") then return end
                    else
                        if row:HasClass("OwnedItem") or row:HasClass("IsRecipe") then return end
                        if preview then
                            local best
                            for j=k,#parts do
                                if text:find(parts[j],1,true) and (not best or #parts[j]>#parts[best]) then best=j end
                            end
                            if not best then return end
                            for _,arr in ipairs({names,parts,baseCosts}) do arr[k],arr[best]=arr[best],arr[k] end
                        elseif not text:find(parts[k],1,true) then return end
                    end
                    local n=price(row,0)
                    if not n then
                        local plain=text:match("(%d+)%s*$")
                        if plain and tonumber(plain)==baseCosts[k] then n=tonumber(plain) end
                    end
                    if not n or n<=0 then return end
                    if preview then costs[k]=n elseif n~=costs[k] then return end
                    return row,i
                end
            end
        end
    end
    local function inventory(hero)
        local result={}
        for slot=0,16 do
            local it=NPC.GetItemByIndex(hero,slot)
            if it and Entities.Contains(it) then
                local id=Entity.GetIndex(it)
                result[id]={item=it,name=Ability.GetName(it),slot=slot}
            end
        end
        return result
    end
    local recipesToCheck={
        {"item_aether_lens","item_boots","item_force_staff"},
        {"item_aether_lens","item_keen_optic","item_ultimate_orb"},
        {"item_ancient_janggo","item_ring_of_tarrasque","item_tranquil_boots"},
        {"item_arcane_boots","item_mekansm","item_recipe_guardian_greaves"},
        {"item_armlet","item_phase_boots","item_recipe_berserkers_sabatons"},
        {"item_basher","item_dragon_lance","item_recipe_abyssal_blade"},
        {"item_belt_of_strength","item_blade_of_alacrity","item_recipe_dragon_lance"},
        {"item_belt_of_strength","item_boots","item_gloves"},
        {"item_belt_of_strength","item_headdress","item_recipe_ancient_janggo","item_wind_lace"},
        {"item_belt_of_strength","item_mithril_hammer","item_recipe_basher"},
        {"item_belt_of_strength","item_ogre_axe","item_recipe_sange"},
        {"item_belt_of_strength","item_recipe_necronomicon","item_staff_of_wizardry"},
        {"item_blade_of_alacrity","item_boots_of_elves","item_recipe_yasha"},
        {"item_blade_of_alacrity","item_broadsword","item_recipe_specialists_array"},
        {"item_blade_of_alacrity","item_ogre_axe","item_point_booster","item_staff_of_wizardry"},
        {"item_blade_of_alacrity","item_recipe_diffusal_blade","item_robe"},
        {"item_blades_of_attack","item_boots","item_chainmail"},
        {"item_blades_of_attack","item_buckler","item_lifesteal","item_ring_of_basilius"},
        {"item_blades_of_attack","item_claymore","item_recipe_lesser_crit"},
        {"item_blades_of_attack","item_cloak","item_orb_of_venom","item_pers"},
        {"item_blades_of_attack","item_fluffy_hat","item_recipe_falcon_blade","item_sobi_mask"},
        {"item_blades_of_attack","item_gloves","item_helm_of_iron_will","item_recipe_armlet"},
        {"item_blight_stone","item_chainmail","item_sobi_mask"},
        {"item_blight_stone","item_mithril_hammer","item_mithril_hammer"},
        {"item_blight_stone","item_orb_of_frost","item_slippers","item_slippers"},
        {"item_blink","item_eagle","item_recipe_swift_blink"},
        {"item_blink","item_mystic_staff","item_recipe_arcane_blink"},
        {"item_blink","item_reaver","item_recipe_overwhelming_blink"},
        {"item_blitz_knuckles","item_claymore","item_shadow_amulet"},
        {"item_blitz_knuckles","item_demon_edge","item_quarterstaff","item_recipe_monkey_king_bar"},
        {"item_blitz_knuckles","item_robe","item_sobi_mask"},
        {"item_blood_grenade","item_mantle","item_mantle","item_recipe_bloodslinger","item_sobi_mask"},
        {"item_boots","item_boots_of_elves","item_gloves"},
        {"item_boots","item_gloves","item_robe"},
        {"item_boots","item_recipe_arcane_boots","item_ring_of_basilius","item_wizard_hat"},
        {"item_boots","item_recipe_travel_boots"},
        {"item_boots","item_ring_of_regen","item_wind_lace"},
        {"item_branches","item_branches","item_magic_stick","item_recipe_magic_wand"},
        {"item_broadsword","item_broadsword","item_pers","item_quelling_blade","item_recipe_bfury"},
        {"item_broadsword","item_ogre_axe","item_void_stone"},
        {"item_broadsword","item_recipe_blade_mail","item_splintmail"},
        {"item_buckler","item_helm_of_iron_will","item_recipe_crimson_guard","item_vanguard"},
        {"item_buckler","item_hyperstone","item_platemail","item_recipe_assault"},
        {"item_chainmail","item_headdress","item_recipe_mekansm"},
        {"item_chainmail","item_oblivion_staff","item_recipe_witch_blade"},
        {"item_chainmail","item_pavise","item_recipe_solar_crest","item_wind_lace"},
        {"item_chainmail","item_recipe_essence_distiller","item_urn_of_shadows","item_wizard_hat"},
        {"item_chasm_stone","item_mithril_hammer","item_reaver"},
        {"item_chasm_stone","item_platemail","item_recipe_shivas_guard","item_splintmail"},
        {"item_chasm_stone","item_point_booster","item_recipe_gungir","item_rod_of_atos"},
        {"item_circlet","item_gauntlets","item_recipe_bracer"},
        {"item_circlet","item_mantle","item_recipe_null_talisman"},
        {"item_circlet","item_recipe_urn_of_shadows","item_ring_of_protection","item_sobi_mask"},
        {"item_circlet","item_recipe_wraith_band","item_slippers"},
        {"item_claymore","item_lifesteal","item_reaver"},
        {"item_claymore","item_oblivion_staff","item_recipe_orchid"},
        {"item_cloak","item_ogre_axe","item_recipe_eternal_shroud","item_vitality_booster"},
        {"item_cloak","item_recipe_pipe","item_ring_of_tarrasque","item_shawl"},
        {"item_crown","item_helm_of_iron_will","item_recipe_helm_of_the_dominator"},
        {"item_crown","item_kaya","item_recipe_meteor_hammer"},
        {"item_crown","item_magic_wand","item_recipe_holy_locket"},
        {"item_crown","item_point_booster","item_recipe_dagon","item_wizard_hat"},
        {"item_crown","item_recipe_consecrated_wraps","item_shawl","item_vitality_booster"},
        {"item_cyclone","item_mystic_staff","item_recipe_wind_waker"},
        {"item_dagon","item_recipe_dagon"},
        {"item_dagon_2","item_recipe_dagon"},
        {"item_dagon_3","item_recipe_dagon"},
        {"item_dagon_4","item_recipe_dagon"},
        {"item_demon_edge","item_invis_sword","item_recipe_silver_edge"},
        {"item_demon_edge","item_lesser_crit","item_recipe_greater_crit"},
        {"item_demon_edge","item_relic"},
        {"item_diadem","item_pers","item_recipe_phylactery"},
        {"item_diadem","item_recipe_manta","item_yasha"},
        {"item_diadem","item_recipe_spirit_vessel","item_urn_of_shadows"},
        {"item_diffusal_blade","item_eagle","item_recipe_disperser"},
        {"item_dragon_lance","item_echo_sabre"},
        {"item_dragon_lance","item_force_staff","item_recipe_hurricane_pike"},
        {"item_dragon_lance","item_orb_of_venom","item_recipe_hydras_breath","item_specialists_array"},
        {"item_eagle","item_quarterstaff","item_talisman_of_evasion"},
        {"item_energy_booster","item_pers","item_platemail","item_recipe_lotus_orb"},
        {"item_energy_booster","item_point_booster","item_vitality_booster"},
        {"item_energy_booster","item_recipe_aeon_disk","item_vitality_booster"},
        {"item_energy_booster","item_recipe_aether_lens","item_void_stone"},
        {"item_famango","item_famango","item_famango"},
        {"item_fluffy_hat","item_recipe_force_staff","item_staff_of_wizardry"},
        {"item_fluffy_hat","item_recipe_pavise","item_ring_of_protection","item_wizard_hat"},
        {"item_fluffy_hat","item_recipe_veil_of_discord","item_robe","item_voodoo_mask"},
        {"item_force_staff","item_phylactery","item_recipe_caduceus"},
        {"item_gauntlets","item_gauntlets","item_recipe_soul_ring","item_ring_of_protection"},
        {"item_ghost","item_recipe_crellas_crozier","item_soul_booster"},
        {"item_ghost","item_recipe_ethereal_blade","item_ultimate_orb"},
        {"item_gloves","item_mithril_hammer","item_recipe_maelstrom"},
        {"item_gloves","item_recipe_hand_of_midas"},
        {"item_great_famango","item_great_famango"},
        {"item_heavens_halberd","item_recipe_skypiercer","item_sange","item_talisman_of_evasion"},
        {"item_helm_of_iron_will","item_ogre_axe","item_recipe_heavens_halberd"},
        {"item_helm_of_the_dominator","item_recipe_helm_of_the_overlord","item_ultimate_orb"},
        {"item_hyperstone","item_hyperstone"},
        {"item_hyperstone","item_maelstrom","item_recipe_mjollnir"},
        {"item_kaya","item_recipe_trident","item_sange","item_yasha"},
        {"item_kaya","item_recipe_trident","item_sange_and_yasha"},
        {"item_kaya","item_sange"},
        {"item_kaya","item_yasha"},
        {"item_kaya_and_sange","item_recipe_trident","item_yasha"},
        {"item_lesser_crit","item_phylactery"},
        {"item_lifesteal","item_quarterstaff"},
        {"item_meteor_hammer","item_recipe_starforge","item_ultimate_orb"},
        {"item_mithril_hammer","item_ogre_axe","item_recipe_black_king_bar"},
        {"item_mystic_staff","item_recipe_devastator","item_witch_blade"},
        {"item_mystic_staff","item_recipe_sheepstick","item_tiara_of_selemene"},
        {"item_necronomicon","item_recipe_necronomicon"},
        {"item_necronomicon_2","item_recipe_necronomicon"},
        {"item_oblivion_staff","item_orchid","item_recipe_bloodthorn"},
        {"item_orb_of_frost","item_ultimate_orb","item_ultimate_orb"},
        {"item_pers","item_recipe_sphere","item_ultimate_orb"},
        {"item_phylactery","item_soul_booster"},
        {"item_point_booster","item_recipe_wraith_pact","item_vladmir"},
        {"item_quelling_blade","item_recipe_iron_talon","item_ring_of_protection"},
        {"item_reaver","item_recipe_heart","item_ring_of_tarrasque"},
        {"item_recipe_buckler","item_ring_of_protection"},
        {"item_recipe_cyclone","item_staff_of_wizardry","item_void_stone","item_wind_lace"},
        {"item_recipe_glimmer_cape","item_shadow_amulet","item_shawl"},
        {"item_recipe_headdress","item_ring_of_regen"},
        {"item_recipe_kaya","item_robe","item_staff_of_wizardry"},
        {"item_recipe_octarine_core","item_soul_booster","item_tiara_of_selemene"},
        {"item_recipe_refresher","item_ring_of_tarrasque","item_tiara_of_selemene"},
        {"item_recipe_ring_of_basilius","item_sobi_mask"},
        {"item_recipe_rod_of_atos","item_staff_of_wizardry","item_vitality_booster"},
        {"item_recipe_travel_boots","item_travel_boots"},
        {"item_recipe_trident","item_sange","item_yasha_and_kaya"},
        {"item_recipe_ultimate_scepter_2","item_ultimate_scepter"},
        {"item_relic","item_splintmail"},
        {"item_relic","item_talisman_of_evasion"},
        {"item_ring_of_health","item_vitality_booster"},
        {"item_ring_of_health","item_void_stone"},
        {"item_ring_of_protection","item_talisman_of_evasion","item_wind_lace"},
        {"item_sange","item_vanguard","item_wind_lace"},
        {"item_sange","item_yasha"},
        {"item_soul_booster","item_veil_of_discord"},
        {"item_splintmail","item_vladmir","item_voodoo_mask"},
        {"item_ward_dispenser","item_ward_dispenser"},
        {"item_ward_dispenser","item_ward_observer"},
        {"item_ward_dispenser","item_ward_sentry"},
        {"item_ward_observer","item_ward_sentry"},
    }
    local function conflict(plan,held)
        local incoming={}
        for _,id in ipairs(plan[1]) do
            if held[id] then return true end
            incoming[id]=(incoming[id] or 0)+1
        end
        for _,recipe in ipairs(recipesToCheck) do
            local used,old,new={},false,false
            local complete=true
            for _,id in ipairs(recipe) do
                used[id]=(used[id] or 0)+1
                if used[id]>(held[id] or incoming[id] or 0) then complete=false break end
                if held[id] then old=true else new=true end
            end
            if complete and old and new then return true end
        end
        return false
    end
    local function begin()
        local box=shop()
        if not box then return stop("Открой лавку Балагана") end
        if next(releases) then return stop("Дождись открепления") end
        local wanted={}
        for name in pairs(targets) do wanted[name:lower()]=true end
        local missing={}
        for name in pairs(wanted) do missing[name]=true end
        for i=0,box:GetChildCount()-1 do
            local card=box:GetChild(i)
            local name=title(card)
            if valid(card) and card:FindChildTraverse("ItemComponentContainer") and (not name or name=="") then return stop("Не вижу названия") end
            if wanted[name] then missing[name]=nil end
        end
        if next(targets) and not next(missing) then return stop("Все цели уже в лавке") end
        local hero,player=Heroes.GetLocal(),Players.GetLocal()
        if not hero or not player then return stop("Нет героя") end
        local money=Player.GetTotalGold(player)
        local inv=inventory(hero)
        local free,held=9,{}
        for _,v in pairs(inv) do
            if v.slot<=8 then free=free-1 end
            if v.slot<=14 then held[v.name]=(held[v.name] or 0)+1 end
        end
        local index,total,why
        local unknown,columns={},{}
        local slot=source:Get()
        for i=0,box:GetChildCount()-1 do
            local c=box:GetChild(i)
            if valid(c) and title(c) and c:FindChildTraverse("ItemComponentContainer") then
                columns[#columns+1]=i
            end
        end
        if slot>#columns then return stop("В лавке столбиков · "..#columns) end
        for column,i in ipairs(columns) do
            local c=box:GetChild(i)
            current=title(c)
            local plan=plans[current]
            if current and (slot==0 or slot==column) then
                if locked(c) or wanted[current] then
                    why=why or "Карточка защищена"
                elseif not plan then
                    unknown[#unknown+1]=tostring(column)
                elseif conflict(plan,held) then
                    why="Совпадает с вещами · "..column
                else
                    names,baseCosts,parts,costs={},{},{},{}
                    for j,v in ipairs(plan[1]) do names[j]=v baseCosts[j]=plan[2][j] parts[j]=plan[3][j] end
                    local ready=true
                    total=0
                    for j=1,#names do
                        if not rowFor(c,j,true) then
                            why="Слот "..column.." · "..(parts[j] or "рецепт")
                            ready=false break
                        end
                        total=total+costs[j]
                    end
                    if ready then
                        local high=false
                        for j,n in ipairs(costs) do if n>baseCosts[j]*3 then high=true end end
                        local listed=cardTotal(c,0)
                        if (listed and total~=listed) or (high and not listed) then
                            why="Проверь сумму · "..column
                        elseif free<#names+(#parts==#names and 1 or 0) then why="Нет места"
                        elseif money<total then why="Нужно "..total.." зол."
                        elseif not rowFor(c,1) then why="Покупка недоступна"
                        else index=i break end
                    end
                end
            end
        end
        if not index then
            if #unknown>0 and (not why or why=="Карточка защищена") then why="Нет схемы · слоты "..table.concat(unknown,", ") end
            return stop(why or "Проверь номер карточки")
        end
        if not (Item and Item.IsCombineLocked and Item.GetPurchaseTime and Item.IsSellable and Item.GetCost and Player.PrepareUnitOrders and Enum.UnitOrder.DOTA_UNIT_ORDER_SET_ITEM_COMBINE_LOCK and Enum.UnitOrder.DOTA_UNIT_ORDER_SELL_ITEM) then return stop("Нет доступа к проверке вещей") end
        state={index=index,hero=hero,player=player,base=inv,initial=money,money=money,own={},phase="buy",k=1,start=os.clock(),time=GameRules.GetGameTime()}
    end
    local function issue(s,it,order)
        return Player.PrepareUnitOrders(s.player,order,nil,Vector(order==Enum.UnitOrder.DOTA_UNIT_ORDER_SET_ITEM_COMBINE_LOCK and 1 or 0,0,0),it,Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,s.hero,false,false,false,true,"hotab4_swap")
    end
    local function retryLock(s,obj)
        local hud=Panorama.GetPanelByName("DotaHud",false)
        if not valid(hud) then return end
        local js=[=[(function(hero,slot,item){
            if(Players.GetPlayerHeroEntityIndex(Players.GetLocalPlayer())!==hero ||
               Entities.GetItemInSlot(hero,slot)!==item)return;
            Game.PrepareUnitOrders({OrderType:dotaunitorder_t.DOTA_UNIT_ORDER_SET_ITEM_COMBINE_LOCK,
                AbilityIndex:item,TargetIndex:1,Position:[1,0,0],UnitIndex:hero,
                OrderIssuer:PlayerOrderIssuer_t.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,ShowEffects:false});
        })(]=]..Entity.GetIndex(s.hero)..","..obj.slot..","..obj.id..");"
        Engine.RunScript(js,hud)
    end
    local function activateRow(s,rowIndex,amount)
        local js=[=[(function(slot,idx,wanted,cost){
            var root=$.GetContextPanel().FindChildTraverse("CustomUIRoot");
            if(!root || !root.BHasClass("ShopIsOpen"))return;
            var box=root.FindChildTraverse("BasicItemsContainer");
            if(!box || slot>=box.GetChildCount())return;
            var card=box.GetChild(slot);
            if(!card || card.BHasClass("IsPinned") || card.BHasClass("Locked"))return;
            function find(p,id,d){
                if(!p || d>10)return null;
                if(p.id===id || p.BHasClass(id))return p;
                for(var j=0;j<p.GetChildCount();j++){var v=find(p.GetChild(j),id,d+1);if(v)return v;}
                return null;
            }
            var name=find(card,"BasicItemName",0),rows=card.FindChildTraverse("ItemComponentContainer");
            if(!name || String(name.text||"").replace(/<[^>]*>/g,"").trim().toLowerCase()!==wanted || !rows || idx>=rows.GetChildCount())return;
            var row=rows.GetChild(idx),gold=find(row,"BasicItemGoldLabel",0);
            if(!row || row.visible===false || row.enabled===false || row.BHasClass("Disabled") || row.BHasClass("Locked"))return;
            if(cost===0 && (!gold || !/^\s*0\s*$/.test(String(gold.text)) || !row.BHasClass("IsRecipe") || row.BHasClass("RecipeLocked")))return;
            if(gold && Number(String(gold.text||"").replace(/[^0-9]/g,""))!==cost)return;
            $.DispatchEvent("Activated",row,"mouse");
        })(]=]..s.index..","..rowIndex..","..string.format("%q",current)..","..amount..");"
        local hud=Panorama.GetPanelByName("DotaHud",false)
        if not valid(hud) or Engine.RunScript(js,hud)==false then return false end
        return true
    end
    local zeroRecipes={
        ["aghanim's scepter"]="item_recipe_ultimate_scepter",
        ["bloodstone"]="item_recipe_bloodstone",
        ["butterfly"]="item_recipe_butterfly",
        ["desolator"]="item_recipe_desolator",
        ["echo sabre"]="item_recipe_echo_sabre",
        ["eye of skadi"]="item_recipe_skadi",
        ["harpoon"]="item_recipe_harpoon",
        ["kaya and sange"]="item_recipe_kaya_and_sange",
        ["khanda"]="item_recipe_angels_demise",
        ["mage slayer"]="item_recipe_mage_slayer",
        ["mask of madness"]="item_recipe_mask_of_madness",
        ["moon shard"]="item_recipe_moon_shard",
        ["nullifier"]="item_recipe_nullifier",
        ["oblivion staff"]="item_recipe_oblivion_staff",
        ["orb of corrosion"]="item_recipe_orb_of_corrosion",
        ["pelt of the old wolf"]="item_recipe_pelt_of_the_old_wolf",
        ["perseverance"]="item_recipe_pers",
        ["radiance"]="item_recipe_radiance",
        ["ristul's devotion"]="item_recipe_ristuls_devotion",
        ["sange and yasha"]="item_recipe_sange_and_yasha",
        ["satanic"]="item_recipe_satanic",
        ["shadow blade"]="item_recipe_invis_sword",
        ["soul booster"]="item_recipe_soul_booster",
        ["vanguard"]="item_recipe_vanguard",
        ["vladmir's offering"]="item_recipe_vladmir",
        ["yasha and kaya"]="item_recipe_yasha_and_kaya",
    }
    local function freeRecipe(card)
        if locked(card) then return end
        local rows=card:FindChildTraverse("ItemComponentContainer")
        if not valid(rows) then return end
        local owned=0
        for i=0,rows:GetChildCount()-1 do
            local row=rows:GetChild(i)
            if valid(row) then
                if row:HasClass("IsRecipe") then
                    if owned==#names and price(row,0)==0 and not row:HasClass("Disabled")
                        and not row:HasClass("RecipeLocked") and not row:HasClass("Locked") then return i end
                    return
                end
                if not row:HasClass("OwnedItem") then return end
                owned=owned+1
            end
        end
    end
    local function tick()
        if requested then requested=false begin() end
        local s=state
        if not s then return end
        local now=os.clock()
        local box=shop()
        if not box or Heroes.GetLocal()~=s.hero or Players.GetLocal()~=s.player then return stop("Стоп · проверь инвентарь") end
        local card=box:GetChild(s.index)
        local gold=Player.GetTotalGold(s.player)
        local inv=inventory(s.hero)
        local k=s.k
        if s.phase=="sold" and not inv[s.own[k].id] and gold==s.money+costs[k] then
            s.own[k]=nil s.money=gold s.k=k+1 s.phase="sell"
            if costs[s.k]==0 and s.own[s.k] and not inv[s.own[s.k].id] then s.own[s.k]=nil end
            if s.k>#names or not s.own[s.k] then
                if gold~=s.initial then return stop("Проверь золото") end
                if s.complete then nextCheck=nil end
                if s.complete and valid(card) and scan(card,"ItemComponentContainer",0):find("%a") and title(card) and title(card)~=current then return stop("Заменено · золото возвращено") end
                return stop(s.reason or "Возврат · проверь лавку")
            end
            return
        end
        if now-s.start>7 or GameRules.GetGameTime()-s.time>7 then return stop("Таймаут · проверь вещи") end
        for id,v in pairs(s.base) do
            if not inv[id] or inv[id].item~=v.item or inv[id].name~=v.name then return stop("Инвентарь изменился") end
        end
        local fresh,unexpected,scroll
        local lastBuy=s.phase=="bought" and k==#names
        local finishing=lastBuy or s.phase=="waitCard" or s.complete
        local newTitle=finishing and title(card)
        local changed=newTitle and newTitle~="" and newTitle~=current
        for id,v in pairs(inv) do
            if not s.base[id] then
                local known=false
                for _,obj in pairs(s.own) do
                    if obj.id==id and obj.name==v.name and Item.GetPurchaseTime(v.item)==obj.time then
                        known=true
                        obj.item=v.item
                        break
                    end
                end
                if not known then
                    if s.phase=="bought" and not fresh and v.name==names[k] and v.slot<=8 then
                        fresh=v fresh.id=id
                    elseif finishing and (s.zeroSent or changed) and not scroll and v.name
                        and v.name==zeroRecipes[current] and v.slot<=8 and Item.GetCost(v.item)==0 then
                        scroll=v
                        scroll.id=id
                    else
                        unexpected=v
                    end
                end
            end
        end
        if unexpected then
            s.unstable=s.unstable or now
            if now-s.unstable<0.6 then show("Сверяю инвентарь") return end
            local name=tostring(unexpected.name or "?"):gsub("^item_","")
            local reason="Слот "..(unexpected.slot+1).." · "..name
            if Log then pcall(Log.Write,"[Swap] "..current.." "..s.phase.." "..reason.." expected "..tostring(names[k])) end
            return stop(reason)
        end
        s.unstable=nil
        local function halt(reason)
            return stop(reason..(s.own[1] and " · проверь вещи" or ""))
        end
        if s.phase=="sold" then return end
        if s.phase=="bought" then
            if fresh and gold==s.money-costs[k] then
                local purchased=Item.GetPurchaseTime(fresh.item)
                if not purchased or purchased<s.time-0.2 or purchased>GameRules.GetGameTime()+0.2 then return stop("Проверь время покупки") end
                fresh.time=purchased s.own[k]=fresh s.money=gold
                if k==1 then
                    s.phase="lock" s.sent=now show("Отключаю сборку")
                    if not Item.IsCombineLocked(fresh.item) then issue(s,fresh.item,Enum.UnitOrder.DOTA_UNIT_ORDER_SET_ITEM_COMBINE_LOCK) end
                elseif k==#names then
                    s.phase="waitCard" s.sent=now show("Жду смены карточки")
                else s.k=k+1 s.phase="buy" s.sent=now end
            elseif now-s.sent>1.3 then
                if not fresh and gold==s.money then return halt("Покупка не прошла") end
                return stop("Проверь покупку вручную")
            end
            return
        end
        if gold~=s.money then return stop("Изменилось золото · стоп") end
        if s.phase=="sell" then
            if not s.complete then return halt("Нет подтверждения") end
            local obj=s.own[k]
            local found=inv[obj.id]
            if not found or found.item~=obj.item or found.name~=names[k] or found.slot>8
                or NPC.GetItemByIndex(s.hero,found.slot)~=obj.item or Item.GetPurchaseTime(obj.item)~=obj.time
                or not Item.IsSellable(obj.item) or (Item.GetCost(obj.item)~=costs[k] and Item.GetCost(obj.item)~=baseCosts[k] and not (names[k]=="item_headdress" and Item.GetCost(obj.item)==425)) then return stop("Проверь продажу вручную") end
            s.phase="sold"
            show("Возврат · "..k)
            issue(s,obj.item,Enum.UnitOrder.DOTA_UNIT_ORDER_SELL_ITEM)
            return
        end
        if s.own[1] then
            if not inv[s.own[1].id] then return stop("Проверь первый предмет") end
            if not Item.IsCombineLocked(s.own[1].item) then
                if s.phase=="lock" and not s.cancel then
                    if now-s.sent>=0.65 and not s.retried then
                        s.retried=true
                        show("Жду блокировки сборки")
                        pcall(retryLock,s,s.own[1])
                    end
                    if now-s.sent<2.8 then return end
                end
                return halt("Сборка включена")
            end
            if s.phase=="lock" then
                show("Сборка отключена")
                s.phase="buy" s.k=2 s.sent=now return
            end
            if s.phase=="waitCard" then
                if now-s.sent<0.12 then return end
                local changed=title(card)
                if not changed or changed=="" or changed==current then
                    if changed==current and #parts==#names and not s.zeroSent and not s.cancel then
                        local idx=freeRecipe(card)
                        if idx then
                            for j=1,#names do
                                local obj=s.own[j]
                                if not obj or not inv[obj.id] or inv[obj.id].item~=obj.item then return halt("Состав изменился") end
                            end
                            s.zeroSent=true s.sent=now
                            show("Рецепт за 0")
                            if not activateRow(s,idx,0) then return halt("Нет нажатия за 0") end
                            return
                        end
                    end
                    if now-s.sent<1.6 then return end
                    if s.zeroSent then return halt("Нет ответа на рецепт") end
                    return halt("Нет смены карточки")
                end
                for j=1,#names do
                    local obj=s.own[j]
                    local v=obj and inv[obj.id]
                    if not v or v.item~=obj.item or v.name~=names[j] or v.slot>8
                        or Item.GetPurchaseTime(v.item)~=obj.time or not Item.IsSellable(v.item) then
                        return halt("Состав изменился")
                    end
                end
                if scroll and s.zeroSent and Item.IsSellable(scroll.item) then
                    local t=Item.GetPurchaseTime(scroll.item)
                    if t and t>=s.time-0.2 and t<=GameRules.GetGameTime()+0.2 then
                        scroll.time=t
                        local n=#names+1
                        names[n]=scroll.name costs[n]=0 baseCosts[n]=0 s.own[n]=scroll
                    end
                end
                s.complete=true s.k=1 s.phase="sell"
                show("Карточка сменилась")
                return
            end
        end
        for j=1,k-1 do
            if not s.own[j] or not inv[s.own[j].id] then return stop("Компонент исчез · стоп") end
        end
        if s.cancel then return halt("Замена отключена") end
        local row,rowIndex=rowFor(card,k)
        if not row then
            if s.sent and now-s.sent<1.4 then return end
            return halt("Нет строки "..k)
        end
        s.phase="bought" s.sent=now
        show("Покупка · "..k.." из "..#names)
        if not activateRow(s,rowIndex,costs[k]) then return halt("Не удалось нажать") end
    end
    local function requestSwap()
        if master:Get() and not state and not requested then requested=true show("Проверяю лавку") end
    end
    local btn=group:Button("Заменить один раз",requestSwap,false,1.0)
    local swapKey=group:Bind("Клавиша замены",Enum.ButtonCode.KEY_F6,"\u{f11c}")
    swapKey:ToolTip("Одна замена за нажатие при открытой лавке и закрытом меню Umbrella.")
    local held=nil
    local function pollKey()
        local down=not not swapKey:IsDown()
        local pressed=down and held==false
        held=down
        if not pressed or not master:Get() or state or requested or Menu.Opened() then return end
        if shop() then requestSwap() end
    end
    btn:ToolTip("Одна попытка даже без целей. Автовыбор берёт первую подходящую незакреплённую карточку. Отключи автозакуп. Не закрывай лавку и не трогай вещи до завершения. При сбое до смены карточки компоненты остаются в инвентаре. Возможны расходы.")
    local guideOK,updateBuild=pcall(makeGuide)
    if not guideOK and Log then Log.Write(tostring(updateBuild)) end
    local previous
    local function toggle()
        local enabled=master:Get()
        if not enabled then
            requested=false releases={} attempts={}
            if state then state.cancel=true end
        end
        if previous~=enabled then
            previous=enabled
            for _,control in ipairs({filter,status,picker,selected,clear,pin,source,info,label,btn,swapKey}) do
                pcall(function() control:Visible(enabled or state~=nil) end)
            end
            lastPin=nil nextCheck=nil
            if enabled and not state then show("Замена по кнопке") end
        end
        return enabled or state~=nil
    end
    master:SetCallback(toggle)
    toggle()
    return function()
        local enabled=toggle()
        pcall(pollKey)
        if guideOK then pcall(updateBuild,master:Get()) end
        if not enabled then return end
        if state and state.cancel then previous=nil end
        if not state then
            local ok,result=pcall(refresh,requested)
            if not ok or result==false then if requested then show("Ошибка фильтра") end requested=false return end
            if not requested then local success=pcall(watch) if not success then info:ForceLocalization("Ошибка чтения лавки") end return end
        end
        local ok,err=pcall(tick)
        if not ok then stop("Сбой · проверь инвентарь") if Log then Log.Write("[Swap] "..tostring(err)) end end
    end
end
local ok,poll=pcall(setupSwap)
if ok then
    local prev=combo.OnFrame
    combo.OnFrame=function(...) if prev then prev(...) end poll() end
elseif Log then Log.Write(tostring(poll)) end
end
return combo
