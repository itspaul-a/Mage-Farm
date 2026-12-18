local _, MF = ...

MF.UI = MF.UI or {}

MF.UI.COL = {
    bg        = { 0.043, 0.067, 0.125, 0.96 },
    header    = { 0.055, 0.090, 0.165, 0.98 },
    panel     = { 0.070, 0.110, 0.195, 0.95 },
    card      = { 0.085, 0.130, 0.225, 0.96 },
    cardHover = { 0.120, 0.185, 0.310, 0.98 },
    border    = { 0.190, 0.310, 0.490, 1.00 },
    borderHi  = { 0.247, 0.780, 0.922, 1.00 },
    accent    = { 0.247, 0.780, 0.922, 1.00 }, -- Mage Frost Cyan
    gold      = { 1.000, 0.820, 0.200, 1.00 }, -- Gold
    good      = { 0.300, 0.880, 0.500, 1.00 },
    bad       = { 0.970, 0.440, 0.440, 1.00 },
    warn      = { 0.980, 0.700, 0.240, 1.00 },
    text      = { 0.930, 0.960, 1.000, 1.00 },
    sub       = { 0.740, 0.820, 0.930, 1.00 },
    muted     = { 0.520, 0.620, 0.760, 1.00 },
    trackBg   = { 0.030, 0.045, 0.085, 0.95 },
}

local SOLID_BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    tile = false,
    edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}

function MF.UI.ApplyBackdrop(frame, bgColor, borderColor, edgeSize)
    if not frame or not frame.SetBackdrop then return end
    if edgeSize and edgeSize ~= 1 then
        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            tile = false,
            edgeSize = edgeSize,
            insets = { left = edgeSize, right = edgeSize, top = edgeSize, bottom = edgeSize },
        })
    else
        frame:SetBackdrop(SOLID_BACKDROP)
    end
    local bg = bgColor or MF.UI.COL.panel
    local bd = borderColor or MF.UI.COL.border
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
    frame:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4] or 1)
end

function MF.UI.CreateFont(parent, size, color, justifyH, shadow)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(STANDARD_TEXT_FONT, size or 12, "")
    local c = color or MF.UI.COL.text
    fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    if justifyH then fs:SetJustifyH(justifyH) end
    if shadow ~= false then
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.85)
    end
    return fs
end

function MF.UI.CreateButton(parent, width, height, label, variant)
    local btn = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btn:SetSize(width or 100, height or 26)

    local bg = MF.UI.COL.card
    local bd = MF.UI.COL.border
    local textCol = MF.UI.COL.text
    if variant == "primary" then
        bg = { 0.11, 0.30, 0.44, 0.96 }
        bd = MF.UI.COL.accent
    elseif variant == "gold" then
        bg = { 0.30, 0.23, 0.06, 0.96 }
        bd = MF.UI.COL.gold
        textCol = MF.UI.COL.gold
    elseif variant == "danger" then
        bg = { 0.34, 0.11, 0.12, 0.96 }
        bd = MF.UI.COL.bad
    end

    btn._baseBg = bg
    btn._baseBd = bd
    MF.UI.ApplyBackdrop(btn, bg, bd, 1)

    local fs = MF.UI.CreateFont(btn, 11, textCol, "CENTER")
    fs:SetPoint("CENTER", 0, 0)
    fs:SetText(label or "")
    btn.label = fs

    btn:SetScript("OnEnter", function(self)
        if not self:IsEnabled() then return end
        self:SetBackdropColor(
            math.min(1, self._baseBg[1] + 0.07),
            math.min(1, self._baseBg[2] + 0.08),
            math.min(1, self._baseBg[3] + 0.10),
            1
        )
        self:SetBackdropBorderColor(MF.UI.COL.borderHi[1], MF.UI.COL.borderHi[2], MF.UI.COL.borderHi[3], 1)
    end)
    btn:SetScript("OnLeave", function(self)
        self:SetBackdropColor(self._baseBg[1], self._baseBg[2], self._baseBg[3], self._baseBg[4] or 1)
        self:SetBackdropBorderColor(self._baseBd[1], self._baseBd[2], self._baseBd[3], self._baseBd[4] or 1)
    end)

    function btn:SetLabel(txt)
        self.label:SetText(txt or "")
    end

    return btn
end

