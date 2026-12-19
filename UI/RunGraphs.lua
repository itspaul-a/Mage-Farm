local _, MF = ...

MF.UI = MF.UI or {}
MF.UI.RunGraphs = {}

local function FormatAxisTime(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    if h > 0 then
        return string.format("%d:%02d:%02d", h, m, s)
    end
    return string.format("%d:%02d", m, s)
end

local function FormatAxisGold(copper)
    copper = math.max(0, tonumber(copper) or 0)
    if copper == 0 then
        return "0g"
    end
    local g = copper / 10000
    if g >= 100 then
        return string.format("%dg", MF.Round(g))
    elseif g >= 1 then
        local tenths = math.floor((g * 10) + 0.5) / 10
        if tenths == math.floor(tenths) then
            return string.format("%dg", tenths)
        end
        return string.format("%.1fg", tenths)
    end
    local s = math.floor((copper / 100) + 0.5)
    return string.format("%ds", s)
end

local function NiceGoldMax(val)
    val = math.max(10000, tonumber(val) or 10000)
    local g = val / 10000
    local step
    if g <= 2 then
        step = 0.5
    elseif g <= 10 then
        step = 2
    elseif g <= 25 then
        step = 5
    elseif g <= 100 then
        step = 20
    elseif g <= 500 then
        step = 50
    else
        step = 100
    end
    return math.ceil((g * 1.12) / step) * step * 10000
end

local function NiceTimeMax(sec)
    sec = math.max(60, tonumber(sec) or 60)
    local padded = sec * 1.12
    local step
    if padded <= 180 then
        step = 30
    elseif padded <= 600 then
        step = 60
    elseif padded <= 1800 then
        step = 180
    else
        step = 300
    end
    return math.ceil(padded / step) * step
end

local function NiceCountMax(n)
    n = math.max(4, tonumber(n) or 4)
    local padded = math.ceil(n * 1.12)
    if padded <= 10 then return math.max(4, padded) end
    if padded <= 20 then return math.ceil(padded / 2) * 2 end
    if padded <= 50 then return math.ceil(padded / 5) * 5 end
    return math.ceil(padded / 10) * 10
end

local function GetOrCreateLine(state, poolName, layer)
    local pool = state[poolName]
    state[poolName .. "Idx"] = state[poolName .. "Idx"] + 1
    local idx = state[poolName .. "Idx"]
    local ln = pool[idx]
    if not ln then
        ln = state.plot:CreateLine(nil, layer or "ARTWORK")
        pool[idx] = ln
    end
    return ln
end

local function DrawSegment(state, x1, y1, x2, y2, thickness, color, alpha, layer)
    if not state.plot.CreateLine then return end
    local ln = GetOrCreateLine(state, "lines", layer or "ARTWORK")
    ln:SetThickness(thickness or 2)
    ln:SetColorTexture(color[1], color[2], color[3], alpha or 0.95)
    ln:SetStartPoint("BOTTOMLEFT", state.plot, x1, y1)
    ln:SetEndPoint("BOTTOMLEFT", state.plot, x2, y2)
    ln:Show()
end

local function DrawDashedHLine(state, y, plotW, color, alpha)
    if not state.plot.CreateLine then return end
    local dash, gap = 6, 4
    local x = 0
    while x < plotW do
        local xEnd = math.min(plotW, x + dash)
        DrawSegment(state, x, y, xEnd, y, 1, color, alpha or 0.55, "BORDER")
        x = x + dash + gap
    end
end

local function GetOrCreateTex(state, poolName, layer)
    local pool = state[poolName]
    state[poolName .. "Idx"] = state[poolName .. "Idx"] + 1
    local idx = state[poolName .. "Idx"]
    local tex = pool[idx]
    if not tex then
        tex = state.plot:CreateTexture(nil, layer or "ARTWORK")
        tex:SetTexture("Interface\\Buttons\\WHITE8X8")
        pool[idx] = tex
    end
    return tex
end

local function GetOrCreateLabel(state, poolName, size, color, justifyH)
    local pool = state[poolName]
    state[poolName .. "Idx"] = state[poolName .. "Idx"] + 1
    local idx = state[poolName .. "Idx"]
    local fs = pool[idx]
    if not fs then
        fs = MF.UI.CreateFont(state.frame, size or 9, color or MF.UI.COL.muted, justifyH or "RIGHT")
        pool[idx] = fs
    end
    fs:SetJustifyH(justifyH or "RIGHT")
    local c = color or MF.UI.COL.muted
    fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    return fs
end

local function GetOrCreateHit(state)
    state.hitsIdx = state.hitsIdx + 1
    local idx = state.hitsIdx
    local btn = state.hits[idx]
    if not btn then
        btn = CreateFrame("Button", nil, state.plot)
        btn:SetScript("OnEnter", function(self)
            state.crosshair:ClearAllPoints()
            state.crosshair:SetPoint("BOTTOM", state.plot, "BOTTOMLEFT", self._cx or 0, 0)
            state.crosshair:SetHeight(state.plot:GetHeight() or 180)
            state.crosshair:Show()
            if self._tooltipFn then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                self._tooltipFn(GameTooltip)
                GameTooltip:Show()
            end
        end)
        btn:SetScript("OnLeave", function()
            state.crosshair:Hide()
            GameTooltip:Hide()
        end)
        state.hits[idx] = btn
    end
    return btn
end

local function ResetPools(state)
    local pools = { "lines", "dots", "bars", "caps", "pips", "grids", "yLabels", "xLabels", "hits" }
    for _, name in ipairs(pools) do
        state[name .. "Idx"] = 0
        for _, obj in ipairs(state[name]) do
            obj:Hide()
        end
    end
    state.crosshair:Hide()
end

local function DrawGrid(state, plotW, plotH, maxVal, formatFn, steps)
    steps = steps or 4
    for i = 0, steps do
        local frac = i / steps
        local y = frac * plotH
        local grid = GetOrCreateTex(state, "grids", "BACKGROUND")
        grid:ClearAllPoints()
        grid:SetPoint("BOTTOMLEFT", state.plot, "BOTTOMLEFT", 0, y)
        grid:SetSize(plotW, 1)
        if i == 0 then
            grid:SetVertexColor(0.32, 0.45, 0.65, 0.65)
        else
            grid:SetVertexColor(0.24, 0.36, 0.54, 0.25)
        end
        grid:Show()

        local lbl = GetOrCreateLabel(state, "yLabels", 9, MF.UI.COL.muted, "RIGHT")
        lbl:ClearAllPoints()
        lbl:SetPoint("RIGHT", state.plot, "BOTTOMLEFT", -6, y)
        lbl:SetWidth(42)
        lbl:SetText(formatFn(maxVal * frac))
        lbl:Show()
    end
end

local function GetLineX(i, count, plotW, padX)
    padX = padX or 0
    if count <= 1 then
        return plotW * 0.5
    end
    local usableW = math.max(1, plotW - padX * 2)
    return padX + ((i - 1) / (count - 1)) * usableW
end

local function DrawXLabels(state, plotW, count, startOffset, showStep, padX)
    if count <= 0 then return end
    local step = showStep
    if not step then
        if count <= 10 then
            step = 1
        elseif count <= 20 then
            step = 2
        elseif count <= 35 then
            step = 5
        else
            step = 10
        end
    end
    for i = 1, count do
        if i == 1 or i == count or ((i - 1) % step == 0) then
            local x = GetLineX(i, count, plotW, padX)
            local lbl = GetOrCreateLabel(state, "xLabels", 9, MF.UI.COL.muted, "CENTER")
            lbl:ClearAllPoints()
            lbl:SetPoint("TOP", state.plot, "BOTTOMLEFT", x, -6)
            lbl:SetText("#" .. tostring(startOffset + i))
            lbl:Show()
        end
    end
end

local function GetBarX(i, count, plotW)
    local slotW = plotW / math.max(1, count)
    return (i - 0.5) * slotW, slotW
end

local function AddRunBaseTooltip(tip, run, runIdx, st)
    if run.failed then
        tip:AddLine(string.format("Run #%d  (Failed)", run.id or runIdx), 0.97, 0.44, 0.44)
    else
        local tag = ""
        if st and run.id == st.bestTimeRunID then tag = tag .. " [FAST]" end
        if st and run.id == st.bestRawRunID then tag = tag .. " [RAW PB]" end
        tip:AddLine(string.format("Run #%d%s", run.id or runIdx, tag), 0.25, 0.78, 0.92)
    end
    if run.endedAt or run.startedAt then
        tip:AddDoubleLine("When:", MF.FormatAgo(run.endedAt or run.startedAt), 0.75, 0.82, 0.92, 0.82, 0.88, 0.96)
    end
end

local function AttachHit(state, cx, hitW, plotH, tooltipFn)
    local btn = GetOrCreateHit(state)
    btn:ClearAllPoints()
    btn:SetPoint("BOTTOM", state.plot, "BOTTOMLEFT", cx, 0)
    btn:SetSize(math.max(8, hitW), plotH)
    btn._cx = cx
    btn._tooltipFn = tooltipFn
    btn:Show()
end

local function RenderTimeGraph(state, runs, st, startOffset, plotW, plotH)
    local maxSec = 0
    local sumCompleted, completedCount = 0, 0
    local last5Sum, last5Count = 0, 0
    local bestSec = nil

    for i = #runs, 1, -1 do
        local r = runs[i]
        local sec = math.max(1, tonumber(r.insideSeconds) or 1)
        if not r.failed then
            sumCompleted = sumCompleted + sec
            completedCount = completedCount + 1
            if not bestSec or sec < bestSec then bestSec = sec end
            if last5Count < 5 then
                last5Sum = last5Sum + sec
                last5Count = last5Count + 1
            end
            if sec > maxSec then maxSec = sec end
        end
    end
    -- If no completed runs exist in the window, scale to failed runs.
    if maxSec == 0 then
        for _, r in ipairs(runs) do
            local sec = math.max(1, tonumber(r.insideSeconds) or 1)
            if sec > maxSec then maxSec = sec end
        end
    else
        -- Keep very short/long failed markers visible within range when sensible.
        for _, r in ipairs(runs) do
            local sec = math.max(1, tonumber(r.insideSeconds) or 1)
            if r.failed and sec > maxSec and sec <= maxSec * 1.5 then
                maxSec = sec
            end
        end
    end

    local yMax = NiceTimeMax(maxSec)
    local padX = 8
    DrawGrid(state, plotW, plotH, yMax, FormatAxisTime, 4)
    DrawXLabels(state, plotW, #runs, startOffset, nil, padX)

    if completedCount > 0 then
        local avgSec = sumCompleted / completedCount
        local avgY = math.min(plotH, math.max(0, (avgSec / yMax) * plotH))
        DrawDashedHLine(state, avgY, plotW, MF.UI.COL.gold, 0.55)
        state.summary:SetText(string.format(
            "Avg: |cffffd100%s|r  •  Best: |cff4ade80%s|r  •  Last %d: |cff3fc7eb%s|r",
            MF.FormatDuration(avgSec),
            MF.FormatDuration(bestSec or 0),
            last5Count,
            MF.FormatDuration(last5Sum / math.max(1, last5Count))
        ))
    else
        state.summary:SetText("No completed runs in range yet  •  |cffff6b6bred markers = failed|r")
    end

    local prevX, prevY
    local slotW = (plotW - padX * 2) / math.max(1, #runs)
    for i, r in ipairs(runs) do
        local sec = math.max(1, tonumber(r.insideSeconds) or 1)
        local x = GetLineX(i, #runs, plotW, padX)
        local y = math.min(plotH, math.max(2, (sec / yMax) * plotH))
        local dot = GetOrCreateTex(state, "dots", "OVERLAY")
        dot:ClearAllPoints()
        dot:SetPoint("CENTER", state.plot, "BOTTOMLEFT", x, y)

        if r.failed then
            dot:SetSize(6, 6)
            dot:SetVertexColor(MF.UI.COL.bad[1], MF.UI.COL.bad[2], MF.UI.COL.bad[3], 0.95)
        else
            if prevX then
                DrawSegment(state, prevX, prevY, x, y, 2, MF.UI.COL.accent, 0.95, "ARTWORK")
            end
            prevX, prevY = x, y
            local isPB = st and r.id == st.bestTimeRunID
            dot:SetSize(isPB and 8 or 6, isPB and 8 or 6)
            local c = isPB and MF.UI.COL.good or MF.UI.COL.accent
            dot:SetVertexColor(c[1], c[2], c[3], 1)
        end
        dot:Show()

        local runIdx = startOffset + i
        AttachHit(state, x, math.min(28, math.max(10, slotW)), plotH, function(tip)
            AddRunBaseTooltip(tip, r, runIdx, st)
            tip:AddDoubleLine("Inside Time:", MF.FormatDuration(sec), 0.75, 0.82, 0.92, 1, 1, 1)
            local total = (r.rawGold or 0) + (r.vendorValue or 0) + (r.ahValue or 0)
            tip:AddDoubleLine("Total Value:", MF.FormatCoinsText(total), 0.75, 0.82, 0.92, 1, 0.82, 0.2)
            tip:AddDoubleLine("GPH:", MF.FormatCoinsText((total * 3600) / sec) .. "/hr", 0.75, 0.82, 0.92, 0.25, 0.78, 0.92)
            tip:AddDoubleLine("Deaths:", tostring(r.deaths or 0), 0.75, 0.82, 0.92, (r.deaths or 0) > 0 and 0.97 or 0.3, (r.deaths or 0) > 0 and 0.44 or 0.88, (r.deaths or 0) > 0 and 0.44 or 0.5)
        end)
    end
end

local function RenderGoldGraph(state, runs, st, startOffset, plotW, plotH)
    local maxTotal = 0
    local sumRaw, sumTotal = 0, 0
    local bestTotal = 0
    for _, r in ipairs(runs) do
        local raw = tonumber(r.rawGold) or 0
        local loot = (tonumber(r.vendorValue) or 0) + (tonumber(r.ahValue) or 0)
        local tot = raw + loot
        sumRaw = sumRaw + raw
        sumTotal = sumTotal + tot
        if tot > maxTotal then maxTotal = tot end
        if not r.failed and tot > bestTotal then bestTotal = tot end
    end

    local yMax = NiceGoldMax(maxTotal)
    DrawGrid(state, plotW, plotH, yMax, FormatAxisGold, 4)

    local avgTotal = #runs > 0 and (sumTotal / #runs) or 0
    if avgTotal > 0 then
        local avgY = math.min(plotH, math.max(0, (avgTotal / yMax) * plotH))
        DrawDashedHLine(state, avgY, plotW, MF.UI.COL.good, 0.50)
    end

    local avgRaw = #runs > 0 and (sumRaw / #runs) or 0
    state.summary:SetText(string.format(
        "Avg Raw: %s  •  Avg Total: %s  •  Best: %s",
        MF.FormatCoins(avgRaw, true),
        MF.FormatCoins(avgTotal, true),
        MF.FormatCoins(bestTotal > 0 and bestTotal or maxTotal, true)
    ))

    local step = (#runs <= 10) and 1 or ((#runs <= 20) and 2 or ((#runs <= 35) and 5 or 10))
    local slotW = plotW / math.max(1, #runs)
    local barW = math.max(4, math.min(26, math.floor(slotW * 0.68)))

    for i, r in ipairs(runs) do
        local raw = tonumber(r.rawGold) or 0
        local loot = (tonumber(r.vendorValue) or 0) + (tonumber(r.ahValue) or 0)
        local tot = raw + loot
        local sec = math.max(1, tonumber(r.insideSeconds) or 1)
        local cx = GetBarX(i, #runs, plotW)

        local rawH = (raw / yMax) * plotH
        local lootH = (loot / yMax) * plotH

        if raw > 0 then
            local bar = GetOrCreateTex(state, "bars", "ARTWORK")
            bar:ClearAllPoints()
            bar:SetPoint("BOTTOM", state.plot, "BOTTOMLEFT", cx, 1)
            bar:SetSize(barW, math.max(2, rawH))
            if r.failed then
                bar:SetVertexColor(0.75, 0.32, 0.32, 0.85)
            else
                bar:SetVertexColor(MF.UI.COL.gold[1], MF.UI.COL.gold[2], MF.UI.COL.gold[3], 0.92)
            end
            bar:Show()
        end

        if loot > 0 then
            local cap = GetOrCreateTex(state, "caps", "ARTWORK")
            cap:ClearAllPoints()
            local baseY = 1 + (raw > 0 and math.max(2, rawH) or 0)
            cap:SetPoint("BOTTOM", state.plot, "BOTTOMLEFT", cx, baseY)
            cap:SetSize(barW, math.max(2, lootH))
            if r.failed then
                cap:SetVertexColor(0.90, 0.48, 0.48, 0.72)
            else
                cap:SetVertexColor(MF.UI.COL.accent[1], MF.UI.COL.accent[2], MF.UI.COL.accent[3], 0.90)
            end
            cap:Show()
        end

        -- Small red pip at baseline to mark failed runs even if 0g
        if r.failed then
            local pip = GetOrCreateTex(state, "pips", "OVERLAY")
            pip:ClearAllPoints()
            pip:SetPoint("BOTTOM", state.plot, "BOTTOMLEFT", cx, 0)
            pip:SetSize(barW, 2)
            pip:SetVertexColor(MF.UI.COL.bad[1], MF.UI.COL.bad[2], MF.UI.COL.bad[3], 1)
            pip:Show()
        end

        if i == 1 or i == #runs or ((i - 1) % step == 0) then
            local lbl = GetOrCreateLabel(state, "xLabels", 9, MF.UI.COL.muted, "CENTER")
            lbl:ClearAllPoints()
            lbl:SetPoint("TOP", state.plot, "BOTTOMLEFT", cx, -6)
            lbl:SetText("#" .. tostring(startOffset + i))
            lbl:Show()
        end

        local runIdx = startOffset + i
        AttachHit(state, cx, slotW, plotH, function(tip)
            AddRunBaseTooltip(tip, r, runIdx, st)
            tip:AddDoubleLine("Raw Gold:", MF.FormatCoinsText(raw), 0.75, 0.82, 0.92, 1, 0.82, 0.2)
            tip:AddDoubleLine("Loot Value:", MF.FormatCoinsText(loot), 0.75, 0.82, 0.92, 0.25, 0.78, 0.92)
            tip:AddDoubleLine("Total Value:", MF.FormatCoinsText(tot), 0.75, 0.82, 0.92, 0.3, 0.88, 0.5)
            tip:AddDoubleLine("GPH:", MF.FormatCoinsText((tot * 3600) / sec) .. "/hr", 0.75, 0.82, 0.92, 1, 1, 1)
            tip:AddDoubleLine("Time:", MF.FormatDuration(sec), 0.75, 0.82, 0.92, 0.82, 0.88, 0.96)
        end)
    end
end

local function RenderOutcomeGraph(state, runs, st, startOffset, plotW, plotH)
    local wins, fails = 0, 0
    local recentWins, recentCount = 0, 0
    local recentWindow = math.min(10, #runs)

    for i, r in ipairs(runs) do
        if r.failed then
            fails = fails + 1
        else
            wins = wins + 1
        end
        if i > #runs - recentWindow then
            recentCount = recentCount + 1
            if not r.failed then recentWins = recentWins + 1 end
        end
    end

    local total = wins + fails
    local winPct = total > 0 and ((wins / total) * 100) or 0
    local recentPct = recentCount > 0 and ((recentWins / recentCount) * 100) or 0
    state.summary:SetText(string.format(
        "|cff4ade80%d Wins|r  •  |cffff6b6b%d Fails|r  •  Win Rate: |cffffd100%.0f%%|r  •  Last %d: |cff3fc7eb%.0f%%|r",
        wins, fails, winPct, recentCount, recentPct
    ))

    local yMax = NiceCountMax(math.max(wins, fails))
    local steps = math.min(4, yMax)
    local padX = 8
    DrawGrid(state, plotW, plotH, yMax, function(v)
        return tostring(MF.Round(v))
    end, steps)
    DrawXLabels(state, plotW, #runs, startOffset, nil, padX)

    local cumW, cumF = 0, 0
    local prevWX, prevWY, prevFX, prevFY
    local slotW = (plotW - padX * 2) / math.max(1, #runs)
    local pipW = math.max(3, math.min(12, math.floor(slotW * 0.72)))

    for i, r in ipairs(runs) do
        local isFailed = r.failed and true or false
        if isFailed then
            cumF = cumF + 1
        else
            cumW = cumW + 1
        end

        local x = GetLineX(i, #runs, plotW, padX)
        local wy = (cumW / yMax) * plotH
        local fy = (cumF / yMax) * plotH

        if prevWX then
            DrawSegment(state, prevWX, prevWY, x, wy, 2, MF.UI.COL.good, 0.95, "ARTWORK")
            DrawSegment(state, prevFX, prevFY, x, fy, 2, MF.UI.COL.bad, 0.90, "ARTWORK")
        end
        prevWX, prevWY = x, wy
        prevFX, prevFY = x, fy

        -- Highlight point where the corresponding counter incremented
        local dot = GetOrCreateTex(state, "dots", "OVERLAY")
        dot:ClearAllPoints()
        if isFailed then
            dot:SetPoint("CENTER", state.plot, "BOTTOMLEFT", x, fy)
            dot:SetVertexColor(MF.UI.COL.bad[1], MF.UI.COL.bad[2], MF.UI.COL.bad[3], 1)
        else
            dot:SetPoint("CENTER", state.plot, "BOTTOMLEFT", x, wy)
            dot:SetVertexColor(MF.UI.COL.good[1], MF.UI.COL.good[2], MF.UI.COL.good[3], 1)
        end
        dot:SetSize(6, 6)
        dot:Show()

        -- Outcome pip strip along bottom edge
        local pip = GetOrCreateTex(state, "pips", "OVERLAY")
        pip:ClearAllPoints()
        pip:SetPoint("BOTTOM", state.plot, "BOTTOMLEFT", x, 0)
        pip:SetSize(pipW, 4)
        if isFailed then
            pip:SetVertexColor(MF.UI.COL.bad[1], MF.UI.COL.bad[2], MF.UI.COL.bad[3], 0.95)
        else
            pip:SetVertexColor(MF.UI.COL.good[1], MF.UI.COL.good[2], MF.UI.COL.good[3], 0.95)
        end
        pip:Show()

        local runIdx = startOffset + i
        local snapW, snapF = cumW, cumF
        local snapPct = (snapW / (snapW + snapF)) * 100
        AttachHit(state, x, math.min(28, math.max(10, slotW)), plotH, function(tip)
            AddRunBaseTooltip(tip, r, runIdx, st)
            tip:AddDoubleLine("Result:", isFailed and "Failed" or "Win (Completed)", 0.75, 0.82, 0.92, isFailed and 0.97 or 0.3, isFailed and 0.44 or 0.88, isFailed and 0.44 or 0.5)
            tip:AddDoubleLine("Running Total:", string.format("%dW / %dF (%.0f%%)", snapW, snapF, snapPct), 0.75, 0.82, 0.92, 1, 0.82, 0.2)
            tip:AddDoubleLine("Time:", MF.FormatDuration(r.insideSeconds or 0), 0.75, 0.82, 0.92, 0.82, 0.88, 0.96)
            tip:AddDoubleLine("Deaths:", tostring(r.deaths or 0), 0.75, 0.82, 0.92, 1, 1, 1)
        end)
    end
end

function MF.UI.RunGraphs.Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", 10, -32)
    frame:SetPoint("BOTTOMRIGHT", -10, 10)
    frame:Hide()

    local summary = MF.UI.CreateFont(frame, 10, MF.UI.COL.sub, "LEFT")
    summary:SetPoint("TOPLEFT", 2, -2)
    summary:SetPoint("RIGHT", -72, 0)

    local rangeBtn = MF.UI.CreateButton(frame, 64, 18, "Last 20")
    rangeBtn:SetPoint("TOPRIGHT", 0, 1)
    rangeBtn:Hide()

    local plot = CreateFrame("Frame", nil, frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    plot:SetPoint("TOPLEFT", 46, -24)
    plot:SetPoint("BOTTOMRIGHT", -10, 22)
    MF.UI.ApplyBackdrop(plot, MF.UI.COL.trackBg, MF.UI.COL.border, 1)

    local crosshair = plot:CreateTexture(nil, "OVERLAY")
    crosshair:SetWidth(1)
    crosshair:SetTexture("Interface\\Buttons\\WHITE8X8")
    crosshair:SetVertexColor(1, 1, 1, 0.28)
    crosshair:Hide()

    local emptyTxt = MF.UI.CreateFont(plot, 11, MF.UI.COL.muted, "CENTER")
    emptyTxt:SetPoint("CENTER", 0, 0)
    emptyTxt:SetText("No runs logged in this dungeon yet.\nComplete or fail a run to view progress graphs!")
    emptyTxt:Hide()

    local state = {
        frame = frame,
        summary = summary,
        rangeBtn = rangeBtn,
        plot = plot,
        crosshair = crosshair,
        emptyTxt = emptyTxt,
        limitMode = "all", -- "all" or "recent20"
        lines = {}, linesIdx = 0,
        dots = {}, dotsIdx = 0,
        bars = {}, barsIdx = 0,
        caps = {}, capsIdx = 0,
        pips = {}, pipsIdx = 0,
        grids = {}, gridsIdx = 0,
        yLabels = {}, yLabelsIdx = 0,
        xLabels = {}, xLabelsIdx = 0,
        hits = {}, hitsIdx = 0,
    }

    rangeBtn:SetScript("OnClick", function()
        state.limitMode = (state.limitMode == "all") and "recent20" or "all"
        if state._lastArgs then
            MF.UI.RunGraphs.Render(state, state._lastArgs.mode, state._lastArgs.runs, state._lastArgs.st)
        end
    end)

    return state
end

function MF.UI.RunGraphs.Hide(state)
    if not state then return end
    state.crosshair:Hide()
    state.frame:Hide()
    GameTooltip:Hide()
end

function MF.UI.RunGraphs.Render(state, mode, allRuns, st)
    if not state then return end
    state._lastArgs = { mode = mode, runs = allRuns, st = st }
    state.frame:Show()
    ResetPools(state)

    local totalCount = allRuns and #allRuns or 0
    if totalCount == 0 then
        state.summary:SetText("")
        state.rangeBtn:Hide()
        state.emptyTxt:Show()
        return
    end
    state.emptyTxt:Hide()

    local runs = allRuns
    local startOffset = 0
    if totalCount > 20 then
        state.rangeBtn:Show()
        if state.limitMode == "recent20" then
            state.rangeBtn:SetLabel("Show All")
            startOffset = totalCount - 20
            runs = {}
            for i = startOffset + 1, totalCount do
                runs[#runs + 1] = allRuns[i]
            end
        else
            state.rangeBtn:SetLabel("Last 20")
        end
    else
        state.rangeBtn:Hide()
    end

    -- Fallback dimensions when frame hasn't completed a layout pass yet.
    local plotW = state.plot:GetWidth()
    local plotH = state.plot:GetHeight()
    if not plotW or plotW < 50 then plotW = 472 end
    if not plotH or plotH < 50 then plotH = 210 end

    if mode == "time" then
        RenderTimeGraph(state, runs, st, startOffset, plotW, plotH)
    elseif mode == "gold" then
        RenderGoldGraph(state, runs, st, startOffset, plotW, plotH)
    elseif mode == "outcomes" then
        RenderOutcomeGraph(state, runs, st, startOffset, plotW, plotH)
    end
end
