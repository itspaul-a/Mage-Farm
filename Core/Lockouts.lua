local _, MF = ...

MF.Lockouts = {}

local LOCKOUT_WINDOW = 3600 -- 1 hour rolling window
local MAX_LOCKOUTS = 5

local function GetRealmLockouts()
    if not MF.db then return {} end
    MF.db.lockouts = MF.db.lockouts or {}
    local realm = MF.PlainString(GetRealmName and GetRealmName()) or "Forever"
    if type(MF.db.lockouts[realm]) ~= "table" then
        MF.db.lockouts[realm] = {}
    end
    return MF.db.lockouts[realm]
end

function MF.Lockouts.Prune(silent)
    local list = GetRealmLockouts()
    local beforeCount = #list
    local cutoff = MF.Now() - LOCKOUT_WINDOW
    local writeIdx = 1
    for readIdx = 1, beforeCount do
        local entry = list[readIdx]
        if type(entry) == "table" and tonumber(entry.time) and entry.time > cutoff then
            list[writeIdx] = entry
            writeIdx = writeIdx + 1
        end
    end
    for i = writeIdx, beforeCount do
        list[i] = nil
    end
    local pruned = beforeCount - #list
    if pruned > 0 and not silent then
        MF:FireCallback("LOCKOUTS_CHANGED", pruned)
    end
    return list, pruned
end

function MF.Lockouts.Tick()
    local list = GetRealmLockouts()
    if #list == 0 then
        return false
    end
    local remaining = MF.Lockouts.Prune(false)
    return #remaining > 0
end

function MF.Lockouts.RecordEntry(dungeonKey, instanceID)
    local list = MF.Lockouts.Prune(true)
    local now = MF.Now()
    -- Avoid duplicate entry within 10 seconds for the same instance.
    local last = list[#list]
    if last and (now - (last.time or 0)) < 10 and last.instanceID == instanceID then
        return
    end
    list[#list + 1] = {
        time = now,
        dungeonKey = dungeonKey,
        instanceID = instanceID,
        charKey = MF.CharacterKey(),
    }
    if MF.charDB then
        MF.charDB.lastEnteredInstanceID = instanceID
        MF.charDB.lastEnteredDungeonKey = dungeonKey
        MF.charDB.instanceWasReset = false
    end
    MF:FireCallback("LOCKOUTS_CHANGED")
end

function MF.Lockouts.MarkReset()
    if MF.charDB then
        MF.charDB.instanceWasReset = true
    end
    MF:FireCallback("LOCKOUTS_CHANGED")
end

function MF.Lockouts.ShouldRecordNewEntry(dungeonKey, instanceID)
    if not MF.charDB then return true end
    if MF.charDB.instanceWasReset then
        return true
    end
    if not MF.charDB.lastEnteredInstanceID then
        return true
    end
    if MF.charDB.lastEnteredInstanceID ~= instanceID then
        return true
    end
    -- Same instanceID and not reset (e.g. corpse run or vendor trip).
    return false
end

function MF.Lockouts.GetStatus()
    local list = MF.Lockouts.Prune(true)
    local used = #list
    local nextFreeIn = 0
    if used > 0 and list[1] and list[1].time then
        nextFreeIn = math.max(0, (list[1].time + LOCKOUT_WINDOW) - MF.Now())
    end
    return {
        used = used,
        max = MAX_LOCKOUTS,
        remaining = math.max(0, MAX_LOCKOUTS - used),
        atCap = used >= MAX_LOCKOUTS,
        nextFreeIn = nextFreeIn,
        entries = list,
    }
end

function MF.Lockouts.ClearAll()
    if not MF.db then return end
    local realm = MF.PlainString(GetRealmName and GetRealmName()) or "Forever"
    MF.db.lockouts[realm] = {}
    MF:FireCallback("LOCKOUTS_CHANGED")
end

function MF.Lockouts.GetBagSpace()
    local free, total = 0, 0
    local getNumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
    local getNumFree = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
    if not getNumSlots or not getNumFree then
        return 0, 0
    end
    local maxBag = NUM_BAG_SLOTS or 4
    for bag = 0, maxBag do
        local okS, slots = pcall(getNumSlots, bag)
        slots = okS and MF.PlainNumber(slots) or 0
        if slots and slots > 0 then
            total = total + slots
            local okF, f = pcall(getNumFree, bag)
            f = okF and MF.PlainNumber(f) or 0
            free = free + (f or 0)
        end
    end
    return free, total
end
