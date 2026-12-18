local _, MF = ...

MF.Progress = {}

MF.MASTERY_TIERS = {
    { minRuns = 0,   name = "Unproven",    color = { 0.58, 0.66, 0.78 }, hex = "94a8c7" },
    { minRuns = 1,   name = "Apprentice",  color = { 0.45, 0.80, 0.96 }, hex = "73ccf5" },
    { minRuns = 10,  name = "Frostweaver", color = { 0.25, 0.78, 0.92 }, hex = "3fc7eb" },
    { minRuns = 25,  name = "Battlemage",  color = { 0.68, 0.52, 0.98 }, hex = "ad85fa" },
    { minRuns = 50,  name = "Archmage",    color = { 1.00, 0.76, 0.24 }, hex = "ffc23d" },
    { minRuns = 100, name = "Grand Magus", color = { 1.00, 0.48, 0.20 }, hex = "ff7a33" },
}

function MF.Progress.GetMastery(effectiveScore)
    local currentIdx = 1
    for i, tier in ipairs(MF.MASTERY_TIERS) do
        if effectiveScore >= tier.minRuns then
            currentIdx = i
        end
    end
    local current = MF.MASTERY_TIERS[currentIdx]
    local nextTier = MF.MASTERY_TIERS[currentIdx + 1]
    local progressFrac = 1
    local needed = 0
    if nextTier then
        local span = nextTier.minRuns - current.minRuns
        progressFrac = math.min(1, math.max(0, (effectiveScore - current.minRuns) / math.max(1, span)))
        needed = math.max(0, nextTier.minRuns - effectiveScore)
    end
    return {
        index = currentIdx,
        name = current.name,
        color = current.color,
        hex = current.hex,
        nextName = nextTier and nextTier.name or nil,
        nextThreshold = nextTier and nextTier.minRuns or nil,
        needed = needed,
        progressFrac = progressFrac,
    }
end

local function MergeNotableDrops(dropsByID, dropsTable)
    if type(dropsTable) ~= "table" then return end
    for _, drop in pairs(dropsTable) do
        local key = drop.itemID or drop.name or drop.link
        if key then
            local agg = dropsByID[key]
            if not agg then
                agg = {
                    itemID = drop.itemID,
                    link = drop.link,
                    name = drop.name,
                    icon = drop.icon,
                    rarity = drop.rarity or 1,
                    count = 0,
                    totalValue = 0,
                }
                dropsByID[key] = agg
            end
            agg.count = agg.count + (tonumber(drop.count) or 1)
            agg.totalValue = agg.totalValue + (tonumber(drop.totalValue) or 0)
        end
    end
end

local function GetScopedActiveRun()
    local active = MF.RunTracker and MF.RunTracker.GetActiveRun and MF.RunTracker.GetActiveRun()
    if not active then return nil end
    local scope = MF.db and MF.db.settings and MF.db.settings.scope or "char"
    if scope ~= "all" and active.charKey and active.charKey ~= MF.CharacterKey() then
        return nil
    end
    return active
end

