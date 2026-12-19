local ADDON_NAME, MF = ...
if type(MF) ~= "table" then
    MF = _G.MageFarm_NS or {}
end
_G.MageFarm_NS = MF

MF.ADDON_NAME = ADDON_NAME or "MageFarm"
MF.VERSION = "1.0.0"

local GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t"
local SILVER_ICON = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t"
local COPPER_ICON = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t"

function MF.Plain(v)
    if type(issecretvalue) == "function" and issecretvalue(v) then
        return nil
    end
    if type(canaccessvalue) == "function" and not canaccessvalue(v) then
        return nil
    end
    return v
end

function MF.PlainString(v)
    v = MF.Plain(v)
    if type(v) == "string" and v ~= "" then
        return v
    end
    return nil
end

function MF.PlainNumber(v)
    v = MF.Plain(v)
    if type(v) == "number" then
        return v
    end
    return tonumber(v)
end

function MF.Now()
    if type(GetServerTime) == "function" then
        local t = MF.PlainNumber(GetServerTime())
        if t and t > 0 then return t end
    end
    return time()
end

function MF.Clock()
    if type(GetTime) == "function" then
        return MF.PlainNumber(GetTime()) or 0
    end
    return 0
end

function MF.Print(msg)
    print("|cff3fc7ebMage|r|cffffd100Farm:|r " .. tostring(msg))
end

function MF.CharacterKey()
    local name = MF.PlainString(UnitName and UnitName("player")) or "Mage"
    local realm = MF.PlainString(GetRealmName and GetRealmName()) or "Forever"
    return name .. "-" .. realm
end

function MF.Round(num)
    num = tonumber(num) or 0
    if num >= 0 then
        return math.floor(num + 0.5)
    end
    return math.ceil(num - 0.5)
end

function MF.FormatDuration(seconds, alwaysHours)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    if h > 0 or alwaysHours then
        return string.format("%d:%02d:%02d", h, m, s)
    end
    return string.format("%02d:%02d", m, s)
end

function MF.FormatCoins(copper, compact)
    copper = MF.Round(copper)
    local neg = copper < 0
    copper = math.abs(copper)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local prefix = neg and "|cffff6b6b-|r" or ""

    if compact then
        if g >= 100 then
            return string.format("%s|cffffd100%d|r%s", prefix, g, GOLD_ICON)
        elseif g > 0 then
            local tenths = math.floor((copper % 10000) / 1000)
            if tenths > 0 then
                return string.format("%s|cffffd100%d.%d|r%s", prefix, g, tenths, GOLD_ICON)
            end
            return string.format("%s|cffffd100%d|r%s", prefix, g, GOLD_ICON)
        elseif s > 0 then
            return string.format("%s|cffd8dde6%d|r%s", prefix, s, SILVER_ICON)
        else
            return string.format("%s|cffd98a5f%d|r%s", prefix, c, COPPER_ICON)
        end
    end

    if g > 0 then
        return string.format("%s|cffffd100%d|r%s |cffd8dde6%02d|r%s", prefix, g, GOLD_ICON, s, SILVER_ICON)
    elseif s > 0 then
        return string.format("%s|cffd8dde6%d|r%s |cffd98a5f%02d|r%s", prefix, s, SILVER_ICON, c, COPPER_ICON)
    end
    return string.format("%s|cffd98a5f%d|r%s", prefix, c, COPPER_ICON)
end

function MF.FormatCoinsText(copper)
    copper = MF.Round(copper)
    local neg = copper < 0
    copper = math.abs(copper)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local prefix = neg and "-" or ""
    if g > 0 then
        return string.format("%s%dg %02ds", prefix, g, s)
    elseif s > 0 then
        return string.format("%s%ds %02dc", prefix, s, c)
    end
    return string.format("%s%dc", prefix, c)
end

function MF.FormatAgo(epoch)
    epoch = tonumber(epoch)
    if not epoch or epoch <= 0 then return "Never" end
    local diff = math.max(0, MF.Now() - epoch)
    if diff < 60 then return "just now" end
    if diff < 3600 then return string.format("%dm ago", math.floor(diff / 60)) end
    if diff < 86400 then return string.format("%dh ago", math.floor(diff / 3600)) end
    if diff < 86400 * 7 then return string.format("%dd ago", math.floor(diff / 86400)) end
    return date("%m/%d/%y", epoch)
