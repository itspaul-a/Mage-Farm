local _, MF = ...

MF.UI = MF.UI or {}

local toastFrame
local hideTimer

local function EnsureToast()
    if toastFrame then return toastFrame end

    local f = CreateFrame("Button", "MageFarmToastFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(350, 88)
    f:SetPoint("TOP", UIParent, "TOP", 0, -110)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    MF.UI.ApplyBackdrop(f, { 0.05, 0.08, 0.16, 0.96 }, MF.UI.COL.gold, 1)

    local art = f:CreateTexture(nil, "ARTWORK")
    art:SetSize(64, 64)
    art:SetPoint("LEFT", f, "LEFT", 12, 0)
    f.art = art

    local header = MF.UI.CreateFont(f, 12, MF.UI.COL.gold, "LEFT")
    header:SetPoint("TOPLEFT", art, "TOPRIGHT", 12, -2)
    header:SetPoint("RIGHT", f, "RIGHT", -12, 0)
    f.header = header

    local metrics = MF.UI.CreateFont(f, 11, MF.UI.COL.text, "LEFT")
    metrics:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -4)
    metrics:SetPoint("RIGHT", f, "RIGHT", -12, 0)
    f.metrics = metrics

    local highlight = MF.UI.CreateFont(f, 11, MF.UI.COL.good, "LEFT")
    highlight:SetPoint("TOPLEFT", metrics, "BOTTOMLEFT", 0, -5)
    highlight:SetPoint("RIGHT", f, "RIGHT", -12, 0)
    f.highlight = highlight

    f:SetScript("OnClick", function(self)
        self:Hide()
        if self._dungeonKey and MF.UI.ShowDungeonDetail then
            MF.UI.ShowDungeonDetail(self._dungeonKey)
        end
    end)

    f:Hide()
    toastFrame = f
    return f
end

function MF.UI.ShowCompletionToast(run, achievements)
    if not run or not (MF.db and MF.db.settings and MF.db.settings.showToast) then
        return
    end
    if not MF.IsDungeonSelected(run.dungeonKey) then
        return
    end

    local f = EnsureToast()
    f._dungeonKey = run.dungeonKey

    local tex, tc = MF.GetDungeonArt(run.dungeonKey)
    f.art:SetTexture(tex)
    f.art:SetTexCoord(tc[1], tc[2], tc[3], tc[4])

    local total = (run.rawGold or 0) + (run.vendorValue or 0) + (run.ahValue or 0)
    local sec = math.max(1, run.insideSeconds or 1)
    local gph = (total * 3600) / sec
    local deaths = run.deaths or 0

    local hasReward = achievements and #achievements > 0
    if run.failed then
        f:SetBackdropBorderColor(MF.UI.COL.bad[1], MF.UI.COL.bad[2], MF.UI.COL.bad[3], 1)
        f.header:SetText(run.dungeonKey .. "  |cffff6b6b— Run Failed|r")
        f.highlight:SetText("Logged as failed run • Click to view dungeon stats")
        f.highlight:SetTextColor(MF.UI.COL.bad[1], MF.UI.COL.bad[2], MF.UI.COL.bad[3], 1)
    elseif hasReward then
        f:SetBackdropBorderColor(MF.UI.COL.gold[1], MF.UI.COL.gold[2], MF.UI.COL.gold[3], 1)
        f.header:SetText(run.dungeonKey .. "  |cff4ade80— " .. achievements[1].title .. "|r")
        f.highlight:SetText(achievements[1].detail or "Click to inspect run stats")
        f.highlight:SetTextColor(MF.UI.COL.good[1], MF.UI.COL.good[2], MF.UI.COL.good[3], 1)
    else
        f:SetBackdropBorderColor(MF.UI.COL.accent[1], MF.UI.COL.accent[2], MF.UI.COL.accent[3], 1)
        f.header:SetText(run.dungeonKey .. " Run Complete")
        f.highlight:SetText(deaths == 0 and "Clean 0-death run! Click for stats" or "Click to view dungeon stats")
        f.highlight:SetTextColor(MF.UI.COL.accent[1], MF.UI.COL.accent[2], MF.UI.COL.accent[3], 1)
    end

    f.metrics:SetText(string.format(
        "%s  |  Raw: %s  |  %s/hr  |  Deaths: %d",
        MF.FormatDuration(sec),
        MF.FormatCoins(run.rawGold or 0, true),
        MF.FormatCoins(gph, true),
        deaths
    ))

    if not run.failed and MF.db.settings.playSounds and PlaySound and SOUNDKIT then
        local kit = hasReward and (SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 or SOUNDKIT.IG_QUEST_COMPLETE) or SOUNDKIT.IG_QUEST_LIST_COMPLETE
        if kit then pcall(PlaySound, kit) end
    end

    f:SetAlpha(1)
    f:Show()

    if hideTimer and hideTimer.Cancel then
        hideTimer:Cancel()
    end
    if C_Timer and C_Timer.NewTimer then
        hideTimer = C_Timer.NewTimer(6.5, function()
            if toastFrame and toastFrame:IsShown() then
                toastFrame:Hide()
            end
        end)
    end
end

MF:RegisterCallback("RUN_FINISHED", function(run, achievements)
    if run then
        MF.UI.ShowCompletionToast(run, achievements)
    end
    if MF.UI.RefreshVisibleViews then
        MF.UI.RefreshVisibleViews()
    end
end)
