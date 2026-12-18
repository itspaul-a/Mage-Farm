local _, MF = ...

-- Complete catalog of Classic & WoW Forever dungeons/wings.
-- Ordering roughly follows level progression for the Dungeon Picker.
MF.DUNGEONS = {
    {
        key = "Ragefire Chasm",
        name = "Ragefire Chasm",
        short = "RFC",
        levels = "13-18",
        category = "Classic",
        instanceID = 389,
        icon = "Interface\\Icons\\Spell_Fire_LavaSpawn",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenRagefireChasm",
        texCoord = { 0.02, 0.98, 0.25, 0.82 },
        mageTip = "Early Horde cloth & vendor trash pulls.",
    },
    {
        key = "Hall of Thanes",
        name = "Hall of Thanes",
        short = "HoT",
        levels = "13-20",
        category = "Forever",
        instanceID = 3065,
        icon = "Interface\\Icons\\INV_Hammer_04",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\HallOfThanes.tga",
        texCoord = { 0.03, 0.97, 0.05, 0.95 },
        mageTip = "WoW Forever dungeon beneath Ironforge.",
    },
    {
        key = "Wailing Caverns",
        name = "Wailing Caverns",
        short = "WC",
        levels = "15-24",
        category = "Classic",
        instanceID = 43,
        icon = "Interface\\Icons\\Spell_Nature_Purge",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenWailingCaverns",
        texCoord = { 0.02, 0.98, 0.25, 0.82 },
        mageTip = "Deviate Scales, Silk/Wool Cloth & BoE greens.",
    },
    {
        key = "The Deadmines",
        name = "The Deadmines",
        short = "DM",
        levels = "17-26",
        category = "Classic",
        instanceID = 36,
        icon = "Interface\\Icons\\INV_Misc_Bag_10",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenDeadmines",
        texCoord = { 0.02, 0.98, 0.25, 0.82 },
        mageTip = "Linen/Wool Cloth & quick Defias pulls.",
    },
    {
        key = "Ruins of Lordaeron",
        name = "Ruins of Lordaeron",
        short = "RoL",
        levels = "18-26",
        category = "Forever",
        instanceID = 2999,
        icon = "Interface\\Icons\\INV_Crown_01",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\RuinsOfLordaeron.tga",
        texCoord = { 0.03, 0.97, 0.05, 0.95 },
        mageTip = "WoW Forever dungeon in Tirisfal Glades.",
    },
    {
        key = "Shadowfang Keep",
        name = "Shadowfang Keep",
        short = "SFK",
        levels = "20-28",
        category = "Classic",
        instanceID = 33,
        icon = "Interface\\Icons\\Spell_Shadow_ChillTouch",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenShadowFangKeep",
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        mageTip = "Twink BoEs (Shadowfang, Assassin's Blade) & Wool/Silk.",
    },
    {
        key = "Blackfathom Deeps",
        name = "Blackfathom Deeps",
        short = "BFD",
        levels = "20-30",
        category = "Classic",
        instanceID = 48,
        icon = "Interface\\Icons\\Spell_Frost_ChillingArmor",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenBlackFathomDeeps",
        texCoord = { 0.02, 0.98, 0.25, 0.82 },
        mageTip = "Naga pearls, clams & low-level BoEs.",
    },
    {
        key = "The Stockade",
        name = "The Stockade",
        short = "Stocks",
        levels = "22-30",
        category = "Classic",
        instanceID = 34,
        icon = "Interface\\Icons\\INV_Misc_Key_03",
        art = 131870,
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        popular = true,
        mageTip = "Ultra-fast Wool Cloth, vendor greys & boost runs.",
    },
    {
        key = "Excavation Site: Wetlands",
        name = "Excavation Site: Wetlands",
        short = "Exca",
        levels = "24-32",
        category = "Forever",
        instanceID = 2998,
        icon = "Interface\\Icons\\INV_Pick_02",
        art = 7963777,
        texCoord = { 0.066, 0.934, 0.17, 0.83 },
        mageTip = "WoW Forever dungeon in Wetlands.",
    },
    {
        key = "City of Dalaran",
        name = "City of Dalaran",
        short = "Dala",
        levels = "25-33",
        category = "Forever",
        instanceID = 2959,
        icon = "Interface\\Icons\\Spell_Arcane_TeleportDalaran",
        art = 7963775,
        texCoord = { 0.00, 1.00, 0.12, 0.88 },
        mageTip = "WoW Forever arcane dungeon in Hillsbrad.",
    },
    {
        key = "Gnomeregan",
        name = "Gnomeregan",
        short = "Gnomer",
        levels = "25-35",
        category = "Classic",
        instanceID = 90,
        icon = "Interface\\Icons\\INV_Misc_Gear_01",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenGnomeregan",
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        mageTip = "Fused Wiring, Silk Cloth & BoEs.",
    },
    {
        key = "Razorfen Kraul",
        name = "Razorfen Kraul",
        short = "RFK",
        levels = "27-37",
        category = "Classic",
        instanceID = 47,
        icon = "Interface\\Icons\\INV_Misc_Bone_ElfSkull_01",
        art = 131865,
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        mageTip = "Briarthorn/Silk & Corpsemaker/twink BoEs.",
    },
    {
        key = "Scarlet Monastery: Graveyard",
        name = "Scarlet Monastery: Graveyard",
        short = "SM GY",
        levels = "28-36",
        category = "Classic",
        instanceID = 189,
        wingMapID = 302,
        icon = "Interface\\Icons\\Spell_Shadow_RaiseDead",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenScarletMonastery2",
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        popular = true,
        mageTip = "Grave Moss, Silk Cloth & fast courtyard AoE pulls.",
    },
    {
        key = "Scarlet Monastery: Library",
        name = "Scarlet Monastery: Library",
        short = "SM Lib",
        levels = "31-39",
        category = "Classic",
        instanceID = 189,
        wingMapID = 303,
        icon = "Interface\\Icons\\INV_Misc_Book_07",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenScarletMonastery2",
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        popular = true,
        mageTip = "Steady Silk Cloth, vendor weapons & Arcane/Frost greens.",
    },
    {
        key = "Scarlet Monastery: Armory",
        name = "Scarlet Monastery: Armory",
        short = "SM Arm",
        levels = "34-42",
        category = "Classic",
        instanceID = 189,
        wingMapID = 304,
        icon = "Interface\\Icons\\INV_Helmet_06",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenScarletMonastery",
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        popular = true,
        mageTip = "Iconic 2-pull mage farm: Silk/Mageweave & vendor mail.",
    },
    {
        key = "Scarlet Monastery: Cathedral",
        name = "Scarlet Monastery: Cathedral",
        short = "SM Cath",
        levels = "36-45",
        category = "Classic",
        instanceID = 189,
        wingMapID = 305,
        icon = "Interface\\Icons\\INV_Helmet_52",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenScarletMonastery",
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        popular = true,
        mageTip = "Huge courtyard pull: raw silver, Silk/Mageweave & vendor drops.",
    },
    {
        key = "Razorfen Downs",
        name = "Razorfen Downs",
        short = "RFD",
        levels = "35-45",
        category = "Classic",
        instanceID = 129,
        icon = "Interface\\Icons\\Spell_Frost_IceShock",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenRazorfenDowns",
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        mageTip = "Small Radiant Shards, Grave Moss & Mageweave.",
    },
    {
        key = "Uldaman",
        name = "Uldaman",
        short = "Ulda",
        levels = "38-48",
        category = "Classic",
        instanceID = 70,
        icon = "Interface\\Icons\\INV_Staff_13",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenUldaman",
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        mageTip = "Mageweave, rare recipes & Papal Fez/Pendulum hunting.",
    },
    {
        key = "Zul'Farrak",
        name = "Zul'Farrak",
        short = "ZF",
        levels = "42-52",
        category = "Classic",
        instanceID = 209,
        icon = "Interface\\Icons\\INV_Misc_Head_Troll_01",
        art = "Interface\\Glues\\LoadingScreens\\LoadScreenZulFarrak",
        texCoord = { 0.02, 0.98, 0.24, 0.82 },
        popular = true,
        mageTip = "Premier 42-54+ solo mage farm: Graveyard zombies -> raw gold + Mageweave.",
    },
    {
        key = "The Drowned City",
        name = "The Drowned City",
        short = "Drowned",
        levels = "43-50",
        category = "Forever",
        instanceID = 2970,
        icon = "Interface\\Icons\\Spell_Frost_SummonWaterElemental",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\DrownedCityHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        mageTip = "WoW Forever sunken city dungeon.",
    },
    {
        key = "Krol'dok Stronghold",
        name = "Krol'dok Stronghold",
        short = "Kroldok",
        levels = "45-53",
        category = "Forever",
        instanceID = 3039,
        icon = "Interface\\Icons\\INV_Axe_09",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\KroldokHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        mageTip = "WoW Forever stronghold dungeon.",
    },
    {
        key = "Maraudon",
        name = "Maraudon",
        short = "Mara",
        levels = "45-55",
        category = "Classic",
        instanceID = 349,
        icon = "Interface\\Icons\\INV_Misc_Gem_Pearl_04",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\MaraudonHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        popular = true,
        mageTip = "High-cap AoE pulls, Ghost Mushrooms & Elemental Earth.",
    },
    {
        key = "Sunken Temple",
        name = "Sunken Temple",
        short = "ST",
        levels = "48-56",
        category = "Classic",
        instanceID = 109,
        icon = "Interface\\Icons\\INV_Misc_Head_Dragon_Green",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\SunkenTempleHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        popular = true,
        mageTip = "Whelp/troll AoE packs, Mageweave & vendor greens.",
    },
    {
        key = "Alcaz Prison",
        name = "Alcaz Prison",
        short = "Alcaz",
        levels = "50-58",
        category = "Forever",
        instanceID = 2994,
        icon = "Interface\\Icons\\INV_Misc_Key_14",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\AlcazPrisonHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        mageTip = "WoW Forever prison dungeon off Dustwallow.",
    },
    {
        key = "Blackmaw Hold",
        name = "Blackmaw Hold",
        short = "Blackmaw",
        levels = "52-60",
        category = "Forever",
        instanceID = 2974,
        icon = "Interface\\Icons\\INV_Misc_MonsterFang_01",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\BlackmawHoldHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        mageTip = "WoW Forever high-level hold dungeon.",
    },
    {
        key = "Shaper's Terrace",
        name = "Shaper's Terrace",
        short = "Shaper's",
        levels = "55-60",
        category = "Forever",
        instanceID = 3001,
        icon = "Interface\\Icons\\INV_Misc_Orb_05",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\ShapersTerraceHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        mageTip = "WoW Forever endgame dungeon.",
    },
    {
        key = "Blackrock Depths",
        name = "Blackrock Depths",
        short = "BRD",
        levels = "52-60",
        category = "Classic",
        instanceID = 230,
        icon = "Interface\\Icons\\Spell_Fire_Fireball02",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\BlackrockDepthsHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        popular = true,
        mageTip = "Dwarf/Arena/Coffer AoE runs: Runecloth, Dark Iron & raw silver.",
    },
    {
        key = "Dire Maul: East",
        name = "Dire Maul: East",
        short = "DM:E",
        levels = "54-60",
        category = "Classic",
        instanceID = 429,
        icon = "Interface\\Icons\\Spell_Nature_Thorns",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\DireMaulHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        popular = true,
        mageTip = "Lasher AoE farm: Dreamfoil, Gromsblood, Living Essence & vendor greys.",
    },
    {
        key = "Dire Maul: West",
        name = "Dire Maul: West",
        short = "DM:W",
        levels = "56-60",
        category = "Classic",
        instanceID = 429,
        icon = "Interface\\Icons\\Spell_Arcane_Arcane01",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\DireMaulWestHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        mageTip = "Highborne/Tendris AoE & Ace/Libram drops.",
    },
    {
        key = "Dire Maul: North",
        name = "Dire Maul: North",
        short = "DM:N",
        levels = "56-60",
        category = "Classic",
        instanceID = 429,
        icon = "Interface\\Icons\\INV_Crown_02",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\DireMaulNorthHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        popular = true,
        mageTip = "Gordok hyena/ogre pulls, Major Mana Pots & Tribute vendor loot.",
    },
    {
        key = "Lower Blackrock Spire",
        name = "Lower Blackrock Spire",
        short = "LBRS",
        levels = "55-60",
        category = "Classic",
        instanceID = 229,
        icon = "Interface\\Icons\\INV_Misc_Head_Orc_01",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\BlackrockSpireHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        mageTip = "Runecloth, Firewater/gem drops & Highborne/Orc packs.",
    },
    {
        key = "Upper Blackrock Spire",
        name = "Upper Blackrock Spire",
        short = "UBRS",
        levels = "58-60",
        category = "Classic",
        instanceID = 229,
        icon = "Interface\\Icons\\INV_Misc_Head_Dragon_Black",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\UpperBlackrockSpireHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        mageTip = "Dragonkin/Blackhand BoEs, Flask recipes & Runecloth.",
    },
    {
        key = "Scholomance",
        name = "Scholomance",
        short = "Scholo",
        levels = "57-60",
        category = "Classic",
        instanceID = 289,
        icon = "Interface\\Icons\\INV_Misc_Bone_Skull_01",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\ScholomanceHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        popular = true,
        mageTip = "Dark Runes, Runecloth & Scourge Stone vendor/rep value.",
    },
    {
        key = "Stratholme: Living",
        name = "Stratholme: Living",
        short = "Strat Live",
        levels = "58-60",
        category = "Classic",
        instanceID = 329,
        icon = "Interface\\Icons\\Spell_Holy_Purify",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\StratholmeHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        popular = true,
        mageTip = "Righteous Orbs, Runecloth & Crimson vendor weapons.",
    },
    {
        key = "Stratholme: Undead",
        name = "Stratholme: Undead",
        short = "Strat UD",
        levels = "58-60",
        category = "Classic",
        instanceID = 329,
        icon = "Interface\\Icons\\Spell_Shadow_DeathCoil",
        art = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\StratholmeUndeadHome.tga",
        texCoord = { 0, 1, 0.06, 0.94 },
        popular = true,
        mageTip = "Ziggurat/Abom pulls, Runecloth, Dark Runes & Argent rep.",
    },
}

