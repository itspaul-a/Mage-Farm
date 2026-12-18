local _, MF = ...

local minimapBtn

local function PositionButton(btn, angleDeg)
    local rad = math.rad(angleDeg or 215)
    local radius = 80
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

local function CreateMinimapButton()
    if minimapBtn or not Minimap then return end

    local btn = CreateFrame("Button", "MageFarmMinimapButton", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    local overlay = btn:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    overlay:SetPoint("TOPLEFT")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("CENTER", 0, 1)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetTexture("Interface\\Icons\\Spell_Frost_FrostBolt02")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("CENTER", 0, 1)

    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            local angle = math.deg(math.atan2(cy - my, cx - mx))
            if MF.db and MF.db.settings then
                MF.db.settings.minimapAngle = angle
            end
            PositionButton(self, angle)
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    btn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            if MF.UI and MF.UI.ToggleHUD then MF.UI.ToggleHUD() end
        else
            if MF.UI and MF.UI.ToggleMainWindow then MF.UI.ToggleMainWindow() end
        end
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cff3fc7ebMage|r|cffffd100Farm|r")
        local active = MF.RunTracker and MF.RunTracker.GetLiveMetrics()
        if active then
            GameTooltip:AddDoubleLine("Active:", active.run.dungeonKey, 0.75, 0.85, 0.95, 0.25, 0.78, 0.92)
            GameTooltip:AddDoubleLine("Time / Raw:", MF.FormatDuration(active.insideSeconds) .. " / " .. MF.FormatCoinsText(active.rawGold), 0.75, 0.85, 0.95, 1, 0.82, 0.2)
        end
        local lock = MF.Lockouts and MF.Lockouts.GetStatus()
        if lock then
            GameTooltip:AddDoubleLine("Lockouts (5/hr):", string.format("%d / %d", lock.used, lock.max), 0.75, 0.85, 0.95, 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-Click: Open Farm Tracker", 0.3, 0.9, 0.5)
        GameTooltip:AddLine("Right-Click: Toggle Live HUD", 0.8, 0.85, 0.95)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local angle = (MF.db and MF.db.settings and MF.db.settings.minimapAngle) or 215
    PositionButton(btn, angle)
    if MF.db and MF.db.settings and MF.db.settings.minimapHidden then
        btn:Hide()
    end
    minimapBtn = btn
end

MF:RegisterCallback("ADDON_READY", CreateMinimapButton)

SLASH_MAGEFARM1 = "/mf"
SLASH_MAGEFARM2 = "/magefarm"
SlashCmdList["MAGEFARM"] = function(msg)
    local cmd = strtrim((msg or ""):lower())
    if cmd == "" or cmd == "open" or cmd == "show" then
        MF.UI.ToggleMainWindow()
    elseif cmd == "hud" then
        MF.UI.ToggleHUD()
    elseif cmd == "finish" or cmd == "end" then
        local ok = MF.RunTracker.FinishRun(false, false)
        MF.Print(ok and "Active run saved." or "No active run with activity to save.")
    elseif cmd == "fail" or cmd == "failed" then
        local ok = MF.RunTracker.FinishRun(false, true)
        MF.Print(ok and "Active run marked as failed and saved." or "No active run to mark as failed.")
    elseif cmd == "discard" then
        MF.RunTracker.FinishRun(true)
        MF.Print("Active run discarded.")
    elseif cmd == "reset" then
        if IsInInstance and IsInInstance() then
            MF.Print("Step outside the instance before resetting.")
        elseif ResetInstances then
            ResetInstances()
        end
    elseif cmd == "minimap" then
        MF.db.settings.minimapHidden = not MF.db.settings.minimapHidden
        if minimapBtn then
            minimapBtn:SetShown(not MF.db.settings.minimapHidden)
        end
    elseif cmd == "clearlockouts" then
        MF.Lockouts.ClearAll()
        MF.Print("Tracked hourly lockouts cleared.")
    elseif cmd == "debug" then
        local dbg = MF.RunTracker.GetDebugState()
        local inInst, instType = IsInInstance and IsInInstance()
        local instName, _, _, _, _, _, _, instID = GetInstanceInfo and GetInstanceInfo()
        MF.Print(string.format("InInstance=%s (%s) Name=%s ID=%s | Resolved=%s (%s)",
            tostring(inInst), tostring(instType), tostring(instName), tostring(instID),
            tostring(dbg.resolvedKey), tostring(dbg.confirmed)
        ))
        MF.Print(string.format("Money: last=%s cur=%s | Merchant=%s MailTrade=%s",
            tostring(dbg.lastMoney), tostring(dbg.currentMoney),
            tostring(dbg.atMerchant), tostring(dbg.atMailOrTrade)
        ))
        if dbg.activeRun then
            MF.Print(string.format("ActiveRun=%s inside=%s time=%.0fs raw=%dc loot=%dc deaths=%d",
                tostring(dbg.activeRun.dungeonKey), tostring(dbg.activeRun.isInside),
                dbg.activeRun.insideSeconds or 0, dbg.activeRun.rawGold or 0,
                (dbg.activeRun.vendorValue or 0) + (dbg.activeRun.ahValue or 0),
                dbg.activeRun.deaths or 0
            ))
        else
            MF.Print("ActiveRun=nil")
        end
    else
        MF.Print("Commands: /mf (window), /mf hud, /mf finish, /mf fail, /mf discard, /mf reset, /mf minimap, /mf debug")
    end
end

function MageFarm_OnAddonCompartmentClick(_, button)
    if button == "RightButton" then
        if MF.UI and MF.UI.ToggleHUD then MF.UI.ToggleHUD() end
    else
        if MF.UI and MF.UI.ToggleMainWindow then MF.UI.ToggleMainWindow() end
    end
end
