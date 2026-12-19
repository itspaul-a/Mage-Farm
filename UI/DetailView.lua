local _, MF = ...

MF.UI = MF.UI or {}

local detailBuilt = false
local currentKey
local activeRunsTab = "history" -- "history", "time", "gold", "outcomes"
local runRowPool = {}
local dropRowPool = {}
local dungeonGoalModal

local function OpenDungeonGoalModal(dungeonKey)
    if not dungeonKey then return end
    if not dungeonGoalModal then
        local parent = MF.UI.EnsureMainWindow()
        local f = CreateFrame("Frame", "MageFarmDungeonGoalModal", parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        f:SetSize(330, 195)
        f:SetPoint("CENTER", parent, "CENTER", 0, 0)
        f:SetFrameStrata("DIALOG")
        f:SetToplevel(true)
        f:EnableMouse(true)
        MF.UI.ApplyBackdrop(f, MF.UI.COL.bg, MF.UI.COL.accent, 1)

        local title = MF.UI.CreateFont(f, 13, MF.UI.COL.accent, "LEFT")
        title:SetPoint("TOPLEFT", 16, -14)
        f.title = title

        local typeBtn = MF.UI.CreateButton(f, 200, 24, "Goal Type: Gold Earned")
        typeBtn:SetPoint("TOPLEFT", 16, -46)
        typeBtn:SetScript("OnClick", function()
            f._type = (f._type == "gold") and "runs" or "gold"
            typeBtn:SetLabel(f._type == "runs" and "Goal Type: Run Count" or "Goal Type: Gold Earned")
            f.amtLbl:SetText(f._type == "runs" and "Target Runs:" or "Target Gold:")
        end)
        f.typeBtn = typeBtn

        local amtLbl = MF.UI.CreateFont(f, 11, MF.UI.COL.sub, "LEFT")
        amtLbl:SetPoint("TOPLEFT", 16, -86)
        f.amtLbl = amtLbl

        local amtBox = CreateFrame("EditBox", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
        amtBox:SetSize(120, 24)
        amtBox:SetPoint("LEFT", amtLbl, "RIGHT", 10, 0)
        amtBox:SetAutoFocus(false)
        amtBox:SetNumeric(true)
        amtBox:SetFont(STANDARD_TEXT_FONT, 11, "")
        amtBox:SetTextColor(1, 0.82, 0.2, 1)
        amtBox:SetTextInsets(6, 6, 0, 0)
        MF.UI.ApplyBackdrop(amtBox, MF.UI.COL.trackBg, MF.UI.COL.border, 1)
        f.amtBox = amtBox

        local clearBtn = MF.UI.CreateButton(f, 84, 24, "Clear Goal", "danger")
        clearBtn:SetPoint("BOTTOMLEFT", 16, 14)
        clearBtn:SetScript("OnClick", function()
            MF.db.dungeonGoals[f._key] = nil
            f:Hide()
            MF.UI.RefreshDetail(f._key)
        end)

        local saveBtn = MF.UI.CreateButton(f, 84, 24, "Save", "gold")
        saveBtn:SetPoint("BOTTOMRIGHT", -16, 14)
        saveBtn:SetScript("OnClick", function()
            local amt = math.max(1, tonumber(amtBox:GetText()) or 50)
            local target = (f._type == "runs") and amt or (amt * 10000)
            MF.db.dungeonGoals[f._key] = {
                type = f._type,
                target = target,
                label = (f._type == "runs") and (amt .. " Runs") or (amt .. "g Farmed"),
            }
            f:Hide()
            MF.UI.RefreshDetail(f._key)
        end)

        local cancelBtn = MF.UI.CreateButton(f, 70, 24, "Cancel")
        cancelBtn:SetPoint("RIGHT", saveBtn, "LEFT", -6, 0)
        cancelBtn:SetScript("OnClick", function() f:Hide() end)

        dungeonGoalModal = f
    end

    local existing = MF.db.dungeonGoals and MF.db.dungeonGoals[dungeonKey]
    dungeonGoalModal._key = dungeonKey
    dungeonGoalModal._type = (existing and existing.type) or "gold"
    dungeonGoalModal.title:SetText("Goal: " .. dungeonKey)
    dungeonGoalModal.typeBtn:SetLabel(dungeonGoalModal._type == "runs" and "Goal Type: Run Count" or "Goal Type: Gold Earned")
    dungeonGoalModal.amtLbl:SetText(dungeonGoalModal._type == "runs" and "Target Runs:" or "Target Gold:")
    if existing and existing.target then
        local displayAmt = (dungeonGoalModal._type == "runs") and existing.target or math.floor(existing.target / 10000)
        dungeonGoalModal.amtBox:SetText(tostring(displayAmt))
    else
        dungeonGoalModal.amtBox:SetText(dungeonGoalModal._type == "runs" and "25" or "200")
    end
    dungeonGoalModal:Show()
end

local function CreateKPICard(parent, titleText)
    local card = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    card:SetSize(288, 72)
    MF.UI.ApplyBackdrop(card, MF.UI.COL.card, MF.UI.COL.border, 1)

    local lbl = MF.UI.CreateFont(card, 10, MF.UI.COL.muted, "LEFT")
    lbl:SetPoint("TOPLEFT", 10, -8)
    lbl:SetText(titleText)

    local val = MF.UI.CreateFont(card, 15, MF.UI.COL.text, "LEFT")
    val:SetPoint("TOPLEFT", lbl, "BOTTOMLEFT", 0, -4)
    val:SetPoint("RIGHT", card, "RIGHT", -10, 0)
    card.val = val

    local sub = MF.UI.CreateFont(card, 10, MF.UI.COL.sub, "LEFT")
    sub:SetPoint("BOTTOMLEFT", 10, 8)
    sub:SetPoint("RIGHT", card, "RIGHT", -10, 0)
    card.sub = sub

    return card
end

local function EnsureDetailUI()
    if detailBuilt then return end
    local f = MF.UI.EnsureMainWindow()
    local root = f.detailContainer

    -- Hero Banner
    local hero = CreateFrame("Frame", nil, root, BackdropTemplateMixin and "BackdropTemplate" or nil)
    hero:SetPoint("TOPLEFT", 10, -10)
    hero:SetPoint("TOPRIGHT", -10, -10)
    hero:SetHeight(110)
    MF.UI.ApplyBackdrop(hero, MF.UI.COL.header, MF.UI.COL.border, 1)

    local heroArt = hero:CreateTexture(nil, "BACKGROUND")
    heroArt:SetPoint("TOPLEFT", 2, -2)
    heroArt:SetPoint("BOTTOMRIGHT", -2, 2)
    heroArt:SetVertexColor(0.35, 0.42, 0.55, 0.35)
    root.heroArt = heroArt

    -- Framed full-brightness 2:1 dungeon image showcase on the left of the banner.
    local artFrame = CreateFrame("Frame", nil, hero, BackdropTemplateMixin and "BackdropTemplate" or nil)
    artFrame:SetSize(188, 94)
    artFrame:SetPoint("LEFT", hero, "LEFT", 10, 0)
    MF.UI.ApplyBackdrop(artFrame, MF.UI.COL.trackBg, MF.UI.COL.accent, 1)

    local heroThumb = artFrame:CreateTexture(nil, "ARTWORK")
    heroThumb:SetPoint("TOPLEFT", 2, -2)
    heroThumb:SetPoint("BOTTOMRIGHT", -2, 2)
    heroThumb:SetVertexColor(1, 1, 1, 1)
    root.heroThumb = heroThumb

    local backBtn = MF.UI.CreateButton(hero, 126, 24, "< Back to Dungeons", "primary")
    backBtn:SetPoint("TOPLEFT", artFrame, "TOPRIGHT", 14, -2)
    backBtn:SetScript("OnClick", function() MF.UI.ShowHome() end)

    local goalBtn = MF.UI.CreateButton(hero, 100, 24, "Set Goal", "gold")
    goalBtn:SetPoint("LEFT", backBtn, "RIGHT", 8, 0)
    goalBtn:SetScript("OnClick", function() OpenDungeonGoalModal(currentKey) end)

    local resetBtn = MF.UI.CreateButton(hero, 114, 24, "Reset Instances")
    resetBtn:SetPoint("LEFT", goalBtn, "RIGHT", 8, 0)
    resetBtn:SetScript("OnClick", function()
        if IsInInstance and IsInInstance() then
            MF.Print("Step outside the instance portal before resetting instances.")
            return
        end
        if ResetInstances then
            ResetInstances()
        end
    end)
    root.resetBtn = resetBtn

    local dTitle = MF.UI.CreateFont(hero, 18, MF.UI.COL.text, "LEFT")
    dTitle:SetPoint("TOPLEFT", backBtn, "BOTTOMLEFT", 0, -10)
    root.dTitle = dTitle

    local dTip = MF.UI.CreateFont(hero, 10, MF.UI.COL.sub, "LEFT")
    dTip:SetPoint("TOPLEFT", dTitle, "BOTTOMLEFT", 0, -4)
    dTip:SetWidth(420)
    root.dTip = dTip

    local masteryLabel = MF.UI.CreateFont(hero, 11, MF.UI.COL.gold, "RIGHT")
    masteryLabel:SetPoint("TOPRIGHT", -14, -44)
    root.masteryLabel = masteryLabel

    local masteryBar = MF.UI.CreateProgressBar(hero, 220, 12, MF.UI.COL.accent)
    masteryBar:SetPoint("TOPRIGHT", masteryLabel, "BOTTOMRIGHT", 0, -6)
    root.masteryBar = masteryBar

    -- Dungeon Goal Strip (optional / compact)
    local goalBar = MF.UI.CreateProgressBar(root, 900, 16, MF.UI.COL.gold)
    goalBar:SetPoint("TOPLEFT", hero, "BOTTOMLEFT", 0, -8)
    goalBar:SetPoint("TOPRIGHT", hero, "BOTTOMRIGHT", 0, -8)
    root.goalBar = goalBar

    -- 6 KPI Cards (2 rows x 3 cols)
    local kpiAnchor = CreateFrame("Frame", nil, root)
    kpiAnchor:SetPoint("TOPLEFT", goalBar, "BOTTOMLEFT", 0, -8)
    kpiAnchor:SetPoint("TOPRIGHT", goalBar, "BOTTOMRIGHT", 0, -8)
    kpiAnchor:SetHeight(152)
    root.kpiAnchor = kpiAnchor

    local titles = {
        "RAW GOLD EARNED",
        "LOOT & TOTAL VALUE",
        "GOLD PER HOUR (GPH)",
        "RUN TIMING",
        "DEATHS & CLEAN STREAK",
        "NET PROFIT & REPAIRS",
    }
    root.kpis = {}
    for i, t in ipairs(titles) do
        local kpi = CreateKPICard(kpiAnchor, t)
        local col = (i - 1) % 3
        local row = math.floor((i - 1) / 3)
        kpi:SetPoint("TOPLEFT", kpiAnchor, "TOPLEFT", col * 304, -(row * 80))
        root.kpis[i] = kpi
    end

    -- Bottom Split: Left = Run History, Right = Notable Drops
    local runsPanel = CreateFrame("Frame", nil, root, BackdropTemplateMixin and "BackdropTemplate" or nil)
    runsPanel:SetPoint("TOPLEFT", kpiAnchor, "BOTTOMLEFT", 0, -8)
    runsPanel:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 10, 10)
    runsPanel:SetWidth(548)
    MF.UI.ApplyBackdrop(runsPanel, MF.UI.COL.panel, MF.UI.COL.border, 1)

    local runsHeader = MF.UI.CreateFont(runsPanel, 12, MF.UI.COL.accent, "LEFT")
    runsHeader:SetPoint("TOPLEFT", 12, -10)
    runsHeader:SetPoint("RIGHT", -240, 0)
    runsHeader:SetText("Run History  |cff7f8ea3(Right-click to delete)|r")
    root.runsHeader = runsHeader

    -- Tab buttons at top-right of Run History panel
    local tabDefs = {
        { id = "history",  label = "History", w = 58 },
        { id = "time",     label = "Time",    w = 46 },
        { id = "gold",     label = "Gold",    w = 46 },
        { id = "outcomes", label = "W/F",     w = 44 },
    }
    root.runsTabs = {}
    local prevTab
    for i = #tabDefs, 1, -1 do
        local def = tabDefs[i]
        local btn = MF.UI.CreateButton(runsPanel, def.w, 20, def.label)
        if not prevTab then
            btn:SetPoint("TOPRIGHT", -10, -7)
        else
            btn:SetPoint("RIGHT", prevTab, "LEFT", -4, 0)
        end
        btn._tabID = def.id
        btn:SetScript("OnClick", function()
            activeRunsTab = def.id
            if currentKey then
                MF.UI.RefreshDetail(currentKey)
            end
        end)
        root.runsTabs[def.id] = btn
        prevTab = btn
    end

    local runsScroll = CreateFrame("ScrollFrame", "MageFarmDetailRunsScroll", runsPanel, "UIPanelScrollFrameTemplate")
    runsScroll:SetPoint("TOPLEFT", 10, -32)
    runsScroll:SetPoint("BOTTOMRIGHT", -28, 10)
    root.runsScroll = runsScroll

    local runsContent = CreateFrame("Frame", nil, runsScroll)
    runsContent:SetWidth(506)
    runsContent:SetHeight(240)
    runsScroll:SetScrollChild(runsContent)
    root.runsContent = runsContent

    local runsEmpty = MF.UI.CreateFont(runsPanel, 11, MF.UI.COL.muted, "CENTER")
    runsEmpty:SetPoint("CENTER", runsScroll, "CENTER", 0, 0)
    runsEmpty:SetText("No runs logged in this dungeon yet.\nEnter the portal and start pulling!")
    root.runsEmpty = runsEmpty

    root.graphState = MF.UI.RunGraphs.Create(runsPanel)

    local dropsPanel = CreateFrame("Frame", nil, root, BackdropTemplateMixin and "BackdropTemplate" or nil)
    dropsPanel:SetPoint("TOPLEFT", runsPanel, "TOPRIGHT", 10, 0)
    dropsPanel:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -10, 10)
    MF.UI.ApplyBackdrop(dropsPanel, MF.UI.COL.panel, MF.UI.COL.border, 1)

    local dropsHeader = MF.UI.CreateFont(dropsPanel, 12, MF.UI.COL.gold, "LEFT")
    dropsHeader:SetPoint("TOPLEFT", 12, -10)
    dropsHeader:SetText("Notable Drops & Gold Mix")

    local mixLabel = MF.UI.CreateFont(dropsPanel, 10, MF.UI.COL.sub, "LEFT")
    mixLabel:SetPoint("TOPLEFT", 12, -30)
    mixLabel:SetPoint("RIGHT", -12, 0)
    root.mixLabel = mixLabel

    local dropsScroll = CreateFrame("ScrollFrame", "MageFarmDetailDropsScroll", dropsPanel, "UIPanelScrollFrameTemplate")
    dropsScroll:SetPoint("TOPLEFT", 10, -52)
    dropsScroll:SetPoint("BOTTOMRIGHT", -28, 10)

    local dropsContent = CreateFrame("Frame", nil, dropsScroll)
    dropsContent:SetWidth(300)
    dropsContent:SetHeight(220)
    dropsScroll:SetScrollChild(dropsContent)
    root.dropsContent = dropsContent

    local dropsEmpty = MF.UI.CreateFont(dropsPanel, 11, MF.UI.COL.muted, "CENTER")
    dropsEmpty:SetPoint("CENTER", dropsScroll, "CENTER", 0, 0)
    dropsEmpty:SetText("No notable drops logged yet.")
    root.dropsEmpty = dropsEmpty

    detailBuilt = true