MF.DUNGEON_BY_KEY = {}
MF.INSTANCE_ID_TO_KEY = {}

for _, info in ipairs(MF.DUNGEONS) do
    MF.DUNGEON_BY_KEY[info.key] = info
    if info.instanceID and not info.wingMapID then
        -- Multi-wing instances (189, 429, 229, 329) are handled explicitly below.
        if info.instanceID ~= 189 and info.instanceID ~= 429 and info.instanceID ~= 229 and info.instanceID ~= 329 then
            MF.INSTANCE_ID_TO_KEY[info.instanceID] = info.key
        end
    end
end

local SCARLET_MAPS = {
    [302] = "Scarlet Monastery: Graveyard",
    [303] = "Scarlet Monastery: Library",
    [304] = "Scarlet Monastery: Armory",
    [305] = "Scarlet Monastery: Cathedral",
}

local SUBZONE_TO_WING = {
    -- Scarlet Monastery
    ["chamber of atonement"] = "Scarlet Monastery: Graveyard",
    ["forlorn cloister"] = "Scarlet Monastery: Graveyard",
    ["honor's tomb"] = "Scarlet Monastery: Graveyard",
    ["huntsman's cloister"] = "Scarlet Monastery: Library",
    ["gallery of treasures"] = "Scarlet Monastery: Library",
    ["athenaeum"] = "Scarlet Monastery: Library",
    ["training grounds"] = "Scarlet Monastery: Armory",
    ["footman's armory"] = "Scarlet Monastery: Armory",
    ["crusader's armory"] = "Scarlet Monastery: Armory",
    ["hall of champions"] = "Scarlet Monastery: Armory",
    ["chapel gardens"] = "Scarlet Monastery: Cathedral",
    ["crusader's chapel"] = "Scarlet Monastery: Cathedral",
    -- Dire Maul
    ["warpwood quarter"] = "Dire Maul: East",
    ["the hidden reach"] = "Dire Maul: East",
    ["the conservatory"] = "Dire Maul: East",
    ["the shrine of eldretharr"] = "Dire Maul: East",
    ["capital gardens"] = "Dire Maul: West",
    ["court of the highborne"] = "Dire Maul: West",
    ["prison of immol'thar"] = "Dire Maul: West",
    ["the athenaeum"] = "Dire Maul: West",
    ["gordok commons"] = "Dire Maul: North",
    ["the gordok commons"] = "Dire Maul: North",
    ["halls of destruction"] = "Dire Maul: North",
    -- Blackrock Spire
    ["hordemar city"] = "Lower Blackrock Spire",
    ["tazz'alaor"] = "Lower Blackrock Spire",
    ["skitterweb tunnels"] = "Lower Blackrock Spire",
    ["mok'doom"] = "Lower Blackrock Spire",
    ["the storehouse"] = "Lower Blackrock Spire",
    ["halycon's lair"] = "Lower Blackrock Spire",
    ["chamber of battle"] = "Lower Blackrock Spire",
    ["the burning shrine"] = "Lower Blackrock Spire",
    ["hall of binding"] = "Upper Blackrock Spire",
    ["the rookery"] = "Upper Blackrock Spire",
    ["hall of blackhand"] = "Upper Blackrock Spire",
    ["blackrock stadium"] = "Upper Blackrock Spire",
    ["dragonspire hall"] = "Upper Blackrock Spire",
    ["the beast's lair"] = "Upper Blackrock Spire",
    ["spire throne"] = "Upper Blackrock Spire",
    ["the furnace"] = "Upper Blackrock Spire",
    -- Stratholme
    ["king's square"] = "Stratholme: Living",
    ["market row"] = "Stratholme: Living",
    ["crusaders' square"] = "Stratholme: Living",
    ["festival lane"] = "Stratholme: Living",
    ["the scarlet bastion"] = "Stratholme: Living",
    ["the hall of lights"] = "Stratholme: Living",
    ["the hoard"] = "Stratholme: Living",
    ["the crimson throne"] = "Stratholme: Living",
    ["elders' square"] = "Stratholme: Undead",
    ["the gauntlet"] = "Stratholme: Undead",
    ["slaughter square"] = "Stratholme: Undead",
    ["the slaughter house"] = "Stratholme: Undead",
}