end

-- Simple internal callback bus so tracker/lockout modules never hard-depend on UI frames.
MF._callbacks = MF._callbacks or {}

function MF:RegisterCallback(eventName, fn)
    if type(eventName) ~= "string" or type(fn) ~= "function" then return end
    self._callbacks[eventName] = self._callbacks[eventName] or {}
    table.insert(self._callbacks[eventName], fn)
end

function MF:FireCallback(eventName, ...)
    local list = self._callbacks[eventName]
    if not list then return end
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn, ...)
        if not ok and geterrorhandler then
            geterrorhandler()(err)
        end
    end
end

local DEFAULT_SELECTED = {
    ["Zul'Farrak"] = true,
    ["Scarlet Monastery: Cathedral"] = true,
    ["Scarlet Monastery: Armory"] = true,
    ["Maraudon"] = true,
    ["Dire Maul: East"] = true,
    ["Blackrock Depths"] = true,
}

local function CopyDefaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then
                dst[k] = {}
            end
            CopyDefaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

function MF.InitDB()
    if type(_G.MageFarmDB) ~= "table" then _G.MageFarmDB = {} end
    if type(_G.MageFarmCharDB) ~= "table" then _G.MageFarmCharDB = {} end

    local db = _G.MageFarmDB
    if type(db.selectedDungeons) ~= "table" then
        db.selectedDungeons = {}
        for k, v in pairs(DEFAULT_SELECTED) do
            db.selectedDungeons[k] = v
        end
    end
    if type(db.runs) ~= "table" then db.runs = {} end
    if type(db.lockouts) ~= "table" then db.lockouts = {} end
    if type(db.dungeonGoals) ~= "table" then db.dungeonGoals = {} end
    db.nextRunID = tonumber(db.nextRunID) or 1

    CopyDefaults(db, {
        globalGoal = {
            name = "Epic Mount Fund",
            targetCopper = 1000 * 10000,
            mode = "farmed", -- "farmed" (total tracked farm profit) or "wallet" (current character gold)
        },
        settings = {
            useAHPricing = true,
            ahSource = "auto", -- "auto", "auctionator", "tsm", "vendor"
            hudMode = "instance", -- "instance", "always", "manual"
            hudLocked = false,
            playSounds = true,
            showToast = true,
            scope = "char", -- "char" or "all"
            minimapAngle = 215,
            minimapHidden = false,
        },
    })

    local cdb = _G.MageFarmCharDB
    CopyDefaults(cdb, {
        hudPos = { point = "TOPRIGHT", relPoint = "TOPRIGHT", x = -28, y = -220 },
        mainPos = { point = "CENTER", relPoint = "CENTER", x = 0, y = 20 },
    })

    MF.db = db
    MF.charDB = cdb
    MF.sessionStart = MF.Now()
    MF.sessionStats = {
        runs = 0,
        failedRuns = 0,
        rawGold = 0,
        itemValue = 0,
        repairCost = 0,
        insideSeconds = 0,
        deaths = 0,
    }
end

function MF.IsDungeonSelected(dungeonKey)
    return dungeonKey ~= nil
        and MF.db ~= nil
        and type(MF.db.selectedDungeons) == "table"
        and MF.db.selectedDungeons[dungeonKey] == true
end

function MF.GetScopeRuns(dungeonKey)
    local all = (MF.db and MF.db.runs and MF.db.runs[dungeonKey]) or {}
    local scope = MF.db and MF.db.settings and MF.db.settings.scope or "char"
    if scope == "all" then
        return all
    end
    local charKey = MF.CharacterKey()
    local filtered = {}
    for _, run in ipairs(all) do
        if run.charKey == charKey then
            filtered[#filtered + 1] = run
        end
    end
    return filtered
end

function MF.GetAllScopedRuns()
    local out = {}
    if not (MF.db and MF.db.runs) then return out end
    local scope = MF.db.settings and MF.db.settings.scope or "char"
    local charKey = MF.CharacterKey()
    for _, list in pairs(MF.db.runs) do
        for _, run in ipairs(list) do
            if scope == "all" or run.charKey == charKey then
                out[#out + 1] = run
            end
        end
    end
    return out
end
