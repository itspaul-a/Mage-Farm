local _, MF = ...

MF.UI = MF.UI or {}

local homeBuilt = false
local cardPool = {}
local goalEditorFrame

local function OpenGlobalGoalEditor()
    if goalEditorFrame then
        local g = MF.db.globalGoal
        goalEditorFrame.nameBox:SetText(g.name or "Gold Goal")
        goalEditorFrame.goldBox:SetText(tostring(math.floor((g.targetCopper or 10000000) / 10000)))
        goalEditorFrame._mode = g.mode or "farmed"
        goalEditorFrame.modeBtn:SetLabel(goalEditorFrame._mode == "wallet" and "Source: Current Gold" or "Source: Farmed Profit")
        goalEditorFrame:Show()
        return
    end

    local parent = MF.UI.EnsureMainWindow()
    local f = CreateFrame("Frame", "MageFarmGlobalGoalModal", parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(340, 210)
    f:SetPoint("CENTER", parent, "CENTER", 0, 0)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    MF.UI.ApplyBackdrop(f, MF.UI.COL.bg, MF.UI.COL.gold, 1)

    local title = MF.UI.CreateFont(f, 13, MF.UI.COL.gold, "LEFT")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText("Set Global Gold Goal")

    local nameLbl = MF.UI.CreateFont(f, 11, MF.UI.COL.sub, "LEFT")
    nameLbl:SetPoint("TOPLEFT", 16, -44)
    nameLbl:SetText("Goal Name:")

    local nameBox = CreateFrame("EditBox", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    nameBox:SetSize(200, 24)
    nameBox:SetPoint("LEFT", nameLbl, "RIGHT", 10, 0)
    nameBox:SetAutoFocus(false)
    nameBox:SetFont(STANDARD_TEXT_FONT, 11, "")
    nameBox:SetTextColor(1, 1, 1, 1)
    nameBox:SetTextInsets(6, 6, 0, 0)
    MF.UI.ApplyBackdrop(nameBox, MF.UI.COL.trackBg, MF.UI.COL.border, 1)
    f.nameBox = nameBox

    local goldLbl = MF.UI.CreateFont(f, 11, MF.UI.COL.sub, "LEFT")
    goldLbl:SetPoint("TOPLEFT", 16, -80)
    goldLbl:SetText("Target Gold:")

    local goldBox = CreateFrame("EditBox", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    goldBox:SetSize(120, 24)
    goldBox:SetPoint("LEFT", goldLbl, "RIGHT", 8, 0)
    goldBox:SetAutoFocus(false)
    goldBox:SetNumeric(true)
    goldBox:SetFont(STANDARD_TEXT_FONT, 11, "")
    goldBox:SetTextColor(1, 0.82, 0.2, 1)
    goldBox:SetTextInsets(6, 6, 0, 0)
    MF.UI.ApplyBackdrop(goldBox, MF.UI.COL.trackBg, MF.UI.COL.border, 1)
    f.goldBox = goldBox

    local modeBtn = MF.UI.CreateButton(f, 220, 24, "Source: Farmed Profit")
    modeBtn:SetPoint("TOPLEFT", 16, -118)
    modeBtn:SetScript("OnClick", function()
        f._mode = (f._mode == "farmed") and "wallet" or "farmed"
        modeBtn:SetLabel(f._mode == "wallet" and "Source: Current Gold" or "Source: Farmed Profit")
    end)
    f.modeBtn = modeBtn

    local saveBtn = MF.UI.CreateButton(f, 90, 26, "Save", "gold")
    saveBtn:SetPoint("BOTTOMRIGHT", -16, 14)
    saveBtn:SetScript("OnClick", function()
        local g = MF.db.globalGoal
        local nm = strtrim(nameBox:GetText() or "")
        g.name = (nm ~= "") and nm or "Gold Goal"
        local goldAmt = math.max(1, tonumber(goldBox:GetText()) or 100)
        g.targetCopper = goldAmt * 10000
        g.mode = f._mode or "farmed"
        f:Hide()
        if MF.UI.RefreshHome then MF.UI.RefreshHome() end
    end)

    local cancelBtn = MF.UI.CreateButton(f, 80, 26, "Cancel")
    cancelBtn:SetPoint("RIGHT", saveBtn, "LEFT", -8, 0)
    cancelBtn:SetScript("OnClick", function() f:Hide() end)

    goalEditorFrame = f
    OpenGlobalGoalEditor()
end

local function CreateDungeonCard(parent)
    local card = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    card:SetSize(276, 212)
    MF.UI.ApplyBackdrop(card, MF.UI.COL.card, MF.UI.COL.border, 1)

    -- Top 2:1 showcase artwork window (272x136) with full brightness and zero dark scrim.
    local art = card:CreateTexture(nil, "ARTWORK")
    art:SetPoint("TOPLEFT", 2, -2)
    art:SetPoint("TOPRIGHT", -2, -2)
    art:SetHeight(136)
    card.art = art

    -- Clean solid info footer below the artwork so text never obscures the image.
    local footer = CreateFrame("Frame", nil, card)
    footer:SetPoint("TOPLEFT", art, "BOTTOMLEFT", 0, 0)
    footer:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -2, 2)

    local footerBg = footer:CreateTexture(nil, "BACKGROUND")
    footerBg:SetAllPoints(footer)
    footerBg:SetTexture("Interface\\Buttons\\WHITE8X8")
    footerBg:SetVertexColor(0.043, 0.068, 0.130, 0.98)

    local divider = footer:CreateTexture(nil, "BORDER")
    divider:SetPoint("TOPLEFT", 0, 0)
    divider:SetPoint("TOPRIGHT", 0, 0)
    divider:SetHeight(1)
    divider:SetTexture("Interface\\Buttons\\WHITE8X8")
    divider:SetVertexColor(0.22, 0.36, 0.56, 0.95)

    -- Top-left Mastery pill
    local masteryPill = CreateFrame("Frame", nil, card, BackdropTemplateMixin and "BackdropTemplate" or nil)
    masteryPill:SetSize(84, 17)
    masteryPill:SetPoint("TOPLEFT", 7, -7)
    MF.UI.ApplyBackdrop(masteryPill, { 0.03, 0.05, 0.11, 0.82 }, MF.UI.COL.border, 1)
    local masteryTxt = MF.UI.CreateFont(masteryPill, 9, MF.UI.COL.accent, "CENTER")
    masteryTxt:SetPoint("CENTER", 0, 0)
    card.masteryPill = masteryPill
    card.masteryTxt = masteryTxt

    -- Quick hide/remove button shown on hover
    local hideBtn = MF.UI.CreateButton(card, 18, 17, "x", "danger")
    hideBtn:SetPoint("TOPRIGHT", -7, -7)
    hideBtn:Hide()
    hideBtn:SetScript("OnClick", function()
        if card._dungeonKey and MF.db and MF.db.selectedDungeons then
            MF.db.selectedDungeons[card._dungeonKey] = nil
            GameTooltip:Hide()
            MF.UI.RefreshHome()
        end
    end)
    hideBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Hide from Main Screen", 0.97, 0.44, 0.44)
        GameTooltip:AddLine("Your saved runs & stats are kept safely.", 0.78, 0.84, 0.94)
        GameTooltip:Show()
    end)
    hideBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    card.hideBtn = hideBtn

    -- Top-right Streak / Active badge
    local badgePill = CreateFrame("Frame", nil, card, BackdropTemplateMixin and "BackdropTemplate" or nil)
    badgePill:SetSize(80, 17)
    badgePill:SetPoint("TOPRIGHT", -7, -7)
    MF.UI.ApplyBackdrop(badgePill, { 0.03, 0.05, 0.11, 0.82 }, MF.UI.COL.border, 1)
    local badgeTxt = MF.UI.CreateFont(badgePill, 9, MF.UI.COL.good, "CENTER")
    badgeTxt:SetPoint("CENTER", 0, 0)
    card.badgePill = badgePill
    card.badgeTxt = badgeTxt

    -- Dungeon Name + Level inside footer
    local title = MF.UI.CreateFont(footer, 12, MF.UI.COL.text, "LEFT")
    title:SetPoint("TOPLEFT", footer, "TOPLEFT", 9, -7)
    title:SetPoint("RIGHT", footer, "RIGHT", -9, 0)
    card.title = title

    local sub = MF.UI.CreateFont(footer, 10, MF.UI.COL.sub, "LEFT")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
    sub:SetPoint("RIGHT", footer, "RIGHT", -9, 0)
    card.sub = sub

    -- Bottom stats row inside footer
    local statLeft = MF.UI.CreateFont(footer, 10, MF.UI.COL.gold, "LEFT")
    statLeft:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -4)
    card.statLeft = statLeft

    local statRight = MF.UI.CreateFont(footer, 10, MF.UI.COL.sub, "RIGHT")
    statRight:SetPoint("TOPRIGHT", sub, "BOTTOMRIGHT", 0, -4)
    card.statRight = statRight

    -- Mini Goal Bar at very bottom of footer
    local goalBar = MF.UI.CreateProgressBar(footer, 254, 10, MF.UI.COL.gold)
    goalBar:SetPoint("BOTTOMLEFT", footer, "BOTTOMLEFT", 9, 5)
    goalBar:SetPoint("BOTTOMRIGHT", footer, "BOTTOMRIGHT", -9, 5)
    card.goalBar = goalBar

    local clickHint = MF.UI.CreateFont(footer, 9, MF.UI.COL.muted, "LEFT")
    clickHint:SetPoint("BOTTOMLEFT", footer, "BOTTOMLEFT", 9, 5)
    clickHint:SetText("Click card for stats & run history")
    card.clickHint = clickHint

    card:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(MF.UI.COL.gold[1], MF.UI.COL.gold[2], MF.UI.COL.gold[3], 1)
        self.hideBtn:Show()
        self.badgePill:ClearAllPoints()
        self.badgePill:SetPoint("RIGHT", self.hideBtn, "LEFT", -4, 0)
        if not self._dungeonKey then return end
        local info = MF.DUNGEON_BY_KEY[self._dungeonKey]
        local st = self._stats
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self._dungeonKey, 0.25, 0.78, 0.92)
        if info then
            GameTooltip:AddLine(string.format("Levels %s (%s) — %s", info.levels, info.category, info.mageTip or ""), 0.80, 0.86, 0.95, true)
        end
        GameTooltip:AddLine(" ")
        if st and (st.runsCount > 0 or st.failedRuns > 0) then
            GameTooltip:AddDoubleLine("Completed Runs:", tostring(st.runsCount), 0.75, 0.82, 0.92, 1, 1, 1)
            GameTooltip:AddDoubleLine("Failed Runs:", tostring(st.failedRuns), 0.75, 0.82, 0.92, 0.97, 0.44, 0.44)
            GameTooltip:AddDoubleLine("Total Raw Gold:", MF.FormatCoinsText(st.totalRawGold), 0.75, 0.82, 0.92, 1, 0.82, 0.2)
            GameTooltip:AddDoubleLine("Total w/ Loot:", MF.FormatCoinsText(st.totalValue), 0.75, 0.82, 0.92, 0.3, 0.9, 0.5)
            GameTooltip:AddDoubleLine("Avg Total GPH:", MF.FormatCoinsText(st.avgTotalGph) .. "/hr", 0.75, 0.82, 0.92, 1, 0.82, 0.2)
            GameTooltip:AddDoubleLine("Best Time:", st.bestTimeSec and MF.FormatDuration(st.bestTimeSec) or "--", 0.75, 0.82, 0.92, 0.3, 0.9, 0.5)
            GameTooltip:AddDoubleLine("Total Deaths:", tostring(st.totalDeaths), 0.75, 0.82, 0.92, 0.97, 0.44, 0.44)
            GameTooltip:AddDoubleLine("Last Farmed:", MF.FormatAgo(st.lastRunAt), 0.75, 0.82, 0.92, 0.75, 0.82, 0.92)
        else
            GameTooltip:AddLine("No runs logged yet. Enter this dungeon to start!", 0.7, 0.78, 0.88)
        end
        GameTooltip:Show()
    end)
    card:SetScript("OnLeave", function(self)
        local bd = self._isActive and MF.UI.COL.accent or MF.UI.COL.border
        self:SetBackdropBorderColor(bd[1], bd[2], bd[3], 1)
        if not self.hideBtn:IsMouseOver() then
            self.hideBtn:Hide()
            self.badgePill:ClearAllPoints()
            self.badgePill:SetPoint("TOPRIGHT", -7, -7)
        end
        GameTooltip:Hide()
    end)
    card:SetScript("OnClick", function(self)
        if self._dungeonKey then
            MF.UI.ShowDungeonDetail(self._dungeonKey)
        end
    end)

    return card
