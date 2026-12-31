-- Ideal Detailed Analysis & Threat Analyzer (IDATA) minimap button (hand-rolled, no libraries; IRS pattern).
-- Left-click toggles the panel (family SOP), right-click
-- opens the mirror menu (SOP 17, same entries as Titan:
-- Show Meters + Show All Windows, frequent ticks), drag
-- moves it around the minimap edge. Hideable
-- from Settings
-- (the only hide route). Icon is our own crossed-swords
-- art (Media/IDATASwords.tga, 128x128; IDLE IdealEye
-- precedent), never the seal.

local D = IDATA
local MINIMAP_ICON = D.BUTTON_ICON
local button, dragMoved, dragMovedAt = nil, false, nil

local function UpdatePosition()
  if not button then return end
  local angle = math.rad(D.DB().minimapAngle or 200)
  local radius = (Minimap:GetWidth() or 0) / 2
  if radius <= 0 then radius = 80 end
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER",
    math.cos(angle) * radius, math.sin(angle) * radius)
end

-- Factory RESET (0.4.24) restores the default angle;
-- re-seat the button without a reload.
function D.RefreshMinimapPosition()
  UpdatePosition()
end

function D.ApplyMinimapVisibility()
  if not button then return end
  if D.DB().minimapShow == false then
    button:Hide()
  else
    -- Re-seat on show (copied ITIME RefreshMinimap):
    -- a minimap resize while hidden left stale radius.
    UpdatePosition()
    button:Show()
  end
end

local function AngleFromCursor()
  local mx, my = Minimap:GetCenter()
  if not mx or not my then
    return D.DB().minimapAngle or 200
  end
  local scale = Minimap:GetEffectiveScale() or 1
  if scale <= 0 then scale = 1 end
  local cx, cy = GetCursorPosition()
  cx, cy = cx / scale, cy / scale
  return math.deg((math.atan2 or math.atan)(cy - my, cx - mx))
end

local minimapInitialized = false
function D.InitMinimap()
  if minimapInitialized then return end
  if button then
    -- Partial init retry: button stands, finish the
    -- seat/visibility the failed pass never reached.
    UpdatePosition()
    D.ApplyMinimapVisibility()
    minimapInitialized = true
    return
  end
  button = CreateFrame("Button", "IDATAMinimapButton", Minimap)
  button:SetSize(32, 32)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")

  -- Icon fit (0.4.4: Thaxtin live 0.4.3 -- hilts and tips
  -- cut off at the rim, too big, sits left. Swords re-cut
  -- SMALLER in the TGA, shifted right, vertically centred,
  -- whole swords with clear margin inside the rim; icon
  -- and disc 25 -> 23).
  local bg = button:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  bg:SetSize(23, 23)
  bg:SetPoint("CENTER", button, "CENTER", 0, 0)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(23, 23)
  icon:SetPoint("CENTER", button, "CENTER", 0, 0)
  icon:SetTexture(MINIMAP_ICON) -- round-masked art, no crop

  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetSize(54, 54)
  border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

  -- SOP section 27 red T badge, test builds only.
  -- Copied: IdealReminderSystem/Minimap.lua:78.
  if D.IsTestBuild and D.IsTestBuild() then
    local badge = button:CreateFontString(nil,
      "OVERLAY", "GameFontNormalLarge")
    badge:SetPoint("BOTTOMRIGHT", button,
      "BOTTOMRIGHT", 2, -2)
    badge:SetText("|cffff0000T|r")
  end

  -- SOP section 22: highlight on every minimap button
  -- (peer shape IDLE/IMOB).
  button:SetHighlightTexture(
    "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  D.HoverTooltip(button, "ANCHOR_LEFT",
    function(tooltip)
      local lines = D.BrokerTooltipLines({
        "Left click: toggle panel",
        "Left click and hold: drag",
        "Right click: Options",
      })
      for _, line in ipairs(lines) do
        tooltip:AddLine(line)
      end
    end)

  -- Drag guard from the START angle with wrap delta
  -- (copied ITIME Surfaces.lua dragStartAngle): the
  -- per-tick compare against the just-written angle
  -- never fired on a slow drag (release toggled the
  -- panel), and the [0,360) saved range vs atan2
  -- [-180,180] diffed ~360 on the left half after
  -- reload, swallowing a <1-degree nudge's click.
  local dragStartAngle = nil
  button:SetScript("OnDragStart", function(self)
    dragMoved = false
    dragMovedAt = nil
    dragStartAngle = D.DB().minimapAngle or 200
    self:SetScript("OnUpdate", function()
      local angle = AngleFromCursor()
      local delta = math.abs(angle
        - (dragStartAngle or angle)) % 360
      if delta > 180 then delta = 360 - delta end
      if delta > 1 then dragMoved = true end
      D.DB().minimapAngle = angle % 360
      UpdatePosition()
    end)
  end)
  -- Interrupted drag (hide mid-drag): never leave the
  -- cursor-chase OnUpdate installed.
  button:HookScript("OnHide", function(self)
    self:SetScript("OnUpdate", nil)
    dragMoved = false
    dragMovedAt = nil
  end)
  -- Minimap resized (Edit Mode / minimap addon): the
  -- SOP radius formula recomputes, button stays on
  -- the ring. HookScript, never clobber.
  if Minimap.HookScript then
    Minimap:HookScript("OnSizeChanged", UpdatePosition)
  end
  button:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
    -- Final angle at drop: the last OnUpdate can lag
    -- the cursor, saving a spot short of where the
    -- button was let go (placement sweep).
    D.DB().minimapAngle = AngleFromCursor() % 360
    dragMovedAt = dragMoved and GetTime
      and GetTime() or nil
    UpdatePosition()
  end)
  -- Minimap resized (display/UI-scale change): radius
  -- is read from the live minimap width, re-seat.
  local mev = CreateFrame("Frame")
  mev:RegisterEvent("DISPLAY_SIZE_CHANGED")
  mev:RegisterEvent("UI_SCALE_CHANGED")
  mev:SetScript("OnEvent", function() UpdatePosition() end)
  button:SetScript("OnClick", function(_, btn)
    -- Drag guard left-only (copied IOPEN/IMOB): a drag
    -- ending off-button must not eat the next
    -- right-click menu.
    if btn == "RightButton" then
      dragMoved = false
      if D.HideHoverTooltips then
        D.HideHoverTooltips()
      elseif GameTooltip then GameTooltip:Hide() end
      if D.ToggleBrokerMenu then
        D.ToggleBrokerMenu(button)
      end
    elseif btn == "LeftButton" then
      -- Expiring drag guard (bar shape): suppresses
      -- only the drag-release click; a drag released
      -- off-button must not eat the next genuine
      -- left-click panel toggle.
      if dragMoved then
        local at = dragMovedAt
        dragMoved = false
        dragMovedAt = nil
        if type(at) == "number" and GetTime
            and GetTime() - at <= 0.25 then
          return
        end
      end
      if D.TogglePanel then D.TogglePanel() end
    end
  end)

  UpdatePosition()
  D.ApplyMinimapVisibility()
  minimapInitialized = true
end