local DEFAULT_WINGS = {
    [189] = "Scarlet Monastery: Cathedral",
    [429] = "Dire Maul: East",
    [229] = "Lower Blackrock Spire",
    [329] = "Stratholme: Undead",
}

local function TextureExists(path)
    if type(path) == "number" then
        return true
    end
    if type(path) ~= "string" or path == "" then
        return false
    end
    if path:find("ForeverDungeonJournal", 1, true) then
        return _G.ForeverDungeonJournal_NS ~= nil
    end
    if type(GetFileIDFromPath) == "function" then
        local ok, id = pcall(GetFileIDFromPath, path)
        if ok and id then return true end
        -- Addon textures may not resolve via GetFileIDFromPath in all clients; trust Interface\Glues check via GetFileIDFromPath.
        if path:find("LoadScreen", 1, true) then
            return false
        end
    end
    return true
end

function MF.GetDungeonArt(dungeonKey)
    local info = MF.DUNGEON_BY_KEY[dungeonKey]
    if not info then
        return "Interface\\Icons\\INV_Misc_QuestionMark", { 0.08, 0.92, 0.08, 0.92 }
    end

    -- 1. Prefer ForeverDungeonJournal's high-res home art if loaded.
    local fdj = _G.ForeverDungeonJournal_NS
    if fdj and type(fdj.DUNGEON_HOME_ART) == "table" and fdj.DUNGEON_HOME_ART[dungeonKey] then
        local tex = fdj.DUNGEON_HOME_ART[dungeonKey]
        local tc = (type(fdj.DUNGEON_HOME_TEXCOORD) == "table" and fdj.DUNGEON_HOME_TEXCOORD[dungeonKey]) or { 0, 1, 0.06, 0.94 }
        return tex, tc
    end

    -- 2. Built-in loading screen or FileID fallback.
    if info.art and TextureExists(info.art) then
        return info.art, info.texCoord or { 0.02, 0.98, 0.24, 0.82 }
    end

    -- 3. Guaranteed spell/item icon fallback.
    return info.icon or "Interface\\Icons\\Spell_Frost_FrostBolt02", { 0.08, 0.92, 0.08, 0.92 }
