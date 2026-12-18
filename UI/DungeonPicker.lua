local _, MF = ...

MF.UI = MF.UI or {}

local pickerFrame
local activeFilter = "all" -- "all", "popular", "Classic", "Forever"
local searchQuery = ""
local rowPool = {}

local function PassesFilter(info)
    if activeFilter == "popular" and not info.popular then
        return false
    elseif (activeFilter == "Classic" or activeFilter == "Forever") and info.category ~= activeFilter then
        return false
    end
    if searchQuery ~= "" then
        local q = searchQuery:lower()
        local nameMatch = info.name:lower():find(q, 1, true)
        local shortMatch = info.short and info.short:lower():find(q, 1, true)
        if not nameMatch and not shortMatch then
            return false
        end
    end
    return true
end

local function RefreshPickerRows()
    if not pickerFrame then return end
    local content = pickerFrame.scrollContent
    local filtered = {}
    for _, info in ipairs(MF.DUNGEONS) do
        if PassesFilter(info) then
            filtered[#filtered + 1] = info
        end
    end

    for _, row in ipairs(rowPool) do
        row:Hide()
    end

    local rowH = 44
    local gap = 4
    for idx, info in ipairs(filtered) do
        local row = rowPool[idx]
        if not row then
            row = CreateFrame("Button", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
            row:SetHeight(rowH)
            MF.UI.ApplyBackdrop(row, MF.UI.COL.card, MF.UI.COL.border, 1)

            local thumb = row:CreateTexture(nil, "ARTWORK")
            thumb:SetSize(56, 36)
            thumb:SetPoint("LEFT", row, "LEFT", 6, 0)
            row.thumb = thumb

            local title = MF.UI.CreateFont(row, 12, MF.UI.COL.text, "LEFT")
            title:SetPoint("TOPLEFT", thumb, "TOPRIGHT", 10, -2)
            title:SetPoint("RIGHT", row, "RIGHT", -90, 0)
            row.title = title

            local sub = MF.UI.CreateFont(row, 10, MF.UI.COL.muted, "LEFT")
            sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
            sub:SetPoint("RIGHT", row, "RIGHT", -90, 0)
            row.sub = sub

            local togglePill = CreateFrame("Frame", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
            togglePill:SetSize(74, 24)
            togglePill:SetPoint("RIGHT", row, "RIGHT", -8, 0)
            MF.UI.ApplyBackdrop(togglePill, MF.UI.COL.trackBg, MF.UI.COL.border, 1)
            row.togglePill = togglePill

            local statusLbl = MF.UI.CreateFont(togglePill, 10, MF.UI.COL.accent, "CENTER")
            statusLbl:SetPoint("CENTER", 0, 0)
            row.statusLbl = statusLbl

            row:SetScript("OnEnter", function(self)
                self:SetBackdropColor(MF.UI.COL.cardHover[1], MF.UI.COL.cardHover[2], MF.UI.COL.cardHover[3], 1)
            end)
            row:SetScript("OnLeave", function(self)
                self:SetBackdropColor(MF.UI.COL.card[1], MF.UI.COL.card[2], MF.UI.COL.card[3], 1)
            end)

            rowPool[idx] = row
        end

        row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -((idx - 1) * (rowH + gap)))
        row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -((idx - 1) * (rowH + gap)))

        local tex, tc = MF.GetDungeonArt(info.key)
        row.thumb:SetTexture(tex)
        row.thumb:SetTexCoord(tc[1], tc[2], tc[3], tc[4])

        local tag = info.popular and " |cff3fc7eb[Mage Farm]|r" or ""
        row.title:SetText(info.name .. tag)
        row.sub:SetText(string.format("Lv %s  •  %s  •  %s", info.levels, info.category, info.mageTip or ""))

        local function ApplyRowState(isSelected)
            if isSelected then
                MF.UI.ApplyBackdrop(row.togglePill, { 0.08, 0.25, 0.34, 0.96 }, MF.UI.COL.accent, 1)
                row.statusLbl:SetText("|cff4ade80Shown|r")
            else
                MF.UI.ApplyBackdrop(row.togglePill, MF.UI.COL.trackBg, MF.UI.COL.border, 1)
                row.statusLbl:SetText("|cff8899b3+ Add|r")
            end
        end

        local selected = MF.db and MF.db.selectedDungeons and MF.db.selectedDungeons[info.key] and true or false
        ApplyRowState(selected)

        row:SetScript("OnClick", function()
            local nowSel = not (MF.db.selectedDungeons[info.key] and true or false)
            MF.db.selectedDungeons[info.key] = nowSel or nil
            ApplyRowState(nowSel)
            if pickerFrame and pickerFrame.UpdateTitleCount then
                pickerFrame.UpdateTitleCount()
            end
            if MF.UI.RefreshHome then MF.UI.RefreshHome() end
        end)

        row:Show()
    end

    content:SetHeight(math.max(100, #filtered * (rowH + gap)))
    if pickerFrame.UpdateTitleCount then
        pickerFrame.UpdateTitleCount()
    end
end

function MF.UI.OpenDungeonPicker()
    if pickerFrame then
        RefreshPickerRows()
        pickerFrame:Show()
        return
    end

    local parent = MF.UI.EnsureMainWindow()
    local f = CreateFrame("Frame", "MageFarmDungeonPicker", parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(560, 500)
    f:SetPoint("CENTER", parent, "CENTER", 0, 0)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(parent:GetFrameLevel() + 30)
    f:SetToplevel(true)
    f:EnableMouse(true)
    MF.UI.ApplyBackdrop(f, MF.UI.COL.bg, MF.UI.COL.accent, 1)

    if type(_G.UISpecialFrames) == "table" then
        table.insert(_G.UISpecialFrames, "MageFarmDungeonPicker")
    end

    local title = MF.UI.CreateFont(f, 14, MF.UI.COL.gold, "LEFT")
    title:SetPoint("TOPLEFT", 16, -14)
    f.UpdateTitleCount = function()
        local count = 0
        if MF.db and MF.db.selectedDungeons then
            for _, v in pairs(MF.db.selectedDungeons) do
                if v then count = count + 1 end
            end
        end
        title:SetText(string.format("Choose Farm Dungeons  |cff3fc7eb(%d of %d selected)|r", count, #MF.DUNGEONS))
    end
    f.UpdateTitleCount()

    local close = MF.UI.CreateButton(f, 24, 24, "X", "danger")
    close:SetPoint("TOPRIGHT", -12, -10)
    close:SetScript("OnClick", function() f:Hide() end)

    -- Search box
    local search = CreateFrame("EditBox", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    search:SetSize(210, 24)
    search:SetPoint("TOPLEFT", 16, -44)
    search:SetAutoFocus(false)
    search:SetFont(STANDARD_TEXT_FONT, 11, "")
    search:SetTextColor(1, 1, 1, 1)
    search:SetTextInsets(8, 8, 0, 0)
    MF.UI.ApplyBackdrop(search, MF.UI.COL.trackBg, MF.UI.COL.border, 1)
    search:SetScript("OnTextChanged", function(self)
        searchQuery = self:GetText() or ""
        RefreshPickerRows()
    end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local searchHint = MF.UI.CreateFont(search, 10, MF.UI.COL.muted, "LEFT")
    searchHint:SetPoint("LEFT", 8, 0)
    searchHint:SetText("Search dungeon...")
    search:HookScript("OnTextChanged", function(self)
        searchHint:SetShown((self:GetText() or "") == "")
    end)

    -- Filter pills
    local filters = {
        { id = "all", label = "All (35)" },
        { id = "popular", label = "Mage Farms" },
        { id = "Classic", label = "Classic" },
        { id = "Forever", label = "Forever" },
    }
    local filterBtns = {}
    local prevBtn
    for _, flt in ipairs(filters) do
        local b = MF.UI.CreateButton(f, 74, 24, flt.label)
        if not prevBtn then
            b:SetPoint("LEFT", search, "RIGHT", 10, 0)
        else
            b:SetPoint("LEFT", prevBtn, "RIGHT", 4, 0)
        end
        b:SetScript("OnClick", function()
            activeFilter = flt.id
            for _, other in ipairs(filterBtns) do
                other._baseBd = (other._fid == activeFilter) and MF.UI.COL.accent or MF.UI.COL.border
                other:SetBackdropBorderColor(other._baseBd[1], other._baseBd[2], other._baseBd[3], 1)
            end
            RefreshPickerRows()
        end)
        b._fid = flt.id
        if flt.id == activeFilter then
            b._baseBd = MF.UI.COL.accent
            b:SetBackdropBorderColor(MF.UI.COL.accent[1], MF.UI.COL.accent[2], MF.UI.COL.accent[3], 1)
        end
        filterBtns[#filterBtns + 1] = b
        prevBtn = b
    end

    -- Scroll list
    local scroll = CreateFrame("ScrollFrame", "MageFarmPickerScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, -78)
    scroll:SetPoint("BOTTOMRIGHT", -32, 46)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(506)
    content:SetHeight(400)
    scroll:SetScrollChild(content)
    f.scrollContent = content

    -- Quick preset footer buttons
    local presetBtn = MF.UI.CreateButton(f, 128, 24, "Mage Farm Presets", "primary")
    presetBtn:SetPoint("BOTTOMLEFT", 16, 12)
    presetBtn:SetScript("OnClick", function()
        MF.db.selectedDungeons = {}
        for _, info in ipairs(MF.DUNGEONS) do
            if info.popular then
                MF.db.selectedDungeons[info.key] = true
            end
        end
        RefreshPickerRows()
        if MF.UI.RefreshHome then MF.UI.RefreshHome() end
    end)

    local allBtn = MF.UI.CreateButton(f, 90, 24, "Select All")
    allBtn:SetPoint("LEFT", presetBtn, "RIGHT", 6, 0)
    allBtn:SetScript("OnClick", function()
        for _, info in ipairs(MF.DUNGEONS) do
            if PassesFilter(info) then
                MF.db.selectedDungeons[info.key] = true
            end
        end
        RefreshPickerRows()
        if MF.UI.RefreshHome then MF.UI.RefreshHome() end
    end)

    local clearBtn = MF.UI.CreateButton(f, 76, 24, "Clear")
    clearBtn:SetPoint("LEFT", allBtn, "RIGHT", 6, 0)
    clearBtn:SetScript("OnClick", function()
        for _, info in ipairs(MF.DUNGEONS) do
            if PassesFilter(info) then
                MF.db.selectedDungeons[info.key] = nil
            end
        end
        RefreshPickerRows()
        if MF.UI.RefreshHome then MF.UI.RefreshHome() end
    end)

    local doneBtn = MF.UI.CreateButton(f, 90, 24, "Done", "gold")
    doneBtn:SetPoint("BOTTOMRIGHT", -16, 12)
    doneBtn:SetScript("OnClick", function() f:Hide() end)

    pickerFrame = f
    RefreshPickerRows()
    f:Show()
end
