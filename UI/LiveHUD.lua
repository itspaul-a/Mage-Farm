local _, MF = ...

MF.UI = MF.UI or {}

local hudFrame
local manualHidden = false

local function UpdateHUDDrag(f)
    local locked = MF.db and MF.db.settings and MF.db.settings.hudLocked
    f:SetMovable(not locked)
    if locked then
        f:RegisterForDrag()
        f.lockBtn:SetLabel("Unlock")
    else
        f:RegisterForDrag("LeftButton")
        f.lockBtn:SetLabel("Lock")
    end
end

local function EnsureHUD()
    if hudFrame then return hudFrame end

    local f = CreateFrame("Frame", "MageFarmHUDFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(266, 168)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetScript("OnDragStart", function(self)
        if not (MF.db and MF.db.settings and MF.db.settings.hudLocked) then
            self:StartMoving()
        end
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if MF.charDB then
            local p, _, rp, x, y = self:GetPoint(1)
            MF.charDB.hudPos = { point = p, relPoint = rp, x = MF.Round(x), y = MF.Round(y) }
        end
    end)

    local pos = MF.charDB and MF.charDB.hudPos
    if pos and pos.point then
        f:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or -28, pos.y or -220)
    else
        f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -28, -220)
    end

    MF.UI.ApplyBackdrop(f, { 0.04, 0.065, 0.12, 0.92 }, MF.UI.COL.border, 1)

    local title = MF.UI.CreateFont(f, 11, MF.UI.COL.accent, "LEFT")
    title:SetPoint("TOPLEFT", 10, -8)
    title:SetPoint("RIGHT", -60, 0)
    f.title = title

    local lockBtn = MF.UI.CreateButton(f, 48, 18, "Lock")
    lockBtn:SetPoint("TOPRIGHT", -8, -6)
    lockBtn:SetScript("OnClick", function()
        MF.db.settings.hudLocked = not MF.db.settings.hudLocked
        UpdateHUDDrag(f)
    end)
    f.lockBtn = lockBtn

    local statusLine = MF.UI.CreateFont(f, 10, MF.UI.COL.sub, "LEFT")
    statusLine:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    statusLine:SetPoint("RIGHT", -10, 0)
    f.statusLine = statusLine

    local timerVal = MF.UI.CreateFont(f, 16, MF.UI.COL.text, "LEFT")
    timerVal:SetPoint("TOPLEFT", 10, -42)
    f.timerVal = timerVal

    local gphVal = MF.UI.CreateFont(f, 12, MF.UI.COL.gold, "RIGHT")
    gphVal:SetPoint("RIGHT", f, "TOPRIGHT", -10, -50)
    f.gphVal = gphVal

    local moneyLine = MF.UI.CreateFont(f, 10, MF.UI.COL.text, "LEFT")
    moneyLine:SetPoint("TOPLEFT", 10, -68)
    moneyLine:SetPoint("RIGHT", -10, 0)
    f.moneyLine = moneyLine

    local deathLine = MF.UI.CreateFont(f, 10, MF.UI.COL.sub, "LEFT")
    deathLine:SetPoint("TOPLEFT", moneyLine, "BOTTOMLEFT", 0, -5)
    deathLine:SetPoint("RIGHT", -10, 0)
    f.deathLine = deathLine

    local lockLine = MF.UI.CreateFont(f, 10, MF.UI.COL.sub, "LEFT")
    lockLine:SetPoint("TOPLEFT", deathLine, "BOTTOMLEFT", 0, -5)
    lockLine:SetPoint("RIGHT", -10, 0)
    f.lockLine = lockLine

    -- Bottom action buttons
    local finishBtn = MF.UI.CreateButton(f, 60, 22, "Finish", "primary")
    finishBtn:SetPoint("BOTTOMLEFT", 8, 8)
    finishBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    finishBtn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            MF.RunTracker.FinishRun(true)
            MF.Print("Active run discarded.")
        else
            local ok = MF.RunTracker.FinishRun(false, false)
            if not ok then
                MF.Print("Run had no activity yet or no active run.")
            end
        end
    end)
    finishBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Left-click: Finish & save active run", 0.3, 0.9, 0.5)
        GameTooltip:AddLine("Right-click: Discard active run", 0.97, 0.44, 0.44)
        GameTooltip:Show()
    end)
    finishBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local failBtn = MF.UI.CreateButton(f, 56, 22, "Failed", "danger")
    failBtn:SetPoint("LEFT", finishBtn, "RIGHT", 6, 0)
    failBtn:SetScript("OnClick", function()
        local ok = MF.RunTracker.FinishRun(false, true)
        if ok then
            MF.Print("Active run marked as failed and saved.")
        else
            MF.Print("No active run to mark as failed.")
        end
    end)
    failBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Mark Active Run as Failed", 0.97, 0.44, 0.44)
        GameTooltip:AddLine("Saves gold, loot, repairs & deaths without counting as a completed run or setting PBs.", 0.8, 0.85, 0.95, true)
        local sessFailed = MF.sessionStats and MF.sessionStats.failedRuns or 0
        if sessFailed > 0 then
            GameTooltip:AddDoubleLine("Failed (Session):", tostring(sessFailed), 0.75, 0.85, 0.95, 0.97, 0.44, 0.44)
        end
        GameTooltip:Show()
    end)
    failBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local resetBtn = MF.UI.CreateButton(f, 60, 22, "Reset")
    resetBtn:SetPoint("LEFT", failBtn, "RIGHT", 6, 0)
    resetBtn:SetScript("OnClick", function()
        if IsInInstance and IsInInstance() then
            MF.Print("Step outside the instance before resetting.")
            return
        end
        if ResetInstances then
            ResetInstances()
        end
    end)

    local openBtn = MF.UI.CreateButton(f, 56, 22, "Stats", "gold")
    openBtn:SetPoint("LEFT", resetBtn, "RIGHT", 6, 0)
    openBtn:SetScript("OnClick", function()
        MF.UI.ToggleMainWindow()
    end)

    UpdateHUDDrag(f)
    f:Hide()
    hudFrame = f
    return f