function MF.Progress.GetDungeonStats(dungeonKey, includeActive)
    local runs = MF.GetScopeRuns(dungeonKey)
    local active = (includeActive ~= false) and GetScopedActiveRun() or nil
    if active and active.dungeonKey ~= dungeonKey then
        active = nil
    end

    local stats = {
        dungeonKey = dungeonKey,
        runsCount = 0,
        failedRuns = 0,
        totalAttempts = 0,
        activeRun = active,
        cleanRuns = 0,
        cleanRate = 0,
        totalRawGold = 0,
        totalVendorValue = 0,
        totalAhValue = 0,
        totalLootValue = 0,
        totalValue = 0,
        totalRepairCost = 0,
        netValue = 0,
        totalInsideSec = 0,
        totalOutsideSec = 0,
        completedInsideSec = 0,
        avgTimeSec = 0,
        bestTimeSec = nil,
        bestTimeRunID = nil,
        avgRawGold = 0,
        bestRawGold = 0,
        bestRawRunID = nil,
        avgTotalValue = 0,
        bestTotalValue = 0,
        avgRawGph = 0,
        avgTotalGph = 0,
        bestTotalGph = 0,
        bestGphRunID = nil,
        totalDeaths = 0,
        avgDeaths = 0,
        currentCleanStreak = 0,
        bestCleanStreak = 0,
        lastRunAt = nil,
        notableDrops = {},
    }

    local dropsByID = {}
    local runningStreak = 0

    -- Runs are stored oldest -> newest.
    for _, run in ipairs(runs) do
        local isFailed = run.failed and true or false
        local raw = tonumber(run.rawGold) or 0
        local vendor = tonumber(run.vendorValue) or 0
        local ah = tonumber(run.ahValue) or 0
        local loot = vendor + ah
        local total = raw + loot
        local repair = tonumber(run.repairCost) or 0
        local sec = math.max(1, tonumber(run.insideSeconds) or 1)
        local deaths = tonumber(run.deaths) or 0
        local gph = (total * 3600) / sec

        stats.totalRawGold = stats.totalRawGold + raw
        stats.totalVendorValue = stats.totalVendorValue + vendor
        stats.totalAhValue = stats.totalAhValue + ah
        stats.totalLootValue = stats.totalLootValue + loot
        stats.totalValue = stats.totalValue + total
        stats.totalRepairCost = stats.totalRepairCost + repair
        stats.totalInsideSec = stats.totalInsideSec + sec
        stats.totalOutsideSec = stats.totalOutsideSec + (tonumber(run.outsideSeconds) or 0)
        stats.totalDeaths = stats.totalDeaths + deaths

        if isFailed then
            stats.failedRuns = stats.failedRuns + 1
            runningStreak = 0
        else
            stats.runsCount = stats.runsCount + 1
            stats.completedInsideSec = stats.completedInsideSec + sec

            if deaths == 0 then
                stats.cleanRuns = stats.cleanRuns + 1
                runningStreak = runningStreak + 1
                if runningStreak > stats.bestCleanStreak then
                    stats.bestCleanStreak = runningStreak
                end
            else
                runningStreak = 0
            end

            if sec >= 15 and (not stats.bestTimeSec or sec < stats.bestTimeSec) then
                stats.bestTimeSec = sec
                stats.bestTimeRunID = run.id
            end

            if raw > stats.bestRawGold then
                stats.bestRawGold = raw
                stats.bestRawRunID = run.id
            end

            if total > stats.bestTotalValue then
                stats.bestTotalValue = total
            end

            if sec >= 15 and gph > stats.bestTotalGph then
                stats.bestTotalGph = gph
                stats.bestGphRunID = run.id
            end
        end

        local finishedAt = tonumber(run.endedAt) or tonumber(run.startedAt) or 0
        if not stats.lastRunAt or finishedAt > stats.lastRunAt then
            stats.lastRunAt = finishedAt
        end

        MergeNotableDrops(dropsByID, run.notableDrops)
    end

    stats.totalAttempts = stats.runsCount + stats.failedRuns
    stats.currentCleanStreak = runningStreak

    -- Include live active run gold, loot, time, and deaths so UI updates in real time.
    if active then
        local raw = tonumber(active.rawGold) or 0
        local vendor = tonumber(active.vendorValue) or 0
        local ah = tonumber(active.ahValue) or 0
        local loot = vendor + ah
        local total = raw + loot
        local repair = tonumber(active.repairCost) or 0
        local sec = tonumber(active.insideSeconds) or 0

        stats.totalRawGold = stats.totalRawGold + raw
        stats.totalVendorValue = stats.totalVendorValue + vendor
        stats.totalAhValue = stats.totalAhValue + ah
        stats.totalLootValue = stats.totalLootValue + loot
        stats.totalValue = stats.totalValue + total
        stats.totalRepairCost = stats.totalRepairCost + repair
        stats.totalInsideSec = stats.totalInsideSec + sec
        stats.totalOutsideSec = stats.totalOutsideSec + (tonumber(active.outsideSeconds) or 0)
        stats.totalDeaths = stats.totalDeaths + (tonumber(active.deaths) or 0)
        if raw > stats.bestRawGold then stats.bestRawGold = raw end
        if total > stats.bestTotalValue then stats.bestTotalValue = total end
        MergeNotableDrops(dropsByID, active.notableDrops)
    end

    local denomRuns = stats.runsCount > 0 and stats.runsCount or (stats.failedRuns > 0 and stats.failedRuns or (active and 1 or 0))
    if denomRuns > 0 then
        stats.netValue = stats.totalValue - stats.totalRepairCost
        stats.cleanRate = stats.totalAttempts > 0 and ((stats.cleanRuns / stats.totalAttempts) * 100) or ((stats.totalDeaths == 0) and 100 or 0)
        stats.avgTimeSec = stats.runsCount > 0 and (stats.completedInsideSec / stats.runsCount) or (stats.totalInsideSec / denomRuns)
        stats.avgRawGold = stats.totalRawGold / denomRuns
        stats.avgTotalValue = stats.totalValue / denomRuns
        stats.avgDeaths = stats.totalDeaths / math.max(1, stats.totalAttempts > 0 and stats.totalAttempts or denomRuns)
        if stats.totalInsideSec > 0 then
            stats.avgRawGph = (stats.totalRawGold * 3600) / stats.totalInsideSec
            stats.avgTotalGph = (stats.totalValue * 3600) / stats.totalInsideSec
        end
    end

    for _, drop in pairs(dropsByID) do
        stats.notableDrops[#stats.notableDrops + 1] = drop
    end
    table.sort(stats.notableDrops, function(a, b)
        if a.totalValue ~= b.totalValue then
            return a.totalValue > b.totalValue
        end
        return a.count > b.count
    end)

    -- Clean runs contribute a slight bonus toward mastery progression!
    local masteryScore = stats.runsCount + math.floor(stats.cleanRuns * 0.25)
    stats.mastery = MF.Progress.GetMastery(masteryScore)

    -- Per-dungeon goal evaluation.
    local goal = MF.db and MF.db.dungeonGoals and MF.db.dungeonGoals[dungeonKey]
    if type(goal) == "table" and tonumber(goal.target) and goal.target > 0 then
        local currentVal = (goal.type == "runs") and stats.runsCount or stats.totalValue
        stats.goal = {
            type = goal.type or "gold",
            target = goal.target,
            current = currentVal,
            label = goal.label,
            pct = math.min(1, math.max(0, currentVal / goal.target)),
            completed = currentVal >= goal.target,
        }
    end

    return stats
end

function MF.Progress.GetGlobalSummary(includeActive)
    local runs = MF.GetAllScopedRuns()
    local completedRuns, failedRuns = 0, 0
    local totalRaw, totalLoot, totalRepair, totalSec, totalDeaths = 0, 0, 0, 0, 0
    for _, run in ipairs(runs) do
        if run.failed then
            failedRuns = failedRuns + 1
        else
            completedRuns = completedRuns + 1
        end
        totalRaw = totalRaw + (tonumber(run.rawGold) or 0)
        totalLoot = totalLoot + (tonumber(run.vendorValue) or 0) + (tonumber(run.ahValue) or 0)
        totalRepair = totalRepair + (tonumber(run.repairCost) or 0)
        totalSec = totalSec + (tonumber(run.insideSeconds) or 0)
        totalDeaths = totalDeaths + (tonumber(run.deaths) or 0)
    end
    local active = (includeActive ~= false) and GetScopedActiveRun() or nil
    if active then
        totalRaw = totalRaw + (tonumber(active.rawGold) or 0)
        totalLoot = totalLoot + (tonumber(active.vendorValue) or 0) + (tonumber(active.ahValue) or 0)
        totalRepair = totalRepair + (tonumber(active.repairCost) or 0)
        totalSec = totalSec + (tonumber(active.insideSeconds) or 0)
        totalDeaths = totalDeaths + (tonumber(active.deaths) or 0)
    end
    local totalEarned = totalRaw + totalLoot
    local netEarned = totalEarned - totalRepair
    local avgGph = totalSec > 0 and ((totalEarned * 3600) / totalSec) or 0

    local goal = MF.db and MF.db.globalGoal or {}
    local targetCopper = math.max(10000, tonumber(goal.targetCopper) or (1000 * 10000))
    local mode = goal.mode or "farmed"
    local walletCopper = (GetMoney and MF.PlainNumber(GetMoney())) or 0
    local currentCopper = (mode == "wallet") and walletCopper or totalEarned

    return {
        totalRuns = completedRuns,
        failedRuns = failedRuns,
        totalRaw = totalRaw,
        totalLoot = totalLoot,
        totalEarned = totalEarned,
        totalRepair = totalRepair,
        netEarned = netEarned,
        totalSec = totalSec,
        totalDeaths = totalDeaths,
        avgGph = avgGph,
        goal = {
            name = goal.name or "Gold Goal",
            mode = mode,
            targetCopper = targetCopper,
            currentCopper = currentCopper,
            pct = math.min(1, math.max(0, currentCopper / targetCopper)),
            completed = currentCopper >= targetCopper,
        },
    }
end

function MF.Progress.EvaluateCompletion(dungeonKey, newRun, prevStats, prevGlobal)
    local afterStats = MF.Progress.GetDungeonStats(dungeonKey)
    local afterGlobal = MF.Progress.GetGlobalSummary()
    local achievements = {}

    local sec = math.max(1, tonumber(newRun.insideSeconds) or 1)
    local raw = tonumber(newRun.rawGold) or 0
    local total = raw + (tonumber(newRun.vendorValue) or 0) + (tonumber(newRun.ahValue) or 0)
    local gph = (total * 3600) / sec
    local deaths = tonumber(newRun.deaths) or 0

    if prevStats and prevStats.runsCount > 0 then
        if sec >= 15 and prevStats.bestTimeSec and sec < prevStats.bestTimeSec then
            achievements[#achievements + 1] = {
                kind = "pb_time",
                title = "New Fastest Run!",
                detail = string.format("%s (beat %s)", MF.FormatDuration(sec), MF.FormatDuration(prevStats.bestTimeSec)),
            }
        end
        if raw > 0 and raw > (prevStats.bestRawGold or 0) then
            achievements[#achievements + 1] = {
                kind = "pb_raw",
                title = "New Raw Gold Record!",
                detail = MF.FormatCoins(raw),
            }
        end
        if sec >= 15 and gph > 0 and gph > (prevStats.bestTotalGph or 0) then
            achievements[#achievements + 1] = {
                kind = "pb_gph",
                title = "New GPH Record!",
                detail = MF.FormatCoins(gph, true) .. "/hr",
            }
        end
    end

    if prevStats and afterStats.mastery.index > prevStats.mastery.index then
        achievements[#achievements + 1] = {
            kind = "rank_up",
            title = "Mastery Rank Up: " .. afterStats.mastery.name .. "!",
            detail = dungeonKey,
        }
    end

    if deaths == 0 and (afterStats.currentCleanStreak == 3 or afterStats.currentCleanStreak == 5 or (afterStats.currentCleanStreak >= 10 and afterStats.currentCleanStreak % 5 == 0)) then
        achievements[#achievements + 1] = {
            kind = "streak",
            title = string.format("%d-Run Clean Streak!", afterStats.currentCleanStreak),
            detail = "Zero deaths in " .. dungeonKey,
        }
    end

    if afterStats.goal and afterStats.goal.completed and (not prevStats or not prevStats.goal or not prevStats.goal.completed) then
        achievements[#achievements + 1] = {
            kind = "dungeon_goal",
            title = "Dungeon Goal Reached!",
            detail = afterStats.goal.label or dungeonKey,
        }
    end

    if afterGlobal.goal.completed and prevGlobal and not prevGlobal.goal.completed then
        achievements[#achievements + 1] = {
            kind = "global_goal",
            title = "Goal Achieved: " .. afterGlobal.goal.name .. "!",
            detail = MF.FormatCoins(afterGlobal.goal.targetCopper, true),
        }
    end

    return achievements, afterStats
end
