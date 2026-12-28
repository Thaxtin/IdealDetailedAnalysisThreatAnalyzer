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
local button, dragMoved = nil, false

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
    button:Show()
  end
end

local function AngleFromCursor()
  local mx, my = Minimap:GetCenter()
  local scale = Minimap:GetEffectiveScale()
  local cx, cy = GetCursorPosition()
  cx, cy = cx / scale, cy / scale
  return math.deg((math.atan2 or math.atan)(cy - my, cx - mx))
end

function D.InitMinimap()
  if button then return end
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

  -- SOP section 22: highlight on every minimap button
  -- (peer shape IDLE/IMOB).
  button:SetHighlightTexture(
    "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    local lines = D.BrokerTooltipLines({
      "Left click: toggle panel",
      "Left click and hold: drag",
      "Right click: Options",
    })
    for _, line in ipairs(lines) do
      GameTooltip:AddLine(line)
    end
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)

  button:SetScript("OnDragStart", function(self)
    dragMoved = false
    self:SetScript("OnUpdate", function()
      local angle = AngleFromCursor()
      if math.abs(angle - (D.DB().minimapAngle or 200)) > 1 then
        dragMoved = true
      end
      D.DB().minimapAngle = angle
      UpdatePosition()
    end)
  end)
  button:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
  end)
  button:SetScript("OnClick", function(_, btn)
    if dragMoved then dragMoved = false; return end
    if btn == "RightButton" then
      if D.HideHoverTooltips then
        D.HideHoverTooltips()
      elseif GameTooltip then GameTooltip:Hide() end
      if D.ToggleBrokerMenu then
        D.ToggleBrokerMenu(button)
      end
    elseif btn == "LeftButton" and D.TogglePanel then
      D.TogglePanel()
    end
  end)

  UpdatePosition()
  D.ApplyMinimapVisibility()
end
