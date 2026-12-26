-- Ideal Detailed Analysis & Threat Analyzer (IDATA) minimap button (hand-rolled, no libraries; IRS pattern).
-- Left-click toggles all meter windows, right-click opens
-- the mirror menu (SOP 17, same entries as Titan), drag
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

  -- 0.4.2 fit fix (Thaxtin live: swords sat high/small,
  -- "off center", "dont quite fit"): art zoomed with a
  -- circular alpha mask in the TGA itself, icon enlarged
  -- 20 -> 25 over a dark disc (ITCH peer shape), so the
  -- crossed swords fill the round button centred like
  -- peer buttons, tips/hilts inside the rim.
  local bg = button:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  bg:SetSize(25, 25)
  bg:SetPoint("CENTER", button, "CENTER", 0, 0)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(25, 25)
  icon:SetPoint("CENTER", button, "CENTER", 0, 0)
  icon:SetTexture(MINIMAP_ICON) -- round-masked art, no crop

  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetSize(54, 54)
  border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    local lines = D.BrokerTooltipLines({
      "Left click: toggle meter windows",
      "Left click and hold: drag",
      "Right click: options",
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
      if GameTooltip then GameTooltip:Hide() end
      if D.ToggleBrokerMenu then
        D.ToggleBrokerMenu(button)
      end
    elseif D.ToggleMeter then
      D.ToggleMeter()
    end
  end)

  UpdatePosition()
  D.ApplyMinimapVisibility()
end
