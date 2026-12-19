local _, MF = ...

MF.RunTracker = {}

local AT_MERCHANT = false
local AT_MAIL_OR_TRADE = false
local LAST_MONEY = nil
local SNAPSHOT_REPAIR_COST = 0
local PENDING_CHAT_MONEY = 0
local PENDING_CHAT_CLOCK = 0
local CHAT_CREDITED_OFFSET = 0

local function ReadMoney()
    if not GetMoney then return nil end
    return MF.PlainNumber(GetMoney())
end

local function SyncElapsed(run)
    if not run then return end
    local nowClock = MF.Clock()
    local dt = math.max(0, nowClock - (run.lastClock or nowClock))
    -- Guard against absurd clock jumps after reload/sleep.
    if dt > 120 then dt = 0 end
    run.lastClock = nowClock
    if run.isInside then
        run.insideSeconds = (run.insideSeconds or 0) + dt
    else
        run.outsideSeconds = (run.outsideSeconds or 0) + dt
    end
end

function MF.RunTracker.GetActiveRun()
    return MF.charDB and MF.charDB.activeRun or nil
end

function MF.RunTracker.GetLiveMetrics()
    local run = MF.RunTracker.GetActiveRun()
    if not run then return nil end
    SyncElapsed(run)
    local sec = math.max(1, run.insideSeconds or 0)
    local raw = run.rawGold or 0
    local vendor = run.vendorValue or 0
    local ah = run.ahValue or 0
    local total = raw + vendor + ah
    return {
        run = run,
        insideSeconds = run.insideSeconds or 0,
        outsideSeconds = run.outsideSeconds or 0,
        rawGold = raw,
        vendorValue = vendor,
        ahValue = ah,
        totalValue = total,
        repairCost = run.repairCost or 0,
        deaths = run.deaths or 0,
        mobsKilled = run.mobsKilled or 0,
        rawGph = (raw * 3600) / sec,
        totalGph = (total * 3600) / sec,
    }
end

local function CreateNewRun(dungeonKey, instanceID, wingConfirmed)
    return {
        id = nil,
        dungeonKey = dungeonKey,
        instanceID = instanceID,
        wingConfirmed = wingConfirmed and true or false,
        charKey = MF.CharacterKey(),
        startedAt = MF.Now(),
        endedAt = nil,
        lastClock = MF.Clock(),
        insideSeconds = 0,
        outsideSeconds = 0,
        isInside = true,
        rawGold = 0,
        vendorValue = 0,
        ahValue = 0,
        repairCost = 0,
        deaths = 0,
        deathTimes = {},
        failed = false,
        mobsKilled = 0,
        lootCount = 0,
        notableDrops = {},
        pendingItems = {},
    }
end

