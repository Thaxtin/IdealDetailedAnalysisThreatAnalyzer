-- Ideal Detailed Analysis & Threat Analyzer (IDATA) minimap button (hand-rolled, no libraries; IRS pattern).
-- Left-click toggles all meter windows, right-click toggles
-- the panel, drag moves it around the minimap edge. Hideable
-- from Settings
-- (the only hide route). Icon is a game texture, never the seal.

local D = IDATA
local MINIMAP_ICON = "Interface\\Icons\\INV_Shield_06"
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

  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(20, 20)
  icon:SetPoint("CENTER", button, "CENTER", 0, 0)
  icon:SetTexture(MINIMAP_ICON)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetSize(54, 54)
  border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("IDATA " .. D.VERSION)
    local modes = {}
    for i = 1, D.MeterWindowCount() do
      modes[#modes + 1] = D.ModeLabel(D.MeterWindowMode(i))
    end
    GameTooltip:AddLine("Role: " .. D.DB().roleOverride
      .. "  Windows: " .. table.concat(modes, ", "), 1, 1, 1)
    GameTooltip:AddLine("Left click: toggle meter windows",
      1, 1, 1)
    GameTooltip:AddLine("Left click and hold: drag", 1, 1, 1)
    GameTooltip:AddLine("Right click: toggle panel", 1, 1, 1)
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
      if D.TogglePanel then D.TogglePanel() end
    elseif D.ToggleMeter then
      D.ToggleMeter()
    end
  end)

  UpdatePosition()
  D.ApplyMinimapVisibility()
end