function MF.UI.CreateProgressBar(parent, width, height, fillColor)
    local bar = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    bar:SetSize(width or 180, height or 12)
    MF.UI.ApplyBackdrop(bar, MF.UI.COL.trackBg, MF.UI.COL.border, 1)

    local fill = bar:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMLEFT", 1, 1)
    fill:SetTexture("Interface\\Buttons\\WHITE8X8")
    local fc = fillColor or MF.UI.COL.accent
    fill:SetVertexColor(fc[1], fc[2], fc[3], fc[4] or 0.92)
    fill:SetWidth(1)
    bar.fill = fill

    local text = MF.UI.CreateFont(bar, math.max(9, (height or 12) - 3), MF.UI.COL.text, "CENTER")
    text:SetPoint("CENTER", 0, 0)
    bar.text = text

    function bar:SetProgress(frac, labelText, color)
        frac = math.min(1, math.max(0, tonumber(frac) or 0))
        local innerW = math.max(1, (self:GetWidth() or width or 180) - 2)
        if frac <= 0 then
            self.fill:Hide()
        else
            self.fill:Show()
            self.fill:SetWidth(math.max(2, innerW * frac))
        end
        if color then
            self.fill:SetVertexColor(color[1], color[2], color[3], color[4] or 0.92)
        end
        if labelText ~= nil then
            self.text:SetText(labelText)
        end
    end

    return bar
end

function MF.UI.EnsureMainWindow()
    if MF.UI.MainFrame then
        return MF.UI.MainFrame
    end

    local f = CreateFrame("Frame", "MageFarmMainFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(920, 620)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if MF.charDB then
            local p, _, rp, x, y = self:GetPoint(1)
            MF.charDB.mainPos = { point = p, relPoint = rp, x = MF.Round(x), y = MF.Round(y) }
        end
    end)

    local pos = MF.charDB and MF.charDB.mainPos
    if pos and pos.point then
        f:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    end

    MF.UI.ApplyBackdrop(f, MF.UI.COL.bg, MF.UI.COL.border, 1)

    if type(_G.UISpecialFrames) == "table" then
        table.insert(_G.UISpecialFrames, "MageFarmMainFrame")
    end

    -- Top-right window controls (HUD toggle + Close)
    local closeBtn = MF.UI.CreateButton(f, 24, 24, "X", "danger")
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -10)
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    local hudBtn = MF.UI.CreateButton(f, 68, 24, "Live HUD")
    hudBtn:SetPoint("RIGHT", closeBtn, "LEFT", -6, 0)
    hudBtn:SetScript("OnClick", function()
        if MF.UI.ToggleHUD then MF.UI.ToggleHUD() end
    end)
    hudBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Toggle Live Farming HUD", 0.25, 0.78, 0.92)
        GameTooltip:AddLine("Shows timer, raw gold, loot value, deaths & 5/hr lockouts.", 0.8, 0.85, 0.95, true)
        GameTooltip:Show()
    end)
    hudBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    f.closeBtn = closeBtn
    f.hudBtn = hudBtn

    local homeContainer = CreateFrame("Frame", nil, f)
    homeContainer:SetAllPoints(f)
    f.homeContainer = homeContainer

    local detailContainer = CreateFrame("Frame", nil, f)
    detailContainer:SetAllPoints(f)
    detailContainer:Hide()
    f.detailContainer = detailContainer

    f:Hide()
    MF.UI.MainFrame = f
    return f
end

function MF.UI.ShowHome()
    local f = MF.UI.EnsureMainWindow()
    f.currentView = "home"
    f.selectedDungeon = nil
    f.detailContainer:Hide()
    f.homeContainer:Show()
    if MF.UI.RefreshHome then MF.UI.RefreshHome() end
    f:Show()
end

function MF.UI.ShowDungeonDetail(dungeonKey)
    if not dungeonKey then return end
    local f = MF.UI.EnsureMainWindow()
    f.currentView = "detail"
    f.selectedDungeon = dungeonKey
    f.homeContainer:Hide()
    f.detailContainer:Show()
    if MF.UI.RefreshDetail then MF.UI.RefreshDetail(dungeonKey) end
    f:Show()
end

function MF.UI.ToggleMainWindow()
    local f = MF.UI.EnsureMainWindow()
    if f:IsShown() then
        f:Hide()
    else
        if f.currentView == "detail" and f.selectedDungeon then
            MF.UI.ShowDungeonDetail(f.selectedDungeon)
        else
            MF.UI.ShowHome()
        end
    end
end

function MF.UI.RefreshVisibleViews()
    local f = MF.UI.MainFrame
    if not f or not f:IsShown() then return end
    if f.currentView == "detail" and f.selectedDungeon then
        if MF.UI.RefreshDetail then MF.UI.RefreshDetail(f.selectedDungeon) end
    else
        if MF.UI.RefreshHome then MF.UI.RefreshHome() end
    end
end