end

function MF.UI.RefreshDetail(dungeonKey)
    EnsureDetailUI()
    currentKey = dungeonKey
    local root = MF.UI.EnsureMainWindow().detailContainer
    local info = MF.DUNGEON_BY_KEY[dungeonKey]
    local st = MF.Progress.GetDungeonStats(dungeonKey)

    local tex, tc = MF.GetDungeonArt(dungeonKey)
    root.heroArt:SetTexture(tex)
    root.heroArt:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
    root.heroThumb:SetTexture(tex)
    root.heroThumb:SetTexCoord(tc[1], tc[2], tc[3], tc[4])

    root.dTitle:SetText(dungeonKey .. (info and ("  |cff7f8ea3Lv " .. info.levels .. "|r") or ""))
    root.dTip:SetText((info and info.mageTip) or "")

    root.masteryLabel:SetText(string.format("Mastery: |cff%s%s|r", st.mastery.hex, st.mastery.name))
    local masteryMsg = st.mastery.nextName
        and string.format("%d pts to %s", st.mastery.needed, st.mastery.nextName)
        or "Maximum Mastery Reached!"
    root.masteryBar:SetProgress(st.mastery.progressFrac, masteryMsg, st.mastery.color)

    if st.goal then
        local gText = st.goal.type == "runs"
            and string.format("Dungeon Goal (%s): %d / %d runs (%.0f%%)", st.goal.label or "", st.goal.current, st.goal.target, st.goal.pct * 100)
            or string.format("Dungeon Goal (%s): %s / %s (%.0f%%)", st.goal.label or "", MF.FormatCoinsText(st.goal.current), MF.FormatCoinsText(st.goal.target), st.goal.pct * 100)
        root.goalBar:SetProgress(st.goal.pct, gText, st.goal.completed and MF.UI.COL.good or MF.UI.COL.gold)
    else
        root.goalBar:SetProgress(0, "No dungeon goal set — click 'Set Goal' above to create a farm target", MF.UI.COL.accent)
    end

    -- Populate 6 KPIs
    local k = root.kpis
    k[1].val:SetText(MF.FormatCoins(st.totalRawGold))
    k[1].sub:SetText(string.format("Avg/Run: %s  •  Best: %s", MF.FormatCoins(st.avgRawGold, true), MF.FormatCoins(st.bestRawGold, true)))

    k[2].val:SetText(MF.FormatCoins(st.totalValue))
    k[2].sub:SetText(string.format("Vendor: %s  •  AH: %s", MF.FormatCoins(st.totalVendorValue, true), MF.FormatCoins(st.totalAhValue, true)))

    k[3].val:SetText(MF.FormatCoins(st.avgTotalGph, true) .. "/hr")
    k[3].sub:SetText(string.format("Raw GPH: %s/hr  •  PB: %s/hr", MF.FormatCoins(st.avgRawGph, true), MF.FormatCoins(st.bestTotalGph, true)))

    k[4].val:SetText(st.runsCount > 0 and MF.FormatDuration(st.avgTimeSec) or "--:--")
    k[4].sub:SetText(string.format("Best PB: %s  •  Total: %s",
        st.bestTimeSec and MF.FormatDuration(st.bestTimeSec) or "--",
        MF.FormatDuration(st.totalInsideSec, true)
    ))

    k[5].val:SetText(string.format("%d Deaths  |cff4ade80(%.0f%% Clean)|r", st.totalDeaths, st.cleanRate))
    k[5].sub:SetText(string.format("Failed: |cffff6b6b%d|r  •  Streak: %d  •  Best: %d", st.failedRuns, st.currentCleanStreak, st.bestCleanStreak))

    k[6].val:SetText(MF.FormatCoins(st.netValue))
    local failedRunSummary = st.failedRuns > 0 and string.format(" (|cffff6b6b%d failed|r)", st.failedRuns) or ""
    k[6].sub:SetText(string.format("%d Runs%s  •  Repairs: %s", st.runsCount, failedRunSummary, MF.FormatCoins(st.totalRepairCost, true)))

    -- Mix breakdown
    if st.totalValue > 0 then
        local rawPct = (st.totalRawGold / st.totalValue) * 100
        local venPct = (st.totalVendorValue / st.totalValue) * 100
        local ahPct = (st.totalAhValue / st.totalValue) * 100
        root.mixLabel:SetText(string.format("Raw: |cffffd100%.0f%%|r  •  Vendor: |cffd8dde6%.0f%%|r  •  AH: |cff3fc7eb%.0f%%|r", rawPct, venPct, ahPct))
    else
        root.mixLabel:SetText("Raw: 0%  •  Vendor: 0%  •  AH: 0%")
    end

    -- Update Run History / Graph tab styling and header text
    if root.runsTabs then
        for tabID, btn in pairs(root.runsTabs) do
            if tabID == activeRunsTab then
                btn._baseBg = { 0.11, 0.30, 0.44, 0.96 }
                btn._baseBd = MF.UI.COL.accent
                btn:SetBackdropColor(0.11, 0.30, 0.44, 0.96)
                btn:SetBackdropBorderColor(MF.UI.COL.accent[1], MF.UI.COL.accent[2], MF.UI.COL.accent[3], 1)
                btn.label:SetTextColor(MF.UI.COL.text[1], MF.UI.COL.text[2], MF.UI.COL.text[3], 1)
            else
                btn._baseBg = MF.UI.COL.card
                btn._baseBd = MF.UI.COL.border
                btn:SetBackdropColor(MF.UI.COL.card[1], MF.UI.COL.card[2], MF.UI.COL.card[3], 0.96)
                btn:SetBackdropBorderColor(MF.UI.COL.border[1], MF.UI.COL.border[2], MF.UI.COL.border[3], 1)
                btn.label:SetTextColor(MF.UI.COL.sub[1], MF.UI.COL.sub[2], MF.UI.COL.sub[3], 1)
            end
        end
    end

    local runs = MF.GetScopeRuns(dungeonKey)

    if activeRunsTab ~= "history" then
        if activeRunsTab == "time" then
            root.runsHeader:SetText("Time per Run  |cff7f8ea3(dashed: avg • red: failed)|r")
        elseif activeRunsTab == "gold" then
            root.runsHeader:SetText("Gold per Run  |cff7f8ea3(|cffffd100raw|cff7f8ea3 • |cff3fc7ebloot|cff7f8ea3)|r")
        else
            root.runsHeader:SetText("Wins & Fails  |cff7f8ea3(|cff4ade80wins|cff7f8ea3 vs |cffff6b6bfails|cff7f8ea3)|r")
        end
        root.runsScroll:Hide()
        root.runsEmpty:Hide()
        MF.UI.RunGraphs.Render(root.graphState, activeRunsTab, runs, st)
    else
        root.runsHeader:SetText("Run History  |cff7f8ea3(Right-click to delete)|r")
        MF.UI.RunGraphs.Hide(root.graphState)
        root.runsScroll:Show()

        -- Populate Run History (live active run first if in this dungeon, then newest completed first)
        local displayList = {}
        if st.activeRun then
            displayList[#displayList + 1] = { isLive = true, run = st.activeRun }
        end
        for i = #runs, 1, -1 do
            displayList[#displayList + 1] = { isLive = false, run = runs[i] }
        end

        for _, row in ipairs(runRowPool) do row:Hide() end

        if #displayList == 0 then
            root.runsEmpty:Show()
            root.runsContent:SetHeight(120)
        else
            root.runsEmpty:Hide()
            local rowH, gap = 36, 4
            for idx, item in ipairs(displayList) do
                local run = item.run
                local isLive = item.isLive
                local row = runRowPool[idx]
                if not row then
                    row = CreateFrame("Button", nil, root.runsContent, BackdropTemplateMixin and "BackdropTemplate" or nil)
                    row:SetHeight(rowH)
                    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                    MF.UI.ApplyBackdrop(row, MF.UI.COL.card, MF.UI.COL.border, 1)

                    local mainLine = MF.UI.CreateFont(row, 11, MF.UI.COL.text, "LEFT")
                    mainLine:SetPoint("TOPLEFT", 10, -5)
                    mainLine:SetPoint("RIGHT", -90, 0)
                    row.mainLine = mainLine

                    local subLine = MF.UI.CreateFont(row, 9, MF.UI.COL.muted, "LEFT")
                    subLine:SetPoint("BOTTOMLEFT", 10, 5)
                    subLine:SetPoint("RIGHT", -90, 0)
                    row.subLine = subLine

                    local rightLine = MF.UI.CreateFont(row, 10, MF.UI.COL.gold, "RIGHT")
                    rightLine:SetPoint("RIGHT", -10, 0)
                    row.rightLine = rightLine

                    row:SetScript("OnEnter", function(self)
                        self:SetBackdropColor(MF.UI.COL.cardHover[1], MF.UI.COL.cardHover[2], MF.UI.COL.cardHover[3], 1)
                        local r = self._run
                        if not r then return end
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        if self._isLive then
                            GameTooltip:AddLine("Active Run (Live)", 0.25, 0.78, 0.92)
                        elseif r.failed then
                            GameTooltip:AddLine("Run #" .. tostring(r.id or idx) .. " (Failed)", 0.97, 0.44, 0.44)
                        else
                            GameTooltip:AddLine("Run #" .. tostring(r.id or idx), 0.25, 0.78, 0.92)
                        end
                        GameTooltip:AddDoubleLine("Inside Time:", MF.FormatDuration(r.insideSeconds), 0.8, 0.85, 0.95, 1, 1, 1)
                        if (r.outsideSeconds or 0) > 0 then
                            GameTooltip:AddDoubleLine("Outside Time:", MF.FormatDuration(r.outsideSeconds), 0.8, 0.85, 0.95, 0.75, 0.75, 0.8)
                        end
                        GameTooltip:AddDoubleLine("Raw Gold:", MF.FormatCoinsText(r.rawGold), 0.8, 0.85, 0.95, 1, 0.82, 0.2)
                        GameTooltip:AddDoubleLine("Vendor Loot:", MF.FormatCoinsText(r.vendorValue), 0.8, 0.85, 0.95, 0.85, 0.9, 0.95)
                        if (r.ahValue or 0) > 0 then
                            GameTooltip:AddDoubleLine("AH Bonus:", MF.FormatCoinsText(r.ahValue), 0.8, 0.85, 0.95, 0.25, 0.78, 0.92)
                        end
                        if (r.repairCost or 0) > 0 then
                            GameTooltip:AddDoubleLine("Repairs:", "-" .. MF.FormatCoinsText(r.repairCost), 0.8, 0.85, 0.95, 0.97, 0.44, 0.44)
                        end
                        GameTooltip:AddDoubleLine("Deaths:", tostring(r.deaths or 0), 0.8, 0.85, 0.95, 1, 1, 1)
                        GameTooltip:AddDoubleLine("Mobs Killed:", tostring(r.mobsKilled or 0), 0.8, 0.85, 0.95, 1, 1, 1)
                        GameTooltip:AddLine(" ")
                        if self._isLive then
                            GameTooltip:AddLine("Left-click to finish & save this run now", 0.3, 0.9, 0.5)
                            GameTooltip:AddLine("Shift+Left-click to mark run as failed", 0.98, 0.70, 0.24)
                            GameTooltip:AddLine("Right-click to discard active run", 0.97, 0.44, 0.44)
                        else
                            GameTooltip:AddLine("Right-click to delete this run", 0.97, 0.44, 0.44)
                        end
                        GameTooltip:Show()
                    end)
                    row:SetScript("OnLeave", function(self)
                        local bg
                        if self._isLive then
                            bg = { 0.08, 0.18, 0.28, 0.96 }
                        elseif self._isFailed then
                            bg = { 0.20, 0.08, 0.10, 0.96 }
                        else
                            bg = MF.UI.COL.card
                        end
                        self:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
                        GameTooltip:Hide()
                    end)
                    row:SetScript("OnClick", function(self, button)
                        if self._isLive then
                            if button == "RightButton" then
                                MF.RunTracker.FinishRun(true)
                            elseif IsShiftKeyDown and IsShiftKeyDown() then
                                MF.RunTracker.FinishRun(false, true)
                                MF.Print("Active run marked as failed and saved.")
                            else
                                MF.RunTracker.FinishRun(false, false)
                            end
                        elseif button == "RightButton" and self._run then
                            MF.RunTracker.DeleteRun(self._dungeonKey, self._run.id)
                        end
                    end)

                    runRowPool[idx] = row
                end

                row._run = run
                row._isLive = isLive
                row._isFailed = (not isLive) and (run.failed and true or false)
                row._dungeonKey = dungeonKey
                if isLive then
                    MF.UI.ApplyBackdrop(row, { 0.08, 0.18, 0.28, 0.96 }, MF.UI.COL.accent, 1)
                elseif row._isFailed then
                    MF.UI.ApplyBackdrop(row, { 0.20, 0.08, 0.10, 0.96 }, MF.UI.COL.bad, 1)
                else
                    MF.UI.ApplyBackdrop(row, MF.UI.COL.card, MF.UI.COL.border, 1)
                end
                row:SetPoint("TOPLEFT", root.runsContent, "TOPLEFT", 0, -((idx - 1) * (rowH + gap)))
                row:SetPoint("TOPRIGHT", root.runsContent, "TOPRIGHT", 0, -((idx - 1) * (rowH + gap)))

                local sec = math.max(1, run.insideSeconds or 1)
                local total = (run.rawGold or 0) + (run.vendorValue or 0) + (run.ahValue or 0)
                local gph = (total * 3600) / sec
                local deaths = run.deaths or 0

                local pbTag = ""
                if isLive then
                    pbTag = " |cff3fc7eb[LIVE]|r"
                elseif row._isFailed then
                    pbTag = " |cffff6b6b[FAILED]|r"
                else
                    if run.id == st.bestTimeRunID then pbTag = pbTag .. " |cff4ade80[FAST]|r" end
                    if run.id == st.bestRawRunID then pbTag = pbTag .. " |cffffd100[RAW PB]|r" end
                    if run.id == st.bestGphRunID and run.id ~= st.bestRawRunID then pbTag = pbTag .. " |cff3fc7eb[GPH PB]|r" end
                end

                row.mainLine:SetText(string.format("%s  •  Raw: %s  •  Loot: %s%s",
                    MF.FormatDuration(sec),
                    MF.FormatCoins(run.rawGold or 0, true),
                    MF.FormatCoins((run.vendorValue or 0) + (run.ahValue or 0), true),
                    pbTag
                ))

                local deathStr = deaths == 0 and "|cff4ade800 deaths|r" or string.format("|cffff6b6b%d %s|r", deaths, deaths == 1 and "death" or "deaths")
                local whenStr
                if isLive then
                    whenStr = "In progress (click: save, Shift+click: fail)"
                elseif row._isFailed then
                    whenStr = "|cffff6b6bFailed|r • " .. MF.FormatAgo(run.endedAt or run.startedAt)
                else
                    whenStr = MF.FormatAgo(run.endedAt or run.startedAt)
                end
                row.subLine:SetText(string.format("%s  •  %s  •  %s",
                    whenStr,
                    deathStr,
                    run.charKey or ""
                ))
                row.rightLine:SetText(MF.FormatCoins(gph, true) .. "/hr")
                row:Show()
            end
            root.runsContent:SetHeight(math.max(120, #displayList * (rowH + gap)))
        end
    end

    -- Populate Notable Drops
    for _, drow in ipairs(dropRowPool) do drow:Hide() end
    local drops = st.notableDrops or {}
    if #drops == 0 then
        root.dropsEmpty:Show()
        root.dropsContent:SetHeight(100)
    else
        root.dropsEmpty:Hide()
        local dRowH, dGap = 30, 4
        for idx, drop in ipairs(drops) do
            local drow = dropRowPool[idx]
            if not drow then
                drow = CreateFrame("Button", nil, root.dropsContent, BackdropTemplateMixin and "BackdropTemplate" or nil)
                drow:SetHeight(dRowH)
                MF.UI.ApplyBackdrop(drow, MF.UI.COL.card, MF.UI.COL.border, 1)

                local ico = drow:CreateTexture(nil, "ARTWORK")
                ico:SetSize(22, 22)
                ico:SetPoint("LEFT", 6, 0)
                ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                drow.ico = ico

                local nameTxt = MF.UI.CreateFont(drow, 10, MF.UI.COL.text, "LEFT")
                nameTxt:SetPoint("LEFT", ico, "RIGHT", 6, 0)
                nameTxt:SetPoint("RIGHT", -78, 0)
                drow.nameTxt = nameTxt

                local valTxt = MF.UI.CreateFont(drow, 10, MF.UI.COL.gold, "RIGHT")
                valTxt:SetPoint("RIGHT", -8, 0)
                drow.valTxt = valTxt

                drow:SetScript("OnEnter", function(self)
                    if self._link then
                        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                        GameTooltip:SetHyperlink(self._link)
                        GameTooltip:Show()
                    end
                end)
                drow:SetScript("OnLeave", function() GameTooltip:Hide() end)

                dropRowPool[idx] = drow
            end

            drow._link = drop.link
            drow:SetPoint("TOPLEFT", root.dropsContent, "TOPLEFT", 0, -((idx - 1) * (dRowH + dGap)))
            drow:SetPoint("TOPRIGHT", root.dropsContent, "TOPRIGHT", 0, -((idx - 1) * (dRowH + dGap)))
            drow.ico:SetTexture(drop.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            drow.nameTxt:SetText(string.format("%s x%d", drop.link or drop.name or "Item", drop.count or 1))
            drow.valTxt:SetText(MF.FormatCoins(drop.totalValue or 0, true))
            drow:Show()
        end
        root.dropsContent:SetHeight(math.max(100, #drops * (dRowH + dGap)))
    end
end