end

function MF.ResolveCurrentInstance()
    if type(IsInInstance) ~= "function" then return nil end
    local okIn, inInstance, instanceType = pcall(IsInInstance)
    inInstance = okIn and (inInstance == true or inInstance == 1)
    instanceType = MF.PlainString(instanceType)
    if not inInstance then return nil end
    if instanceType and instanceType ~= "party" and instanceType ~= "raid" then
        return nil
    end

    local name, _, _, _, _, _, _, instanceID = GetInstanceInfo()
    name = MF.PlainString(name)
    instanceID = MF.PlainNumber(instanceID)

    local subzone = MF.PlainString(GetSubZoneText and GetSubZoneText())
    local subLower = subzone and subzone:lower() or nil

    -- Check multi-wing dungeons first.
    if instanceID == 189 then
        local mapID = C_Map and C_Map.GetBestMapForUnit and MF.PlainNumber(C_Map.GetBestMapForUnit("player"))
        if mapID and SCARLET_MAPS[mapID] then
            return SCARLET_MAPS[mapID], instanceID, true
        end
        if subLower and SUBZONE_TO_WING[subLower] then
            return SUBZONE_TO_WING[subLower], instanceID, true
        end
        return DEFAULT_WINGS[189], instanceID, false
    elseif instanceID == 429 or instanceID == 229 or instanceID == 329 then
        if subLower and SUBZONE_TO_WING[subLower] then
            return SUBZONE_TO_WING[subLower], instanceID, true
        end
        return DEFAULT_WINGS[instanceID], instanceID, false
    end

    if instanceID and MF.INSTANCE_ID_TO_KEY[instanceID] then
        return MF.INSTANCE_ID_TO_KEY[instanceID], instanceID, true
    end

    -- Fallback by exact name match for custom/unmapped instances.
    if name then
        if MF.DUNGEON_BY_KEY[name] then
            return name, instanceID, true
        end
        local lower = name:lower()
        for _, info in ipairs(MF.DUNGEONS) do
            if info.name:lower() == lower then
                return info.key, instanceID, true
            end
        end
        -- Fallback: track any unrecognized WoW Forever party/raid instance by its live name.
        return name, instanceID, true
    end

    return nil, instanceID, false
end

function MF.IsMultiWingGroup(keyA, keyB)
    local a = MF.DUNGEON_BY_KEY[keyA]
    local b = MF.DUNGEON_BY_KEY[keyB]
    return a and b and a.instanceID and a.instanceID == b.instanceID
end