end

function MF.UI.RefreshHUD()
    if not MF.db or not MF.db.settings then return end
    local f = EnsureHUD()
    local metrics = MF.RunTracker.GetLiveMetrics()
    local mode = MF.db.settings.hudMode or "instance"

    if manualHidden then
        f:Hide()
        return
    end

    local shouldShow = false
    if mode == "always" then
        shouldShow = true
    elseif mode == "instance" then
        shouldShow = (metrics ~= nil) and MF.IsDungeonSelected(metrics.run.dungeonKey)
    end

    if not shouldShow then
        f:Hide()
        return
    end

    local lock = MF.Lockouts.GetStatus()
    local freeBags, totalBags = MF.Lockouts.GetBagSpace()

    if metrics then
        local run = metrics.run
        f.title:SetText(run.dungeonKey or "Active Farm")
        local stateBadge = run.isInside and "|cff4ade80IN INSTANCE|r" or "|cfffbbf24OUTSIDE (VENDOR/RESET)|r"
        f.statusLine:SetText(stateBadge)
        f.timerVal:SetText(MF.FormatDuration(metrics.insideSeconds))
        f.gphVal:SetText(MF.FormatCoins(metrics.totalGph, true) .. "/hr")
        f.moneyLine:SetText(string.format("Raw: %s   Total: %s",
            MF.FormatCoins(metrics.rawGold, true),
            MF.FormatCoins(metrics.totalValue, true)
        ))
        local deathCol = metrics.deaths > 0 and "|cffff6b6b" or "|cff4ade80"
        f.deathLine:SetText(string.format("Deaths: %s%d|r   Bags: %s%d/%d|r",
            deathCol, metrics.deaths,
            freeBags <= 6 and "|cffff6b6b" or "|cff4ade80", freeBags, totalBags
        ))
    else
        f.title:SetText("MageFarm Ready")
        f.statusLine:SetText("|cff7f8ea3Enter an instance to start tracking|r")
        f.timerVal:SetText("00:00")
        f.gphVal:SetText("0g/hr")
        f.moneyLine:SetText("Raw: 0c   Total: 0c")
        f.deathLine:SetText(string.format("Deaths: 0   Bags: %s%d/%d|r",
            freeBags <= 6 and "|cffff6b6b" or "|cff4ade80", freeBags, totalBags
        ))
    end

    local lockCol = lock.atCap and "|cffff6b6b" or (lock.used >= 4 and "|cfffbbf24" or "|cff3fc7eb")
    local nextStr = (lock.used > 0 and lock.nextFreeIn > 0) and ("  (" .. MF.FormatDuration(lock.nextFreeIn) .. ")") or ""
    f.lockLine:SetText(string.format("5/hr Lockouts: %s%d/%d|r%s", lockCol, lock.used, lock.max, nextStr))

    f:Show()
end

function MF.UI.ToggleHUD()
    local f = EnsureHUD()
    if f:IsShown() then
        manualHidden = true
        f:Hide()
    else
        manualHidden = false
        if MF.db and MF.db.settings then
            if not MF.RunTracker.GetActiveRun() and MF.db.settings.hudMode ~= "always" then
                MF.db.settings.hudMode = "always"
            end
        end
        MF.UI.RefreshHUD()
    end
end

MF:RegisterCallback("ADDON_READY", function()
    MF.UI.RefreshHUD()
end)
MF:RegisterCallback("RUN_UPDATED", function()
    manualHidden = false
    MF.UI.RefreshHUD()
    if MF.UI.RefreshVisibleViews then
        MF.UI.RefreshVisibleViews()
    end
end)
MF:RegisterCallback("RUN_TICK", function()
    if hudFrame and hudFrame:IsShown() then
        MF.UI.RefreshHUD()
    end
end)
MF:RegisterCallback("BAGS_UPDATED", function()
    if hudFrame and hudFrame:IsShown() then
        MF.UI.RefreshHUD()
    end
end)
MF:RegisterCallback("LOCKOUTS_CHANGED", function()
    if hudFrame and hudFrame:IsShown() then
        MF.UI.RefreshHUD()
    end
end)
MF:RegisterCallback("LOCKOUT_TICK", function()
    if hudFrame and hudFrame:IsShown() then
        MF.UI.RefreshHUD()
    end
end)