end

local function EnsureHomeUI()
    if homeBuilt then return end
    local f = MF.UI.EnsureMainWindow()
    local root = f.homeContainer

    -- Header Bar
    local header = CreateFrame("Frame", nil, root, BackdropTemplateMixin and "BackdropTemplate" or nil)
    header:SetPoint("TOPLEFT", 10, -10)
    header:SetPoint("TOPRIGHT", -10, -10)
    header:SetHeight(112)
    MF.UI.ApplyBackdrop(header, MF.UI.COL.header, MF.UI.COL.border, 1)

    local logo = header:CreateTexture(nil, "ARTWORK")
    logo:SetSize(34, 34)
    logo:SetPoint("TOPLEFT", 12, -10)
    logo:SetTexture("Interface\\Icons\\Spell_Frost_FrostBolt02")
    logo:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local title = MF.UI.CreateFont(header, 16, MF.UI.COL.text, "LEFT")
    title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -1)
    title:SetText("|cff3fc7ebMage|r|cffffd100Farm|r")

    local subtitle = MF.UI.CreateFont(header, 10, MF.UI.COL.muted, "LEFT")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
    subtitle:SetText("Click any dungeon card to inspect runs, GPH, deaths & loot")

    -- Action controls (right-aligned left of MainFrame's Live HUD & Close buttons)
    local ahBtn = MF.UI.CreateButton(header, 106, 26, "AH: Auto")
    ahBtn:SetPoint("TOPRIGHT", header, "TOPRIGHT", -114, -13)
    ahBtn:SetScript("OnClick", function()
        MF.db.settings.useAHPricing = not MF.db.settings.useAHPricing
        MF.UI.RefreshHome()
    end)
    ahBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Loot Valuation Source", 0.25, 0.78, 0.92)
        GameTooltip:AddLine("Active: " .. MF.Pricing.GetActivePriceSourceName(), 1, 1, 1)
        GameTooltip:AddLine("Click to toggle Auctionator/TSM AH estimates vs Vendor-only floor.", 0.75, 0.82, 0.92, true)
        GameTooltip:Show()
    end)
    ahBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    root.ahBtn = ahBtn

    local scopeBtn = MF.UI.CreateButton(header, 92, 26, "This Char")
    scopeBtn:SetPoint("RIGHT", ahBtn, "LEFT", -6, 0)
    scopeBtn:SetScript("OnClick", function()
        local cur = MF.db.settings.scope or "char"
        MF.db.settings.scope = (cur == "char") and "all" or "char"
        MF.UI.RefreshHome()
    end)
    root.scopeBtn = scopeBtn

    local chooseBtn = MF.UI.CreateButton(header, 162, 26, "+ Choose Dungeons", "primary")
    chooseBtn:SetPoint("RIGHT", scopeBtn, "LEFT", -6, 0)
    chooseBtn:SetScript("OnClick", function() MF.UI.OpenDungeonPicker() end)
    root.chooseBtn = chooseBtn

    subtitle:SetWidth(340)

    -- Summary Strip (Row 2 inside Header)
    local summaryStrip = CreateFrame("Frame", nil, header, BackdropTemplateMixin and "BackdropTemplate" or nil)
    summaryStrip:SetPoint("TOPLEFT", 12, -52)
    summaryStrip:SetPoint("TOPRIGHT", -12, -52)
    summaryStrip:SetHeight(24)
    MF.UI.ApplyBackdrop(summaryStrip, MF.UI.COL.trackBg, MF.UI.COL.border, 1)

    local sessionTxt = MF.UI.CreateFont(summaryStrip, 10, MF.UI.COL.text, "LEFT")
    sessionTxt:SetPoint("LEFT", 10, 0)
    root.sessionTxt = sessionTxt

    local lockoutPill = CreateFrame("Button", nil, summaryStrip)
    lockoutPill:SetSize(160, 22)
    lockoutPill:SetPoint("RIGHT", -10, 0)
    lockoutPill:RegisterForClicks("RightButtonUp")
    local lockoutTxt = MF.UI.CreateFont(lockoutPill, 10, MF.UI.COL.accent, "RIGHT")
    lockoutTxt:SetPoint("RIGHT", 0, 0)
    lockoutPill:SetScript("OnEnter", function(self)
        local st = MF.Lockouts.GetStatus()
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(string.format("Hourly Instance Lockouts (%d/%d)", st.used, st.max), 0.25, 0.78, 0.92)
        if st.used == 0 then
            GameTooltip:AddLine("No instance lockouts used in the last hour.", 0.75, 0.85, 0.95)
        else
            for i, entry in ipairs(st.entries) do
                local expIn = math.max(0, (entry.time + 3600) - MF.Now())
                GameTooltip:AddDoubleLine(
                    string.format("%d. %s", i, entry.dungeonKey or "Instance"),
                    "frees in " .. MF.FormatDuration(expIn),
                    0.9, 0.95, 1, 1, 0.82, 0.2
                )
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Right-click to clear tracked lockouts", 0.97, 0.44, 0.44)
        end
        GameTooltip:Show()
    end)
    lockoutPill:SetScript("OnLeave", function() GameTooltip:Hide() end)
    lockoutPill:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            MF.Lockouts.ClearAll()
            GameTooltip:Hide()
        end
    end)
    root.lockoutTxt = lockoutTxt

    local bagTxt = MF.UI.CreateFont(summaryStrip, 10, MF.UI.COL.sub, "RIGHT")
    bagTxt:SetPoint("RIGHT", lockoutPill, "LEFT", -14, 0)
    root.bagTxt = bagTxt

    -- Global Goal Bar (Row 3 inside Header)
    local goalRow = CreateFrame("Button", nil, header)
    goalRow:SetPoint("TOPLEFT", summaryStrip, "BOTTOMLEFT", 0, -6)
    goalRow:SetPoint("TOPRIGHT", summaryStrip, "BOTTOMRIGHT", 0, -6)
    goalRow:SetHeight(20)
    goalRow:SetScript("OnClick", OpenGlobalGoalEditor)

    local goalLabel = MF.UI.CreateFont(goalRow, 10, MF.UI.COL.gold, "LEFT")
    goalLabel:SetPoint("LEFT", 2, 0)
    root.goalLabel = goalLabel

    local goalBar = MF.UI.CreateProgressBar(goalRow, 560, 14, MF.UI.COL.gold)
    goalBar:SetPoint("LEFT", goalLabel, "RIGHT", 10, 0)
    goalBar:SetPoint("RIGHT", goalRow, "RIGHT", -92, 0)
    root.goalBar = goalBar

    local editGoalHint = MF.UI.CreateFont(goalRow, 10, MF.UI.COL.accent, "RIGHT")
    editGoalHint:SetPoint("RIGHT", -2, 0)
    editGoalHint:SetText("Edit Goal")

    -- Scrollable Grid of Chosen Dungeon Image Cards
    local scroll = CreateFrame("ScrollFrame", "MageFarmHomeScroll", root, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -10)
    scroll:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -28, 12)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(864)
    content:SetHeight(440)
    scroll:SetScrollChild(content)
    root.scrollContent = content

    -- Dedicated "+ Choose / Add Dungeons" card shown at the end of the gallery grid
    local addCard = CreateFrame("Button", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
    addCard:SetSize(276, 212)
    MF.UI.ApplyBackdrop(addCard, { 0.055, 0.095, 0.175, 0.92 }, MF.UI.COL.accent, 1)
    local plusSign = MF.UI.CreateFont(addCard, 34, MF.UI.COL.accent, "CENTER")
    plusSign:SetPoint("CENTER", 0, 22)
    plusSign:SetText("+")
    local addTitle = MF.UI.CreateFont(addCard, 13, MF.UI.COL.text, "CENTER")
    addTitle:SetPoint("TOP", plusSign, "BOTTOM", 0, -4)
    addTitle:SetText("Choose Farm Dungeons")
    local addSub = MF.UI.CreateFont(addCard, 10, MF.UI.COL.muted, "CENTER")
    addSub:SetPoint("TOP", addTitle, "BOTTOM", 0, -6)
    addSub:SetWidth(230)
    addSub:SetText("Add or remove any Classic or Forever dungeon from your main screen")
    addCard:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.095, 0.160, 0.285, 0.98)
        self:SetBackdropBorderColor(MF.UI.COL.gold[1], MF.UI.COL.gold[2], MF.UI.COL.gold[3], 1)
    end)
    addCard:SetScript("OnLeave", function(self)
        self:SetBackdropColor(0.055, 0.095, 0.175, 0.92)
        self:SetBackdropBorderColor(MF.UI.COL.accent[1], MF.UI.COL.accent[2], MF.UI.COL.accent[3], 1)
    end)
    addCard:SetScript("OnClick", function() MF.UI.OpenDungeonPicker() end)
    root.addCard = addCard

    -- Empty state if user clears all dungeons
    local emptyBox = CreateFrame("Frame", nil, root, BackdropTemplateMixin and "BackdropTemplate" or nil)
    emptyBox:SetSize(420, 130)
    emptyBox:SetPoint("CENTER", scroll, "CENTER", 0, 10)
    MF.UI.ApplyBackdrop(emptyBox, MF.UI.COL.panel, MF.UI.COL.border, 1)
    local emptyTxt = MF.UI.CreateFont(emptyBox, 12, MF.UI.COL.sub, "CENTER")
    emptyTxt:SetPoint("TOP", 0, -24)
    emptyTxt:SetText("No dungeons selected for your main screen.\nPick the instances you farm to track stats here!")
    local emptyBtn = MF.UI.CreateButton(emptyBox, 150, 28, "Choose Dungeons", "primary")
    emptyBtn:SetPoint("BOTTOM", 0, 20)
    emptyBtn:SetScript("OnClick", function() MF.UI.OpenDungeonPicker() end)
    emptyBox:Hide()
    root.emptyBox = emptyBox

    homeBuilt = true
