local _, MF = ...

MF.Pricing = {}

local function GetItemInfoCompat(item)
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(item)
    end
    if GetItemInfo then
        return GetItemInfo(item)
    end
end

local function GetItemIDFromLink(link)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("item:(%d+)"))
end

-- Build localized loot & money chat patterns once at load time.
local function BuildLootPattern(fmt, hasQty)
    if type(fmt) ~= "string" or fmt == "" then return nil end
    local esc = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    if hasQty then
        esc = esc:gsub("%%%%1%$s", "(.+)")
        esc = esc:gsub("%%%%2%$d", "(%%d+)")
        esc = esc:gsub("%%%%s", "(.+)")
        esc = esc:gsub("%%%%d", "(%%d+)")
    else
        esc = esc:gsub("%%%%1%$s", "(.+)")
        esc = esc:gsub("%%%%s", "(.+)")
    end
    return "^" .. esc
end

local LOOT_PATTERNS = {}
for _, cfg in ipairs({
    { fmt = _G.LOOT_ITEM_SELF_MULTIPLE, qty = true },
    { fmt = _G.LOOT_ITEM_PUSHED_SELF_MULTIPLE, qty = true },
    { fmt = _G.LOOT_ITEM_SELF, qty = false },
    { fmt = _G.LOOT_ITEM_PUSHED_SELF, qty = false },
}) do
    local p = BuildLootPattern(cfg.fmt, cfg.qty)
    if p then LOOT_PATTERNS[#LOOT_PATTERNS + 1] = p end
end

function MF.Pricing.ParseSelfLootMessage(msg)
    msg = MF.PlainString(msg)
    if not msg then return nil end

    for _, pat in ipairs(LOOT_PATTERNS) do
        local rawLink, qty = msg:match(pat)
        if rawLink then
            local link = rawLink:match("(|c.-|Hitem:[^|]+|h%[.-%]|h|r)") or rawLink:match("(|Hitem:[^|]+|h%[.-%]|h)")
            if link then
                return link, tonumber(qty) or 1
            end
        end
    end

    if msg:find("You receive loot:", 1, true) or msg:find("You receive item:", 1, true) then
        local link = msg:match("(|c.-|Hitem:[^|]+|h%[.-%]|h|r)") or msg:match("(|Hitem:[^|]+|h%[.-%]|h)")
        local qty = tonumber(msg:match("|rx(%d+)")) or 1
        if link then
            return link, qty
        end
    end

    return nil
end

local GOLD_PTN = type(_G.GOLD_AMOUNT) == "string" and _G.GOLD_AMOUNT:gsub("%%d", "(%%d+)") or "(%d+) Gold"
local SILVER_PTN = type(_G.SILVER_AMOUNT) == "string" and _G.SILVER_AMOUNT:gsub("%%d", "(%%d+)") or "(%d+) Silver"
local COPPER_PTN = type(_G.COPPER_AMOUNT) == "string" and _G.COPPER_AMOUNT:gsub("%%d", "(%%d+)") or "(%d+) Copper"

function MF.Pricing.ParseMoneyMessage(msg)
    msg = MF.PlainString(msg)
    if not msg then return 0 end
    local g = tonumber(msg:match(GOLD_PTN)) or 0
    local s = tonumber(msg:match(SILVER_PTN)) or 0
    local c = tonumber(msg:match(COPPER_PTN)) or 0
    return (g * 10000) + (s * 100) + c
end

function MF.Pricing.GetAHPrice(itemID, itemLink)
    local settings = MF.db and MF.db.settings
    if not settings or not settings.useAHPricing or settings.ahSource == "vendor" then
        return 0, nil
    end

    local source = settings.ahSource or "auto"

    if (source == "auto" or source == "auctionator") and _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1 then
        local api = _G.Auctionator.API.v1
        if itemID and api.GetAuctionPriceByItemID then
            local ok, price = pcall(api.GetAuctionPriceByItemID, "MageFarm", itemID)
            price = ok and MF.PlainNumber(price)
            if price and price > 0 then
                return price, "Auctionator"
            end
        end
        if itemLink and api.GetAuctionPriceByItemLink then
            local ok, price = pcall(api.GetAuctionPriceByItemLink, "MageFarm", itemLink)
            price = ok and MF.PlainNumber(price)
            if price and price > 0 then
                return price, "Auctionator"
            end
        end
    end

    if (source == "auto" or source == "tsm") and _G.TSM_API and _G.TSM_API.GetCustomPriceValue and itemID then
        local ok, price = pcall(_G.TSM_API.GetCustomPriceValue, "DBMarket", "i:" .. itemID)
        price = ok and MF.PlainNumber(price)
        if price and price > 0 then
            return price, "TSM"
        end
    end

    return 0, nil
end

function MF.Pricing.EvaluateItem(itemLink, count)
    count = math.max(1, tonumber(count) or 1)
    local itemID = GetItemIDFromLink(itemLink)
    if not itemID then
        return {
            cached = false,
            itemID = nil,
            vendorEach = 0,
            ahEach = 0,
            bestEach = 0,
            vendorTotal = 0,
            ahTotal = 0,
            bestTotal = 0,
            notable = false,
        }
    end

    local name, _, rarity, _, _, _, _, _, _, texture, vendorPrice, classID, _, bindType = GetItemInfoCompat(itemLink)
    if not name then
        if C_Item and C_Item.RequestLoadItemDataByID then
            pcall(C_Item.RequestLoadItemDataByID, itemID)
        end
        return {
            cached = false,
            itemID = itemID,
            link = itemLink,
            count = count,
            vendorEach = 0,
            ahEach = 0,
            bestEach = 0,
            vendorTotal = 0,
            ahTotal = 0,
            bestTotal = 0,
            notable = false,
        }
    end

    rarity = tonumber(rarity) or 1
    vendorPrice = tonumber(vendorPrice) or 0
    bindType = tonumber(bindType) or 0
    classID = tonumber(classID) or 0

    -- Only apply AH pricing to non-poor items that aren't Bind on Pickup (bindType ~= 1).
    local ahEach, ahSource = 0, nil
    if rarity >= 1 and bindType ~= 1 then
        ahEach, ahSource = MF.Pricing.GetAHPrice(itemID, itemLink)
    end

    -- Use AH price if meaningfully above vendor price, otherwise vendor price.
    local bestEach = vendorPrice
    local usedAH = false
    if ahEach > vendorPrice then
        bestEach = ahEach
        usedAH = true
    end

    -- Notable drops: Rare/Epic+, Uncommon+ BoE, Recipes (classID 9), Trade Goods (classID 7) worth >= 10s.
    local notable = (rarity >= 3)
        or (rarity == 2 and bindType ~= 1)
        or (classID == 9)
        or (classID == 7 and (bestEach * count >= 1000 or rarity >= 1))

    return {
        cached = true,
        itemID = itemID,
        name = name,
        link = itemLink,
        rarity = rarity,
        icon = texture,
        count = count,
        vendorEach = vendorPrice,
        ahEach = usedAH and ahEach or 0,
        ahSource = ahSource,
        bestEach = bestEach,
        vendorTotal = vendorPrice * count,
        ahTotal = usedAH and ((ahEach - vendorPrice) * count) or 0,
        bestTotal = bestEach * count,
        notable = notable,
    }
end

function MF.Pricing.GetActivePriceSourceName()
    local settings = MF.db and MF.db.settings
    if not settings or not settings.useAHPricing or settings.ahSource == "vendor" then
        return "Vendor Only"
    end
    local src = settings.ahSource or "auto"
    if (src == "auto" or src == "auctionator") and _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1 then
        return "Vendor + Auctionator"
    end
    if (src == "auto" or src == "tsm") and _G.TSM_API and _G.TSM_API.GetCustomPriceValue then
        return "Vendor + TSM"
    end
    return "Vendor Only (no AH addon)"
end