function MF.RunTracker.FinishRun(forceDiscard, isFailed)
    local run = MF.RunTracker.GetActiveRun()
    if not run then return false end

    SyncElapsed(run)
    MF.charDB.activeRun = nil

    if forceDiscard then
        MF:FireCallback("RUN_UPDATED")
        MF:FireCallback("RUN_FINISHED", nil)
        return false
    end

    isFailed = isFailed and true or false
    local totalValue = (run.rawGold or 0) + (run.vendorValue or 0) + (run.ahValue or 0)
    local isEmpty = not isFailed
        and (run.insideSeconds or 0) < 15
        and totalValue == 0
        and (run.deaths or 0) == 0
        and (run.mobsKilled or 0) == 0
        and (run.lootCount or 0) == 0

    if isEmpty then
        MF:FireCallback("RUN_UPDATED")
        MF:FireCallback("RUN_FINISHED", nil)
        return false
    end

    local prevStats = MF.Progress.GetDungeonStats(run.dungeonKey)
    local prevGlobal = MF.Progress.GetGlobalSummary()

    run.id = MF.db.nextRunID
    MF.db.nextRunID = MF.db.nextRunID + 1
    run.endedAt = MF.Now()
    run.isInside = false
    run.failed = isFailed
    run.lastClock = nil
    run.pendingItems = nil

    MF.db.runs[run.dungeonKey] = MF.db.runs[run.dungeonKey] or {}
    local list = MF.db.runs[run.dungeonKey]
    list[#list + 1] = run
    -- Keep up to 250 runs per dungeon to keep SavedVariables lean.
    while #list > 250 do
        table.remove(list, 1)
    end

    -- Update live session summary.
    if MF.sessionStats then
        if isFailed then
            MF.sessionStats.failedRuns = (MF.sessionStats.failedRuns or 0) + 1
        else
            MF.sessionStats.runs = MF.sessionStats.runs + 1
        end
        MF.sessionStats.rawGold = MF.sessionStats.rawGold + (run.rawGold or 0)
        MF.sessionStats.itemValue = MF.sessionStats.itemValue + (run.vendorValue or 0) + (run.ahValue or 0)
        MF.sessionStats.repairCost = MF.sessionStats.repairCost + (run.repairCost or 0)
        MF.sessionStats.insideSeconds = MF.sessionStats.insideSeconds + (run.insideSeconds or 0)
        MF.sessionStats.deaths = MF.sessionStats.deaths + (run.deaths or 0)
    end

    local achievements = isFailed and {} or MF.Progress.EvaluateCompletion(run.dungeonKey, run, prevStats, prevGlobal)

    MF:FireCallback("RUN_UPDATED")
    MF:FireCallback("RUN_FINISHED", run, achievements)
    return true, run, achievements
end

function MF.RunTracker.DeleteRun(dungeonKey, runID)
    local list = MF.db and MF.db.runs and MF.db.runs[dungeonKey]
    if not list then return false end
    for i, r in ipairs(list) do
        if r.id == runID then
            table.remove(list, i)
            MF:FireCallback("RUN_FINISHED", nil)
            return true
        end
    end
    return false
end

local function EvaluateLocation()
    if not MF.db or not MF.charDB then return end

    local dungeonKey, instanceID, wingConfirmed = MF.ResolveCurrentInstance()
    local active = MF.RunTracker.GetActiveRun()

    if dungeonKey and MF.IsDungeonSelected(dungeonKey) then
        AT_MERCHANT = false
        AT_MAIL_OR_TRADE = false
        if active then
            local sameInstance = (active.dungeonKey == dungeonKey)
                or (not active.wingConfirmed and MF.IsMultiWingGroup(active.dungeonKey, dungeonKey))

            if sameInstance and not MF.charDB.instanceWasReset then
                -- Resume existing run (upgrade wing name if newly confirmed).
                SyncElapsed(active)
                active.dungeonKey = dungeonKey
                active.instanceID = instanceID
                if wingConfirmed then active.wingConfirmed = true end
                active.isInside = true
                active.lastClock = MF.Clock()
                MF:FireCallback("RUN_UPDATED")
                return
            else
                -- Entered a different dungeon or re-entered after an instance reset -> finalize previous run first.
                MF.RunTracker.FinishRun(false)
            end
        end

        -- Start fresh run and check 5/hr lockout tracking.
        if MF.Lockouts.ShouldRecordNewEntry(dungeonKey, instanceID) then
            MF.Lockouts.RecordEntry(dungeonKey, instanceID)
        end
        MF.charDB.activeRun = CreateNewRun(dungeonKey, instanceID, wingConfirmed)
        MF:FireCallback("RUN_UPDATED")
    else
        if active and active.isInside then
            SyncElapsed(active)
            active.isInside = false
            active.lastClock = MF.Clock()
            MF:FireCallback("RUN_UPDATED")
        end
    end
end

local function AddEvaluatedItem(run, eval)
    if not run or not eval or not eval.cached then return end
    run.vendorValue = (run.vendorValue or 0) + (eval.vendorTotal or 0)
    run.ahValue = (run.ahValue or 0) + (eval.ahTotal or 0)
    run.lootCount = (run.lootCount or 0) + (eval.count or 1)

    if eval.notable and eval.itemID then
        run.notableDrops = run.notableDrops or {}
        local entry = run.notableDrops[eval.itemID]
        if not entry then
            entry = {
                itemID = eval.itemID,
                link = eval.link,
                name = eval.name,
                icon = eval.icon,
                rarity = eval.rarity,
                count = 0,
                totalValue = 0,
            }
            run.notableDrops[eval.itemID] = entry
        end
        entry.count = entry.count + (eval.count or 1)
        entry.totalValue = entry.totalValue + (eval.bestTotal or 0)
    end
end

local function EnsureActiveIfInside()
    local run = MF.RunTracker.GetActiveRun()
    if not run then
        EvaluateLocation()
        run = MF.RunTracker.GetActiveRun()
    end
    return run
end

local function OnLootMsg(msg)
    local run = EnsureActiveIfInside()
    if not run or not run.isInside then return end

    local link, qty = MF.Pricing.ParseSelfLootMessage(msg)
    if not link then return end

    local eval = MF.Pricing.EvaluateItem(link, qty)
    if eval.cached then
        AddEvaluatedItem(run, eval)
        MF:FireCallback("RUN_UPDATED")
    elseif eval.itemID then
        run.pendingItems = run.pendingItems or {}
        local p = run.pendingItems[eval.itemID]
        if p then
            p.qty = p.qty + (qty or 1)
        else
            run.pendingItems[eval.itemID] = { link = link, qty = qty or 1 }
        end
    end
end

local function OnItemInfoReceived(itemID, success)
    if not success then return end
    local run = MF.RunTracker.GetActiveRun()
    if not run or not run.pendingItems then return end
    local pending = run.pendingItems[itemID]
    if not pending then return end
    local eval = MF.Pricing.EvaluateItem(pending.link, pending.qty)
    if eval.cached then
        run.pendingItems[itemID] = nil
        AddEvaluatedItem(run, eval)
        MF:FireCallback("RUN_UPDATED")
    end
end

local function ReadRepairCost()
    if CanMerchantRepair and CanMerchantRepair() and GetRepairAllCost then
        local ok, cost = pcall(GetRepairAllCost)
        return (ok and MF.PlainNumber(cost)) or 0
    end
    return 0
end

local function OnMoney()
    local nowMoney = ReadMoney()
    if not nowMoney then return end
    local before = LAST_MONEY
    LAST_MONEY = nowMoney
    if not before then return end

    local delta = nowMoney - before
    local run = EnsureActiveIfInside()
    if not run then return end

    if AT_MERCHANT then
        local newRepair = ReadRepairCost()
        if delta < 0 and SNAPSHOT_REPAIR_COST > newRepair then
            local repairPaid = math.min(-delta, SNAPSHOT_REPAIR_COST - newRepair)
            if repairPaid > 0 then
                run.repairCost = (run.repairCost or 0) + repairPaid
                MF:FireCallback("RUN_UPDATED")
            end
        end
        SNAPSHOT_REPAIR_COST = newRepair
        return
    end

    if AT_MAIL_OR_TRADE then return end

    if delta > 0 and run.isInside then
        local netDelta = delta
        if CHAT_CREDITED_OFFSET > 0 then
            local alreadyCredited = math.min(netDelta, CHAT_CREDITED_OFFSET)
            netDelta = netDelta - alreadyCredited
            CHAT_CREDITED_OFFSET = CHAT_CREDITED_OFFSET - alreadyCredited
        end
        if PENDING_CHAT_MONEY > 0 and (MF.Clock() - PENDING_CHAT_CLOCK) < 3 then
            PENDING_CHAT_MONEY = math.max(0, PENDING_CHAT_MONEY - delta)
        end
        if netDelta > 0 then
            run.rawGold = (run.rawGold or 0) + netDelta
            MF:FireCallback("RUN_UPDATED")
        end
    end
end

local function OnChatMoney(msg)
    local run = EnsureActiveIfInside()
    if not run or not run.isInside then return end
    local copper = MF.Pricing.ParseMoneyMessage(msg)
    if copper <= 0 then return end

    -- Track pending chat money; if PLAYER_MONEY was secret/blocked in combat, credit after 0.25s.
    PENDING_CHAT_MONEY = PENDING_CHAT_MONEY + copper
    PENDING_CHAT_CLOCK = MF.Clock()
    if C_Timer and C_Timer.After then
        C_Timer.After(0.25, function()
            if PENDING_CHAT_MONEY >= copper then
                PENDING_CHAT_MONEY = PENDING_CHAT_MONEY - copper
                local active = MF.RunTracker.GetActiveRun()
                if active and active.isInside then
                    active.rawGold = (active.rawGold or 0) + copper
                    CHAT_CREDITED_OFFSET = CHAT_CREDITED_OFFSET + copper
                    MF:FireCallback("RUN_UPDATED")
                end
            end
        end)
    end
end

function MF.RunTracker.GetDebugState()
    local resolvedKey, resolvedID, confirmed = MF.ResolveCurrentInstance()
    local active = MF.RunTracker.GetActiveRun()
    return {
        resolvedKey = resolvedKey,
        resolvedID = resolvedID,
        confirmed = confirmed,
        lastMoney = LAST_MONEY,
        currentMoney = ReadMoney(),
        atMerchant = AT_MERCHANT,
        atMailOrTrade = AT_MAIL_OR_TRADE,
        activeRun = active,
    }
end

-- Build localized pattern for INSTANCE_RESET_SUCCESS ("... has been reset.")
local PAT_RESET_SUCCESS
if type(_G.INSTANCE_RESET_SUCCESS) == "string" and _G.INSTANCE_RESET_SUCCESS ~= "" then
    local esc = _G.INSTANCE_RESET_SUCCESS:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    esc = esc:gsub("%%%%s", "(.+)")
    PAT_RESET_SUCCESS = "^" .. esc .. "$"
end

local function OnSystemMessage(msg)
    msg = MF.PlainString(msg)
    if not msg then return end
    local resetMatched = (PAT_RESET_SUCCESS and msg:match(PAT_RESET_SUCCESS))
        or msg:find("has been reset", 1, true)
    if resetMatched then
        MF.Lockouts.MarkReset()
        local active = MF.RunTracker.GetActiveRun()
        if active and not active.isInside then
            MF.RunTracker.FinishRun(false)
        end
    end
end

local events = CreateFrame("Frame")
local REGISTER_LIST = {
    "ADDON_LOADED",
    "PLAYER_ENTERING_WORLD",
    "PLAYER_LEAVING_WORLD",
    "ZONE_CHANGED_NEW_AREA",
    "ZONE_CHANGED",
    "PLAYER_MONEY",
    "CHAT_MSG_MONEY",
    "MERCHANT_SHOW",
    "MERCHANT_CLOSED",
    "MAIL_SHOW",
    "MAIL_CLOSED",
    "TRADE_SHOW",
    "TRADE_CLOSED",
    "AUCTION_HOUSE_SHOW",
    "AUCTION_HOUSE_CLOSED",
    "CHAT_MSG_LOOT",
    "GET_ITEM_INFO_RECEIVED",
    "PLAYER_DEAD",
    "PARTY_KILL",
    "CHAT_MSG_SYSTEM",
    "BAG_UPDATE_DELAYED",
}
for _, ev in ipairs(REGISTER_LIST) do
    pcall(events.RegisterEvent, events, ev)
end

events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        local name = ...
        if name == MF.ADDON_NAME then
            MF.InitDB()
            MF.Lockouts.Prune()
            MF:FireCallback("ADDON_READY")
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        if not MF.db then MF.InitDB() end
        LAST_MONEY = ReadMoney()
        CHAT_CREDITED_OFFSET = 0
        PENDING_CHAT_MONEY = 0
        EvaluateLocation()
        if C_Timer and C_Timer.After then
            C_Timer.After(1.5, EvaluateLocation)
        end
        if not MF._ticker and C_Timer and C_Timer.NewTicker then
            MF._ticker = C_Timer.NewTicker(1, function()
                local active = MF.RunTracker.GetActiveRun()
                if active then
                    SyncElapsed(active)
                    MF:FireCallback("RUN_TICK")
                end
                if MF.Lockouts.Tick() then
                    MF:FireCallback("LOCKOUT_TICK")
                end
            end)
        end
    elseif event == "PLAYER_LEAVING_WORLD" then
        SyncElapsed(MF.RunTracker.GetActiveRun())
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" then
        EvaluateLocation()
    elseif event == "PLAYER_MONEY" then
        OnMoney()
    elseif event == "CHAT_MSG_MONEY" then
        OnChatMoney(...)
    elseif event == "MERCHANT_SHOW" then
        AT_MERCHANT = true
        SNAPSHOT_REPAIR_COST = ReadRepairCost()
    elseif event == "MERCHANT_CLOSED" then
        AT_MERCHANT = false
        SNAPSHOT_REPAIR_COST = 0
    elseif event == "MAIL_SHOW" or event == "TRADE_SHOW" or event == "AUCTION_HOUSE_SHOW" then
        AT_MAIL_OR_TRADE = true
    elseif event == "MAIL_CLOSED" or event == "TRADE_CLOSED" or event == "AUCTION_HOUSE_CLOSED" then
        AT_MAIL_OR_TRADE = false
    elseif event == "CHAT_MSG_LOOT" then
        OnLootMsg(...)
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        OnItemInfoReceived(...)
    elseif event == "PLAYER_DEAD" then
        local active = MF.RunTracker.GetActiveRun()
        if active and active.isInside then
            SyncElapsed(active)
            active.deaths = (active.deaths or 0) + 1
            active.deathTimes = active.deathTimes or {}
            table.insert(active.deathTimes, math.floor(active.insideSeconds or 0))
            MF:FireCallback("RUN_UPDATED")
        end
    elseif event == "PARTY_KILL" then
        local active = MF.RunTracker.GetActiveRun()
        if active and active.isInside then
            active.mobsKilled = (active.mobsKilled or 0) + 1
        end
    elseif event == "CHAT_MSG_SYSTEM" then
        OnSystemMessage(...)
    elseif event == "BAG_UPDATE_DELAYED" then
        MF:FireCallback("BAGS_UPDATED")
    end
end)