end

local function UpdateHomeLockoutText(fontString)
    if not fontString then return end
    local lock = MF.Lockouts.GetStatus()
    local lockColor = lock.atCap and "|cffff6b6b" or (lock.used >= 4 and "|cfffbbf24" or "|cff3fc7eb")
    local lockStr = string.format("Lockouts: %s%d/%d|r", lockColor, lock.used, lock.max)
    if lock.used > 0 and lock.nextFreeIn > 0 then
        lockStr = lockStr .. " (" .. MF.FormatDuration(lock.nextFreeIn) .. ")"
    end
    fontString:SetText(lockStr)
end

function MF.UI.RefreshHome()
    EnsureHomeUI()
    local f = MF.UI.EnsureMainWindow()
    local root = f.homeContainer

    local global = MF.Progress.GetGlobalSummary()
    local freeBags, totalBags = MF.Lockouts.GetBagSpace()
    local active = MF.RunTracker.GetActiveRun()

    local scope = MF.db.settings.scope or "char"
    root.scopeBtn:SetLabel(scope == "all" and "All Chars" or "This Char")
    root.ahBtn:SetLabel(MF.db.settings.useAHPricing and "AH: On" or "Vendor Only")

    local sess = MF.sessionStats or { runs = 0, rawGold = 0, itemValue = 0, insideSeconds = 0 }
    local sessRaw = sess.rawGold or 0
    local sessItem = sess.itemValue or 0
    local sessSec = sess.insideSeconds or 0
    if active then
        sessRaw = sessRaw + (active.rawGold or 0)
        sessItem = sessItem + (active.vendorValue or 0) + (active.ahValue or 0)
        sessSec = sessSec + (active.insideSeconds or 0)
    end
    local sessTotal = sessRaw + sessItem
    local sessGph = sessSec > 0 and ((sessTotal * 3600) / sessSec) or 0
    local sessFailedStr = (sess.failedRuns or 0) > 0 and string.format(" |cffff6b6b(%d failed)|r", sess.failedRuns) or ""
    local allFailedStr = (global.failedRuns or 0) > 0 and string.format(", %d failed", global.failedRuns) or ""
    root.sessionTxt:SetText(string.format(
        "Session: |cff3fc7eb%d runs|r%s  •  Raw: %s  •  Total: %s  •  GPH: %s/hr    |cff7f8ea3(All-Time: %d runs%s, %s)|r",
        sess.runs or 0,
        sessFailedStr,
        MF.FormatCoins(sessRaw, true),
        MF.FormatCoins(sessTotal, true),
        MF.FormatCoins(sessGph, true),
        global.totalRuns,
        allFailedStr,
        MF.FormatCoins(global.totalEarned, true)
    ))

    UpdateHomeLockoutText(root.lockoutTxt)
    root.bagTxt:SetText(string.format("Bags: %s%d/%d|r", freeBags <= 6 and "|cffff6b6b" or "|cff4ade80", freeBags, totalBags))

    root.goalLabel:SetText("Goal: " .. (global.goal.name or "Gold Goal"))
    local goalText = string.format("%s / %s (%.0f%%)",
        MF.FormatCoinsText(global.goal.currentCopper),
        MF.FormatCoinsText(global.goal.targetCopper),
        global.goal.pct * 100
    )
    root.goalBar:SetProgress(global.goal.pct, goalText, global.goal.completed and MF.UI.COL.good or MF.UI.COL.gold)

    -- Collect selected dungeons in catalog order.
    local chosen = {}
    for _, info in ipairs(MF.DUNGEONS) do
        if MF.db.selectedDungeons and MF.db.selectedDungeons[info.key] then
            chosen[#chosen + 1] = info
        end
    end

    for _, c in ipairs(cardPool) do
        c:Hide()
    end

    if root.chooseBtn then
        root.chooseBtn:SetLabel(string.format("+ Choose Dungeons (%d)", #chosen))
    end

    if #chosen == 0 then
        root.emptyBox:Show()
        root.addCard:Hide()
        root.scrollContent:SetHeight(100)
        return
    end
    root.emptyBox:Hide()

    local cols = 3
    local cardW, cardH = 276, 212
    local gapX, gapY = 14, 14

    for idx, info in ipairs(chosen) do
        local card = cardPool[idx]
        if not card then
            card = CreateDungeonCard(root.scrollContent)
            cardPool[idx] = card
        end

        local col = (idx - 1) % cols
        local row = math.floor((idx - 1) / cols)
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", root.scrollContent, "TOPLEFT", col * (cardW + gapX), -(row * (cardH + gapY)))

        local st = MF.Progress.GetDungeonStats(info.key)
        card._dungeonKey = info.key
        card._stats = st
        card._isActive = (active and active.dungeonKey == info.key) and true or false

        local tex, tc = MF.GetDungeonArt(info.key)
        card.art:SetTexture(tex)
        card.art:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
        card.art:SetVertexColor(1.0, 1.0, 1.0, 1.0)
        card.hideBtn:Hide()
        card.badgePill:ClearAllPoints()
        card.badgePill:SetPoint("TOPRIGHT", -7, -7)

        local bd = card._isActive and MF.UI.COL.accent or MF.UI.COL.border
        card:SetBackdropBorderColor(bd[1], bd[2], bd[3], 1)

        card.masteryTxt:SetText(string.format("|cff%s%s|r", st.mastery.hex, st.mastery.name))

        if card._isActive then
            card.badgePill:Show()
            card.badgeTxt:SetText("|cff3fc7ebLIVE " .. MF.FormatDuration(active.insideSeconds or 0) .. "|r")
        elseif st.currentCleanStreak >= 2 then
            card.badgePill:Show()
            card.badgeTxt:SetText(string.format("|cff4ade80%dx Clean|r", st.currentCleanStreak))
        else
            card.badgePill:Hide()
        end

        card.title:SetText(info.name)
        local failedCardStr = st.failedRuns > 0 and string.format("  •  |cffff6b6b%d fail|r", st.failedRuns) or ""
        card.sub:SetText(string.format("Lv %s  •  %d %s%s  •  %d deaths",
            info.levels,
            st.runsCount,
            st.runsCount == 1 and "run" or "runs",
            failedCardStr,
            st.totalDeaths
        ))

        if card._isActive then
            local liveTotal = (active.rawGold or 0) + (active.vendorValue or 0) + (active.ahValue or 0)
            local liveGph = (active.insideSeconds or 0) > 0 and ((liveTotal * 3600) / active.insideSeconds) or 0
            card.statLeft:SetText("Live " .. MF.FormatCoins(liveGph, true) .. "/hr")
            card.statRight:SetText("Raw: " .. MF.FormatCoins(active.rawGold or 0, true))
        elseif st.runsCount > 0 or st.failedRuns > 0 then
            card.statLeft:SetText("Avg " .. MF.FormatCoins(st.avgTotalGph, true) .. "/hr")
            card.statRight:SetText("Raw: " .. MF.FormatCoins(st.totalRawGold, true))
        else
            card.statLeft:SetText("|cff8899b3No runs yet|r")
            card.statRight:SetText("Raw: 0g")
        end

        if st.goal then
            card.clickHint:Hide()
            card.goalBar:Show()
            local gLabel = st.goal.type == "runs"
                and string.format("%d/%d runs", st.goal.current, st.goal.target)
                or string.format("%s / %s", MF.FormatCoinsText(st.goal.current), MF.FormatCoinsText(st.goal.target))
            card.goalBar:SetProgress(st.goal.pct, gLabel, st.goal.completed and MF.UI.COL.good or MF.UI.COL.gold)
        else
            card.goalBar:Hide()
            card.clickHint:Show()
        end

        card:Show()
    end

    local addIdx = #chosen + 1
    local addCol = (addIdx - 1) % cols
    local addRow = math.floor((addIdx - 1) / cols)
    root.addCard:ClearAllPoints()
    root.addCard:SetPoint("TOPLEFT", root.scrollContent, "TOPLEFT", addCol * (cardW + gapX), -(addRow * (cardH + gapY)))
    root.addCard:Show()

    local totalRows = math.ceil(addIdx / cols)
    root.scrollContent:SetHeight(math.max(220, totalRows * (cardH + gapY)))
end

MF:RegisterCallback("LOCKOUTS_CHANGED", function()
    if MF.UI.MainFrame and MF.UI.MainFrame:IsShown() then
        MF.UI.RefreshVisibleViews()
    end
end)
MF:RegisterCallback("LOCKOUT_TICK", function()
    local f = MF.UI.MainFrame
    if f and f:IsShown() and f.currentView == "home" and f.homeContainer then
        UpdateHomeLockoutText(f.homeContainer.lockoutTxt)
    end
end)
MF:RegisterCallback("BAGS_UPDATED", function()
    if MF.UI.MainFrame and MF.UI.MainFrame:IsShown() and MF.UI.MainFrame.currentView == "home" then
        MF.UI.RefreshHome()
    end
end)
MF:RegisterCallback("RUN_TICK", function()
    if MF.UI.MainFrame and MF.UI.MainFrame:IsShown() then
        MF.UI.RefreshVisibleViews()
    end
end)
