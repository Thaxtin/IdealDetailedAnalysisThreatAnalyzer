-- Ideal Detailed Analysis & Threat Analyzer (IDATA) panel:
-- Settings / What's New / About tabs, Family Panel SOP dress
-- (family-panel-sop-20261219.md, IRS/IDLE shipped patterns).
-- Every visible control wired. Functional subtitle sits
-- under the panel title in the banner (SOP basics); the
-- settled hook stays separate in About.

local D = IDATA
local panel, pages, tabBtns = nil, {}, {}
local minimapCheck, autoResetCheck, roleBtn
local barCheck, snapCheck, barLockCheck
local barDisplayChecks = {}
local barScaleSlider, barScaleValue
local plateChecks = {}
local petsCheck, lockCheck
local windowChecks, windowLabels = {}, {}
local opacitySlider, opacityValue = nil, nil
local appearanceScope = "all" -- "all" or window index
local scopeBtn, fontBtn, bgBtn, barBtn, sizeValue,
  barHeightValue
local testCheck, borderCheck
local warnCheck, warnGroupedCheck
local warnYellowBtn, warnRedBtn, warnDelayValue
local function ScopeLabel()
  if appearanceScope == "all" then
    return "Apply to: All Windows"
  end
  local win = D.DB().windows[appearanceScope]
  if not win then
    appearanceScope = "all"
    return "Apply to: All Windows"
  end
  return "Apply to: Window " .. appearanceScope
    .. " (" .. D.ModeLabel(win.mode) .. ")"
end
local function ScopedLook()
  if appearanceScope == "all" then
    return D.NormalizeAppearance(D.DB()).all
  end
  return D.AppearanceFor(D.DB(), appearanceScope)
end

-- What's New (SOP section 11): newest first.
local WHATS_NEW = {
  { "1.0.6", "New: IDATA has its own bar showing your "
    .. "resolved role - Tank, Healer or DPS, exactly what "
    .. "the auto-switch decided. It snaps end to end with "
    .. "the other Ideal bars into one strip you arrange: "
    .. "drag the left end to move the whole strip, "
    .. "drag a bar away to "
    .. "break it loose and rearrange, hide one and "
    .. "the gap closes. "
    .. "Show bar and Snap to other Ideal bars ticks live "
    .. "in Settings and every right-click menu; /idata "
    .. "bar shows or hides it, and Bar scale sizes the "
    .. "whole strip. Meter panels learned the same "
    .. "manners: they snap to the side you approached, "
    .. "flush at the edge you aligned to, never into a "
    .. "seat another panel holds. This panel remembers "
    .. "where you leave it and seats flush at a screen "
    .. "edge. Tooltips and menus stay up while your "
    .. "mouse is on them, with no timeout - a menu "
    .. "closes when the mouse leaves it. A bar you drag loose stays "
    .. "loose across reloads - the strip no longer "
    .. "reforms around it. A new Lock bar tick in "
    .. "Settings and every right-click menu pins the "
    .. "bar so it cannot be dragged or broken loose. "
    .. "Show Icon, Show Label Text and Show Colored "
    .. "Text ticks now sit in Settings as well as on "
    .. "every right-click menu, so what the bar readout "
    .. "shows can be changed from either place. "
    .. "Fixed: one part failing to start after a "
    .. "reload could take the windows, minimap button "
    .. "and bar down with it - each part now starts "
    .. "on its own and retries, so IDATA cannot come "
    .. "back from a reload missing."
    .. "Bars, windows, this panel and the minimap "
    .. "button keep their places across reloads and "
    .. "screen-size changes." },
  { "1.0.5", "Threat % and crossed swords now rebind "
    .. "to Blizzard's current nameplates every refresh, "
    .. "so joining a group (which rebuilds plates) can "
    .. "no longer leave them dead until relog. The "
    .. "plate ticks and Role picker also live in "
    .. "Settings, so using no meter windows still "
    .. "leaves every plate option in reach." },
  { "1.0.4", "The crossed swords now explain "
    .. "themselves in Settings and the listing: tank "
    .. "colours mean the opposite of DPS and healer "
    .. "colours, so a solo bear holding a mob at 100% "
    .. "correctly sees green; human and cat form "
    .. "correctly read DPS. Warning Sound pickers "
    .. "now offer all 24 verified Forever bells, and "
    .. "Warning Sounds plus Only while grouped can be "
    .. "ticked from the minimap or Titan right-click "
    .. "menu as well as Settings." },
  { "1.0.3", "Warning Sounds gained an indented "
    .. "Only while grouped tick, on by default, so "
    .. "the bells stay quiet while you are solo. "
    .. "Warning Sounds itself is still off by "
    .. "default. Its tick also moved clear of the "
    .. "gold section line." },
  { "1.0.2", "The minimap button now highlights "
    .. "under your cursor, like every other Ideal "
    .. "button. Meter windows no longer wear a black "
    .. "border by default; tick Border in Appearance "
    .. "to bring it back. The About page now carries "
    .. "this addon's own CurseForge address in a gold "
    .. "box beside the author address." },
  { "1.0.1", "Removed the chat line printed on "
    .. "login. About page addresses now sit in "
    .. "gold boxes: click to select, Ctrl+C to copy." },
  "Published December 26, 2026",
}

-- SOP section 7 house kit.
local HOUSE_EDGE = { 0.85, 0.65, 0.25 }
local function HouseBackdrop(frame, bgR, bgG, bgB)
  frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
  frame:SetBackdropColor(bgR, bgG, bgB, 1)
  frame:SetBackdropBorderColor(HOUSE_EDGE[1], HOUSE_EDGE[2],
    HOUSE_EDGE[3], 1)
end
local function HouseButton(parent, label, w, h)
  local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
  btn:SetSize(w or 80, h or 22)
  HouseBackdrop(btn, 0.23, 0.06, 0.05)
  local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  fs:SetAllPoints(btn)
  fs:SetText(label or "")
  fs:SetTextColor(1, 0.87, 0.60)
  btn:SetFontString(fs)
  btn.label = fs
  local hi = btn:CreateTexture()
  hi:SetAllPoints(btn)
  hi:SetColorTexture(1, 0.85, 0.4, 0.16)
  btn:SetHighlightTexture(hi)
  local pu = btn:CreateTexture()
  pu:SetAllPoints(btn)
  pu:SetColorTexture(0, 0, 0, 0.28)
  btn:SetPushedTexture(pu)
  return btn
end

-- Canonical panel seat (1.0.6-T, bar arrangement lesson):
-- one TOPLEFT point against UIParent, clamped on screen,
-- flush to a screen edge inside the snap catch. Named
-- frames otherwise get client layout-local restore that
-- fights addon layout (Meter.lua ForeverMeter trap), so
-- user-placed is cleared and our own saved point (main
-- panel only) is the one truth.
local panelDragged = false
local function CanonicalPanelSeat(frame, save)
  -- SetUserPlaced errors on a frame neither movable nor
  -- resizable (Thaxtin live 2026-12-30: saved-seat
  -- restore ran before SetMovable). Peer drag-stop
  -- shapes (EllesmereUI Shifter, Naowh Move) only call
  -- it on movable frames; guard the same way.
  if frame.SetUserPlaced
    and ((frame.IsMovable and frame:IsMovable())
      or (frame.IsResizable and frame:IsResizable())) then
    frame:SetUserPlaced(false)
  end
  local left, top = frame:GetLeft(), frame:GetTop()
  if not left or not top then return end
  -- Scale-aware (panel audit): GetLeft/GetTop and the
  -- saved point are UIParent units; the anchor offset
  -- is in the frame's scaled units, and the effective
  -- size is size x scale.
  local scale = frame:GetScale() or 1
  if scale <= 0 then scale = 1 end
  local x, y = D.PanelDropPoint(left, top,
    frame:GetWidth() * scale,
    frame:GetHeight() * scale,
    UIParent:GetWidth(), UIParent:GetHeight())
  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
    x / scale, y / scale)
  if save then
    local db = D.DB()
    db.panelX, db.panelY = x, y
  end
end
-- Scale-to-fit (panel audit): 560x900 overflows a
-- short UIParent and the footer can never be dragged
-- into view. Fit at build, on display change, and
-- before show; saved point stays UIParent units.
local function FitPanelToScreen(frame)
  if not frame then return end
  frame:SetScale(D.PanelFitScale(
    UIParent:GetWidth(), UIParent:GetHeight(),
    frame:GetWidth(), frame:GetHeight()))
end
local function PanelDragStart(self)
  if self.Raise then self:Raise() end
  self:StartMoving()
end

-- Fail-safe factory RESET confirm (0.4.24, family
-- dress 0.4.25 Thaxtin: plain Blizzard popup replaced;
-- banner swords 0.4.26, bigger 0.4.27 Thaxtin,
-- IMOB spyglass shape):
-- house dark frame, banner plate and HouseButtons, red
-- RESET beside Cancel. Wording unchanged: the popup
-- spells out exactly what dies before anything wipes.
-- Distinct from the meter Reset button (sessions only).
local resetConfirm
local function ConfirmFactoryReset()
  if not resetConfirm then
    local f = CreateFrame("Frame",
      "IDATAFactoryResetConfirm", UIParent,
      "BackdropTemplate")
    f:SetSize(420, 216)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({
      bgFile =
        "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
      edgeFile =
        "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
      tile = true, tileSize = 32, edgeSize = 32,
      insets = { left = 11, right = 12, top = 12,
        bottom = 11 },
    })
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    if f.SetUserPlaced then f:SetUserPlaced(false) end
    f:SetScript("OnDragStart", PanelDragStart)
    f:SetScript("OnDragStop", function(self)
      self:StopMovingOrSizing()
      CanonicalPanelSeat(self, false)
    end)
    if UISpecialFrames then
      UISpecialFrames[#UISpecialFrames + 1] =
        "IDATAFactoryResetConfirm"
    end
    -- SOP inner sheet + banner plate, panel pattern.
    local sheet = f:CreateTexture(nil, "BACKGROUND")
    sheet:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -18)
    sheet:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT",
      -18, 18)
    sheet:SetColorTexture(0.04, 0.04, 0.05, 0.97)
    local bannerPath = "Interface\\AddOns\\"
      .. D.ADDON_FOLDER .. "\\IdealBanner"
    local function BannerSlice(l, r)
      local t = f:CreateTexture(nil, "ARTWORK")
      t:SetTexture(bannerPath)
      t:SetTexCoord(l, r, 0, 1)
      t:SetHeight(40)
      return t
    end
    local bLeft = BannerSlice(0, 0.125)
    bLeft:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -8)
    bLeft:SetWidth(80)
    local bRight = BannerSlice(0.875, 1)
    bRight:SetPoint("TOPRIGHT", f, "TOPRIGHT", -20, -8)
    bRight:SetWidth(80)
    local bCenter = BannerSlice(0.125, 0.875)
    bCenter:SetPoint("TOPLEFT", bLeft, "TOPRIGHT", 0, 0)
    bCenter:SetPoint("TOPRIGHT", bRight, "TOPLEFT", 0, 0)
    -- Crossed swords centrepiece (0.4.26, bigger
    -- 0.4.27, Thaxtin), IMOB spyglass shape: own icon
    -- centred on the banner band, sublayer above the
    -- slices. IMOB's glass is 44 on a 52 band; this
    -- band is 40 high (top -8, centre -28), so the
    -- 44 swords at top -6 stand slightly proud of
    -- the plate, same centre line, clear of the
    -- warning text at -62. Popup only: the panel
    -- banner carries the title text, and IMOB puts
    -- its glass in the pop-up, not the panel.
    local swords = f:CreateTexture(nil, "ARTWORK")
    swords:SetDrawLayer("ARTWORK", 1)
    swords:SetSize(44, 44)
    swords:SetPoint("TOP", f, "TOP", 0, -6)
    swords:SetTexture(D.BUTTON_ICON)
    local text = f:CreateFontString(nil, "OVERLAY",
      "GameFontNormal")
    text:SetPoint("TOPLEFT", f, "TOPLEFT", 36, -62)
    text:SetPoint("TOPRIGHT", f, "TOPRIGHT", -36, -62)
    text:SetJustifyH("CENTER")
    text:SetTextColor(0.92, 0.90, 0.84)
    text:SetText("RESET IDATA to fresh-install defaults?\n\n"
      .. "All meter windows will close except one "
      .. "Damage window. Every IDATA setting will be "
      .. "lost, and all current meter data will be "
      .. "cleared.\n\nThis cannot be undone.")
    local resetBtn = HouseButton(f, "RESET", 120, 24)
    resetBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT",
      72, 24)
    resetBtn.label:SetTextColor(1, 0.38, 0.32)
    resetBtn:SetScript("OnClick", function()
      f:Hide()
      appearanceScope = "all"
      if D.FactoryReset then D.FactoryReset() end
      D.RefreshPanel()
    end)
    local cancelBtn = HouseButton(f, "Cancel", 120, 24)
    cancelBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT",
      -72, 24)
    cancelBtn:SetScript("OnClick",
      function() f:Hide() end)
    resetConfirm = f
  end
  resetConfirm:Show()
  resetConfirm:Raise()
end

local function ShowPage(name)
  for key, page in pairs(pages) do
    if key == name then
      page:Show()
      if page.ResetScroll then page.ResetScroll() end
    else
      page:Hide()
    end
  end
  for key, btn in pairs(tabBtns) do
    if key == name then
      btn.label:SetTextColor(1, 0.87, 0.60)
      btn.underline:Show()
    else
      btn.label:SetTextColor(0.70, 0.64, 0.55)
      btn.underline:Hide()
    end
  end
end

-- SOP section 8 tabs: house kit, 104x24, pitch 110, TOPLEFT (16,-68),
-- selection pair (gold underline + label contrast).
local function MakeTab(parent, label, x, pageName)
  local btn = HouseButton(parent, label, 104, 24)
  btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -68)
  btn.label:SetTextColor(0.70, 0.64, 0.55)
  local ul = btn:CreateTexture(nil, "OVERLAY")
  ul:SetSize(100, 2)
  ul:SetPoint("BOTTOM", 0, 2)
  ul:SetColorTexture(1, 0.82, 0.35, 1)
  ul:Hide()
  btn.underline = ul
  btn:SetScript("OnClick", function() ShowPage(pageName) end)
  tabBtns[pageName] = btn
  return btn
end

-- Scrolling text page with visible scrollbar (SOP section 8),
-- IDLE MakeTextPage pattern: clamped scroll, bar hides when the
-- content fits, opens at its own top on tab select.
local function TextPage(parent)
  local page = CreateFrame("Frame", nil, parent)
  page:SetPoint("TOPLEFT", parent, "TOPLEFT", 24, -100)
  page:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -24, 40)
  local sf = CreateFrame("ScrollFrame", nil, page)
  sf:SetPoint("TOPLEFT", 0, 0)
  sf:SetPoint("BOTTOMRIGHT", -14, 0)
  local child = CreateFrame("Frame", nil, sf)
  child:SetSize(484, 300)
  sf:SetScrollChild(child)
  sf:EnableMouseWheel(true)
  local bar = CreateFrame("Slider", nil, page)
  bar:SetOrientation("VERTICAL")
  bar:SetWidth(10)
  bar:SetPoint("TOPRIGHT", 0, 0)
  bar:SetPoint("BOTTOMRIGHT", 0, 0)
  bar:SetMinMaxValues(0, 0)
  bar:SetValueStep(1)
  bar:SetValue(0)
  local thumb = bar:CreateTexture(nil, "OVERLAY")
  thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
  thumb:SetVertexColor(0.55, 0.48, 0.3)
  thumb:SetSize(10, 36)
  bar:SetThumbTexture(thumb)
  local function MaxOff()
    return math.max(0, child:GetHeight() - sf:GetHeight())
  end
  local function SetScroll(v)
    local m = MaxOff()
    if v < 0 then v = 0 elseif v > m then v = m end
    sf:SetVerticalScroll(v)
  end
  local function SyncBar()
    local maxOff = MaxOff()
    bar:SetMinMaxValues(0, maxOff)
    bar._syncing = true
    bar:SetValue(sf:GetVerticalScroll())
    bar._syncing = false
    if maxOff > 0 then bar:Show() else bar:Hide() end
  end
  sf:SetScript("OnMouseWheel", function(self, delta)
    SetScroll(self:GetVerticalScroll() - delta * 30)
    SyncBar()
  end)
  bar:EnableMouseWheel(true)
  bar:SetScript("OnMouseWheel", function(_, delta)
    SetScroll(sf:GetVerticalScroll() - delta * 30)
    SyncBar()
  end)
  bar:SetScript("OnValueChanged", function(self, value)
    if self._syncing then return end
    SetScroll(value)
  end)
  page.child = child
  page.SyncBar = SyncBar
  page.ResetScroll = function()
    SetScroll(0)
    SyncBar()
  end
  page:Hide()
  return page
end

-- SOP section 12 settings separator: drawn gold diamond, caps
-- landmark-gold name, thin rule running right.
local function SectionHead(parent, text, y)
  local d = parent:CreateTexture(nil, "ARTWORK")
  d:SetSize(7, 7)
  d:SetPoint("TOPLEFT", parent, "TOPLEFT", 19, y - 5)
  d:SetColorTexture(HOUSE_EDGE[1], HOUSE_EDGE[2], HOUSE_EDGE[3], 1)
  d:SetRotation(math.pi / 4)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 32, y)
  fs:SetText(text)
  fs:SetTextColor(1, 0.82, 0.35)
  local rule = parent:CreateTexture(nil, "ARTWORK")
  rule:SetSize(400, 1)
  rule:SetPoint("TOPLEFT", parent, "TOPLEFT", 124, y - 6)
  rule:SetColorTexture(HOUSE_EDGE[1], HOUSE_EDGE[2], HOUSE_EDGE[3],
    0.35)
end

function D.RefreshPanel()
  if minimapCheck then
    minimapCheck:SetChecked(D.DB().minimapShow ~= false)
  end
  if autoResetCheck then
    autoResetCheck:SetChecked(
      D.DB().autoResetInstance ~= false)
  end
  if petsCheck then
    petsCheck:SetChecked(D.DB().includePets == true)
  end
  if lockCheck then
    lockCheck:SetChecked(D.DB().locked == true)
  end
  if barCheck then
    barCheck:SetChecked(D.DB().showBar ~= false)
  end
  if snapCheck then
    snapCheck:SetChecked(D.DB().barSnap ~= false)
  end
  if barLockCheck then
    barLockCheck:SetChecked(D.DB().barLocked == true)
  end
  for kind, check in pairs(barDisplayChecks) do
    check:SetChecked(D.DB()[kind] ~= false)
  end
  if barScaleSlider then
    local pct = math.floor(D.ClampBarScale(D.DB().barScale)
      * 100 + 0.5)
    barScaleSlider._syncing = true
    barScaleSlider:SetValue(pct)
    barScaleSlider._syncing = false
    if barScaleValue then
      barScaleValue:SetText(pct .. "%")
    end
  end
  if roleBtn then
    roleBtn:SetText("Role: " .. D.DB().roleOverride)
  end
  for kind, check in pairs(plateChecks) do
    check:SetChecked(D.DB()[kind] ~= false)
  end
  local wins = D.DB().windows
  for i, check in ipairs(windowChecks) do
    if wins[i] then
      check:Show()
      windowLabels[i]:Show()
      check:SetChecked(wins[i].shown ~= false)
      local suffix = ""
      if wins[i].shown ~= false
        and (wins[i].hideOOC or wins[i].hideSolo) then
        suffix = " (auto-hide)"
      end
      windowLabels[i]:SetText(i .. ". "
        .. D.ModeLabel(wins[i].mode) .. suffix)
    else
      check:Hide()
      windowLabels[i]:Hide()
    end
  end
  if warnCheck then
    warnCheck:SetChecked(D.DB().warningSounds == true)
  end
  if warnGroupedCheck then
    warnGroupedCheck:SetChecked(
      D.DB().warningSoundsGroupedOnly ~= false)
  end
  if warnYellowBtn then
    warnYellowBtn:SetText("Yellow: "
      .. D.WarningSoundDef(D.DB().warningSoundYellow).label)
  end
  if warnRedBtn then
    warnRedBtn:SetText("Red: "
      .. D.WarningSoundDef(D.DB().warningSoundRed).label)
  end
  if warnDelayValue then
    warnDelayValue:SetText(
      D.ClampWarningSoundDelay(D.DB().warningSoundDelay)
      .. " sec")
  end
  if testCheck then
    testCheck:SetChecked(D.TestDisplayActive
      and D.TestDisplayActive() or false)
  end
  if scopeBtn then scopeBtn:SetText(ScopeLabel()) end
  if fontBtn then
    fontBtn:SetText("Font: "
      .. D.FontDef(ScopedLook().font).label)
  end
  if bgBtn then
    bgBtn:SetText("Background: "
      .. D.BackgroundDef(ScopedLook().background).label)
  end
  if barBtn then
    barBtn:SetText("Bar: "
      .. D.BarTextureDef(ScopedLook().barTexture).label)
  end
  if sizeValue then
    sizeValue:SetText(tostring(ScopedLook().fontSize))
  end
  if barHeightValue then
    barHeightValue:SetText(
      tostring(ScopedLook().barHeight))
  end
  if borderCheck then
    borderCheck:SetChecked(ScopedLook().border == true)
  end
  if opacitySlider then
    local pct = math.floor(D.ClampOpacity(D.DB().meterOpacity)
      * 100 + 0.5)
    opacitySlider._syncing = true
    opacitySlider:SetValue(pct)
    opacitySlider._syncing = false
    if opacityValue then
      opacityValue:SetText(pct .. "%")
    end
  end
end

local function BuildPanel()
  -- SOP sections 1 + 14: frame, backdrop, 560x450 floor.
  -- Height 664: Settings content ends with the Appearance
  -- note at panel offset -592 (two small lines to about
  -- -616); at 620 it collided with the SOP footer (bottom
  -- 14, top about 26 above the edge). 664 leaves the note
  -- about 48 above the bottom, clear of the footer
  -- (Thaxtin screenshot 2026-12-26, 0.4.7).
  panel = CreateFrame("Frame", "IDATAPanel", UIParent,
    "BackdropTemplate")
  panel:SetSize(560, 900)
  FitPanelToScreen(panel)
  -- Movable BEFORE saved-seat restore: CanonicalPanelSeat
  -- clears user-placed, which errors until movable.
    panel:SetMovable(true)
  panel:EnableMouse(true)
  panel:RegisterForDrag("LeftButton")
  panel:SetClampedToScreen(true)
  if panel.SetUserPlaced then panel:SetUserPlaced(false) end
  -- Saved seat wins; no saved seat is the SOP centre.
  -- Restore canonicalizes visually only (save=false):
  -- a temporary small screen must not overwrite the
  -- saved spot (panel audit).
  local db = D.NormalizePanelPoint(D.DB())
  if db.panelX and db.panelY then
    local scale = panel:GetScale() or 1
    if scale <= 0 then scale = 1 end
    panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
      db.panelX / scale, db.panelY / scale)
    CanonicalPanelSeat(panel, false)
  else
    panel:SetPoint("CENTER")
  end
  panel:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
  })
  panel:SetScript("OnDragStart", function(self)
    panelDragged = true
    PanelDragStart(self)
  end)
  panel:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    CanonicalPanelSeat(self, true)
    panelDragged = false
  end)
  -- Placement final word + display re-clamp (placement
  -- sweep): reload mid-drag or a resolution/UI-scale
  -- change must not strand or lose the seat. Only a
  -- dragged/saved seat saves -- a centre panel stays
  -- centre across screen changes.
  local pev = CreateFrame("Frame")
  pev:RegisterEvent("PLAYER_LOGOUT")
  pev:RegisterEvent("DISPLAY_SIZE_CHANGED")
  pev:RegisterEvent("UI_SCALE_CHANGED")
  pev:SetScript("OnEvent", function(_, event)
    local db = D.DB()
    if event == "PLAYER_LOGOUT" then
      -- Only a live drag saves at logout; a saved seat
      -- already stands, and re-saving the clamped
      -- visual seat would overwrite the original spot
      -- after a temporary small screen (panel audit).
      if panelDragged then
        CanonicalPanelSeat(panel, true)
        panelDragged = false
      end
    else
      FitPanelToScreen(panel)
      if db.panelX then
        CanonicalPanelSeat(panel, false)
      else
        panel:ClearAllPoints()
        panel:SetPoint("CENTER")
      end
    end
  end)
  if UISpecialFrames then
    UISpecialFrames[#UISpecialFrames + 1] = "IDATAPanel"
  end
  -- Closing the panel ends Test Display (0.4.15): sample
  -- rows never outlive the Settings visit that asked.
  panel:SetScript("OnHide", function()
    if D.TestDisplayActive and D.TestDisplayActive() then
      D.SetTestDisplay(false)
    end
  end)

  -- SOP section 2 inner sheet.
  local sheet = panel:CreateTexture(nil, "BACKGROUND")
  sheet:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -18)
  sheet:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -18, 18)
  sheet:SetColorTexture(0.04, 0.04, 0.05, 0.97)

  -- SOP section 3 watermark: ghosted IdealMark, family numbers.
  local watermark = panel:CreateTexture(nil, "ARTWORK")
  watermark:SetSize(300, 300)
  watermark:SetPoint("CENTER", panel, "CENTER", 0, -20)
  watermark:SetTexture("Interface\\AddOns\\"
    .. D.ADDON_FOLDER .. "\\IdealMark")
  watermark:SetVertexColor(1, 0.82, 0.35)
  watermark:SetAlpha(0.14)
  watermark:SetDrawLayer("ARTWORK", 7)

  -- SOP section 4 banner plate: three texcoord slices, height 52.
  local bannerPath = "Interface\\AddOns\\" .. D.ADDON_FOLDER
    .. "\\IdealBanner"
  local function BannerSlice(l, r)
    local t = panel:CreateTexture(nil, "ARTWORK")
    t:SetTexture(bannerPath)
    t:SetTexCoord(l, r, 0, 1)
    t:SetHeight(52)
    return t
  end
  local bLeft = BannerSlice(0, 0.125)
  bLeft:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -8)
  bLeft:SetWidth(104)
  local bRight = BannerSlice(0.875, 1)
  bRight:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -20, -8)
  bRight:SetWidth(104)
  local bCenter = BannerSlice(0.125, 0.875)
  bCenter:SetPoint("TOPLEFT", bLeft, "TOPRIGHT", 0, 0)
  bCenter:SetPoint("TOPRIGHT", bRight, "TOPLEFT", 0, 0)

  -- SOP section 5 title: Cinzel, full name + version, metallic
  -- gold, TOP (0,-17). Long name (43 chars): start at 15 --
  -- measured CinzelBold advance ~430 wide in the 560 panel,
  -- clear of the house X. Starting at 20 with a GetStringWidth
  -- step-down overflowed live (0.4.5 screenshot: version
  -- clipped at the right edge; the width read did not shrink
  -- it), so the size is set from measured font metrics, with
  -- the step-down kept only as a floor guard.
  local title = panel:CreateFontString(nil, "OVERLAY",
    "GameFontNormalLarge")
  title:SetPoint("TOP", panel, "TOP", 0, -17)
  title:SetText(D.FULL_NAME .. "  v" .. D.VERSION)
  title:SetTextColor(0.83, 0.69, 0.22)
  local size = 15
  -- pcall the font set (own Meter.lua SetFont shape):
  -- an unresolvable font asset must never error
  -- BuildPanel -- EnsurePanel would retry the same
  -- failing build on every click and no route (bar,
  -- minimap, Titan, slash) could open the panel
  -- (sim trace 2026-12-30: TogglePanel never reached
  -- Show, direct Show worked).
  local okFont = select(2, pcall(title.SetFont, title,
    "Interface\\AddOns\\" .. D.ADDON_FOLDER
    .. "\\CinzelBold.ttf", size, ""))
  if not okFont then
    title:SetFontObject("GameFontNormalLarge")
  else
    while size > 12 and title:GetStringWidth() > 500 do
      size = size - 1
      pcall(title.SetFont, title,
        "Interface\\AddOns\\" .. D.ADDON_FOLDER
        .. "\\CinzelBold.ttf", size, "")
    end
  end

  -- Functional subtitle (0.4.56, HQ ruling): pale gold
  -- small line under the title, inside the banner --
  -- IRS/IDLE shipped shape. Hook stays in About.
  local subtitle = panel:CreateFontString(nil, "OVERLAY",
    "GameFontNormalSmall")
  subtitle:SetPoint("TOP", title, "BOTTOM", 0, -2)
  subtitle:SetText(D.SUBTITLE)
  subtitle:SetTextColor(1, 0.87, 0.60)

  -- SOP section 6 house X, the only close.
  local close = HouseButton(panel, "X", 24, 24)
  close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -6)
  close.label:SetFontObject("GameFontNormalLarge")
  close:SetScript("OnClick", function() panel:Hide() end)

  MakeTab(panel, "Settings", 16, "settings")
  MakeTab(panel, "What's New", 126, "whatsnew")
  MakeTab(panel, "About", 236, "about")

  -- Settings page: minimap tick (only hide route, house rule),
  -- role override cycle, meter toggle. All wired.
  local settings = CreateFrame("Frame", nil, panel)
  settings:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -100)
  settings:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -8, 40)
  pages.settings = settings

  SectionHead(settings, "GENERAL", -4)
  minimapCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  minimapCheck:SetPoint("TOPLEFT", settings, "TOPLEFT", 24, -24)
  local mmLabel = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  mmLabel:SetPoint("LEFT", minimapCheck, "RIGHT", 4, 0)
  mmLabel:SetText("Show the minimap button")
  mmLabel:SetTextColor(0.92, 0.90, 0.84)
  minimapCheck:SetScript("OnClick", function(self)
    D.DB().minimapShow = self:GetChecked() and true or false
    if D.ApplyMinimapVisibility then D.ApplyMinimapVisibility() end
  end)
  -- Auto-Reset in Instance (0.4.44, Thaxtin 06:25 EST):
  -- Settings only, under General. Same saved field and
  -- default-on behaviour as the old Menu tick (0.4.11);
  -- RefreshPanel re-reads it, so the tick always shows
  -- the live choice.
  autoResetCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  autoResetCheck:SetPoint("TOPLEFT", settings, "TOPLEFT",
    24, -45)
  local arLabel = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  arLabel:SetPoint("LEFT", autoResetCheck, "RIGHT", 4, 0)
  arLabel:SetText("Auto-Reset in Instance")
  arLabel:SetTextColor(0.92, 0.90, 0.84)
  autoResetCheck:SetScript("OnClick", function(self)
    D.SetAutoResetInstance(
      self:GetChecked() and true or false)
  end)
  -- Settings mirrors (SOP section 17): Include Pets and
  -- Lock Windows also live in menus; panel carries them.
  petsCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  petsCheck:SetPoint("TOPLEFT", settings, "TOPLEFT", 250, -24)
  local petsLabel = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  petsLabel:SetPoint("LEFT", petsCheck, "RIGHT", 4, 0)
  petsLabel:SetText("Include Pets")
  petsLabel:SetTextColor(0.92, 0.90, 0.84)
  petsCheck:SetScript("OnClick", function(self)
    D.SetIncludePets(self:GetChecked() and true or false)
  end)
  lockCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  lockCheck:SetPoint("TOPLEFT", settings, "TOPLEFT", 250, -45)
  local lockLabel = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  lockLabel:SetPoint("LEFT", lockCheck, "RIGHT", 4, 0)
  lockLabel:SetText("Lock Windows")
  lockLabel:SetTextColor(0.92, 0.90, 0.84)
  lockCheck:SetScript("OnClick", function(self)
    D.SetLocked(self:GetChecked() and true or false)
  end)
  -- Show bar + Snap to other Ideal bars ticks and
  -- Bar scale (1.0.6, SOP section 28): panel faces of
  -- the mirror-menu ticks,
  -- one write path each (SetShowBar/SetBarSnap in Core,
  -- SetBarScale in Bar). Scale sizes the whole strip
  -- when snapped, the loose bar alone otherwise.
  barCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  barCheck:SetPoint("TOPLEFT", settings, "TOPLEFT", 24, -66)
  local barLabel = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  barLabel:SetPoint("LEFT", barCheck, "RIGHT", 4, 0)
  barLabel:SetText("Show bar")
  barLabel:SetTextColor(0.92, 0.90, 0.84)
  barCheck:SetScript("OnClick", function(self)
    D.SetShowBar(self:GetChecked() and true or false)
  end)
  snapCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  snapCheck:SetPoint("TOPLEFT", settings, "TOPLEFT", 116, -66)
  local snapLabel = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  snapLabel:SetPoint("LEFT", snapCheck, "RIGHT", 4, 0)
  snapLabel:SetText("Snap to other Ideal bars")
  snapLabel:SetTextColor(0.92, 0.90, 0.84)
  snapCheck:SetScript("OnClick", function(self)
    D.SetBarSnap(self:GetChecked() and true or false)
  end)
  -- GENERAL rows pitch 21 from -24 (Thaxtin screenshot
  -- 2026-12-30: Lock bar row at -94 overlapped the
  -- ROLE & PLATES head at -118; row now -87, 31 clear).
  -- Lock bar (SOP section 28 Option B): locked bar
  -- cannot be dragged or broken loose; panel face of
  -- the mirror-menu tick, one write path SetBarLocked.
  barLockCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  barLockCheck:SetPoint("TOPLEFT", settings, "TOPLEFT",
    24, -87)
  local barLockLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  barLockLabel:SetPoint("LEFT", barLockCheck, "RIGHT", 4, 0)
  barLockLabel:SetText("Lock bar")
  barLockLabel:SetTextColor(0.92, 0.90, 0.84)
  barLockCheck:SetScript("OnClick", function(self)
    D.SetBarLocked(self:GetChecked() and true or false)
  end)
  -- What-show ticks mirrored in Settings (SOP section
  -- 17/28 surface-settings mirror): Show Icon / Show
  -- Label Text / Show Colored Text sit beside Lock bar
  -- on the same row, same SetBarDisplay write path and
  -- ~= false checked reads as the right-click menus, so
  -- a hidden bar still leaves a way back. Copied: ITIME
  -- UI.lua Settings what-show check() entries.
  local barDisplayTicks = {
    { "barShowIcon", "Show Icon", 116 },
    { "barShowLabel", "Show Label Text", 216 },
    { "barShowColored", "Show Colored Text", 356 },
  }
  for _, def in ipairs(barDisplayTicks) do
    local kind, label, x = def[1], def[2], def[3]
    local check = CreateFrame("CheckButton", nil, settings,
      "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", settings, "TOPLEFT", x, -87)
    local fs = settings:CreateFontString(nil, "OVERLAY",
      "GameFontNormal")
    fs:SetPoint("LEFT", check, "RIGHT", 4, 0)
    fs:SetText(label)
    fs:SetTextColor(0.92, 0.90, 0.84)
    check:SetScript("OnClick", function(self)
      D.SetBarDisplay(kind,
        self:GetChecked() and true or false)
    end)
    barDisplayChecks[kind] = check
  end
  local barScaleLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  barScaleLabel:SetPoint("TOPLEFT", settings, "TOPLEFT",
    330, -76)
  barScaleLabel:SetText("Bar scale")
  barScaleLabel:SetTextColor(0.92, 0.90, 0.84)
  barScaleValue = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  barScaleValue:SetPoint("TOPLEFT", settings, "TOPLEFT",
    496, -76)
  barScaleValue:SetTextColor(1, 0.87, 0.60)
  barScaleSlider = CreateFrame("Slider", nil, settings,
    "BackdropTemplate")
  barScaleSlider:SetOrientation("HORIZONTAL")
  barScaleSlider:SetSize(88, 16)
  barScaleSlider:SetPoint("TOPLEFT", settings, "TOPLEFT",
    402, -74)
  HouseBackdrop(barScaleSlider, 0.10, 0.08, 0.06)
  barScaleSlider:SetMinMaxValues(60, 160)
  barScaleSlider:SetValueStep(5)
  barScaleSlider:SetObeyStepOnDrag(true)
  local barThumb = barScaleSlider:CreateTexture(nil, "OVERLAY")
  barThumb:SetTexture("Interface\\Buttons\\WHITE8X8")
  barThumb:SetVertexColor(0.85, 0.65, 0.25)
  barThumb:SetSize(12, 16)
  barScaleSlider:SetThumbTexture(barThumb)
  barScaleSlider:SetScript("OnValueChanged",
    function(self, value)
      if self._syncing then return end
      if D.SetBarScale then D.SetBarScale(value / 100) end
    end)
  -- Fail-safe RESET (0.4.24, Thaxtin): top right, clear
  -- of every routine control, red label so it never
  -- reads as one. Confirm popup before anything wipes.
  local resetBtn = HouseButton(settings, "RESET", 144, 24)
  resetBtn:SetPoint("TOPLEFT", settings, "TOPLEFT",
    384, -26)
  resetBtn.label:SetTextColor(1, 0.38, 0.32)
  resetBtn:SetScript("OnClick", ConfirmFactoryReset)
  local resetHelp = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormalSmall")
  resetHelp:SetPoint("TOPLEFT", settings, "TOPLEFT",
    384, -52)
  resetHelp:SetWidth(144)
  resetHelp:SetJustifyH("CENTER")
  resetHelp:SetTextColor(0.70, 0.64, 0.55)
  resetHelp:SetText("Fail-safe factory reset")

  SectionHead(settings, "ROLE & PLATES", -118)
  roleBtn = HouseButton(settings, "", 160, 24)
  roleBtn:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -136)
  roleBtn:SetScript("OnClick", function()
    D.SetRoleOverride(
      D.NextRoleOverride(D.DB().roleOverride))
  end)
  -- Plate ticks mirrored from the window Menu Plates
  -- section (Thaxtin 2026-12-28): a player using no
  -- info windows must still reach every plate option
  -- from Settings. Same labels, same saved fields,
  -- same SetPlateOption write path as the Menu.
  local plateTicks = {
    { "plateEmblem", "Crossed Swords Emblem", 204, -132 },
    { "plateHolder", "Holder Name", 392, -132 },
    { "platePct", "Threat %", 204, -156 },
  }
  for _, def in ipairs(plateTicks) do
    local kind, label, x, y = def[1], def[2], def[3], def[4]
    local check = CreateFrame("CheckButton", nil, settings,
      "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", settings, "TOPLEFT", x, y)
    local fs = settings:CreateFontString(nil, "OVERLAY",
      "GameFontNormal")
    fs:SetPoint("LEFT", check, "RIGHT", 4, 0)
    fs:SetText(label)
    fs:SetTextColor(0.92, 0.90, 0.84)
    check:SetScript("OnClick", function(self)
      D.SetPlateOption(kind, self:GetChecked())
    end)
    plateChecks[kind] = check
  end
  local roleHelp = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  roleHelp:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -186)
  roleHelp:SetWidth(484)
  roleHelp:SetJustifyH("LEFT")
  roleHelp:SetTextColor(0.92, 0.90, 0.84)
  roleHelp:SetText("Auto checks your assigned group role "
    .. "first. Solo, Defensive Stance, Bear and Dire Bear "
    .. "read Tank; Cat and other forms read DPS. Tank "
    .. "swords are opposite: green holding (solo 100% is "
    .. "green), yellow losing, red lost, blue another "
    .. "tank/pet. DPS/healer: no swords safe, yellow "
    .. "closing, red mob on you.")

  SectionHead(settings, "METER", -260)
  -- One tick per window, up to thirteen in four columns: the
  -- John Proof way back for a hidden window. Mode named so
  -- the ticks read true; unused ticks hide (RefreshPanel).
  for i = 1, D.MAX_WINDOWS do
    local col = (i - 1) % 4
    local row = math.floor((i - 1) / 4)
    local check = CreateFrame("CheckButton", nil, settings,
      "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", settings, "TOPLEFT",
      24 + col * 126, -278 - row * 20)
    local label = settings:CreateFontString(nil, "OVERLAY",
      "GameFontNormal")
    label:SetPoint("LEFT", check, "RIGHT", 4, 0)
    label:SetTextColor(0.92, 0.90, 0.84)
    label:SetWidth(84)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(i .. ".")
    check:SetScript("OnClick", function(self)
      if D.SetMeterWindowShown then
        D.SetMeterWindowShown(i,
          self:GetChecked() and true or false)
      end
    end)
    windowChecks[i] = check
    windowLabels[i] = label
  end
  local opacityLabel = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  opacityLabel:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -354)
  opacityLabel:SetTextColor(0.92, 0.90, 0.84)
  opacityLabel:SetText("Meter background opacity")
  opacityValue = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  opacityValue:SetPoint("LEFT", opacityLabel, "RIGHT", 8, 0)
  opacityValue:SetTextColor(1, 0.87, 0.60)
  opacitySlider = CreateFrame("Slider", nil, settings,
    "BackdropTemplate")
  opacitySlider:SetOrientation("HORIZONTAL")
  opacitySlider:SetSize(220, 16)
  opacitySlider:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -374)
  HouseBackdrop(opacitySlider, 0.10, 0.08, 0.06)
  opacitySlider:SetMinMaxValues(0, 100)
  opacitySlider:SetValueStep(5)
  opacitySlider:SetObeyStepOnDrag(true)
  local thumb = opacitySlider:CreateTexture(nil, "OVERLAY")
  thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
  thumb:SetVertexColor(0.85, 0.65, 0.25)
  thumb:SetSize(12, 16)
  opacitySlider:SetThumbTexture(thumb)
  -- Auto-hide recovery (0.4.14), same action as the
  -- minimap/Titan right-click entry. Beside the opacity
  -- slider: the tick columns above run full width.
  local showAllBtn = HouseButton(settings,
    "Show All Windows", 144, 24)
  showAllBtn:SetPoint("TOPLEFT", settings, "TOPLEFT",
    384, -366)
  showAllBtn:SetScript("OnClick", function()
    if D.ShowAllWindows then D.ShowAllWindows() end
  end)
  -- Settings mirror of the right-click Default Window
  -- Size action (all windows), SOP section 17.
  local defaultSizeBtn = HouseButton(settings,
    "Default Window Size", 144, 24)
  defaultSizeBtn:SetPoint("TOPLEFT", settings, "TOPLEFT",
    384, -394)
  defaultSizeBtn:SetScript("OnClick", function()
    if D.DefaultAllMeterWindowSizes then
      D.DefaultAllMeterWindowSizes()
    end
  end)
  opacitySlider:SetScript("OnValueChanged", function(self, value)
    if self._syncing then return end
    D.DB().meterOpacity = D.ClampOpacity(value / 100)
    if opacityValue then
      opacityValue:SetText(math.floor(value + 0.5) .. "%")
    end
    if D.ApplyMeterOpacity then D.ApplyMeterOpacity() end
  end)
  local opacityHelp = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormalSmall")
  opacityHelp:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -394)
  opacityHelp:SetWidth(340)
  opacityHelp:SetJustifyH("LEFT")
  opacityHelp:SetTextColor(0.70, 0.64, 0.55)
  opacityHelp:SetText("0% is fully transparent. Functional "
    .. "ticks live in each window's Menu; appearance below.")
  SectionHead(settings, "APPEARANCE", -422)
  scopeBtn = HouseButton(settings, "", 280, 24)
  scopeBtn:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -446)
  scopeBtn:SetScript("OnClick", function(self)
    if D.HideHoverTooltips then D.HideHoverTooltips() end
    -- Dropdown: All Windows, then each window by mode.
    local menu = _G.IDATAAppearanceScopeMenu
    if not menu then
      menu = CreateFrame("Frame",
        "IDATAAppearanceScopeMenu", UIParent,
        "UIDropDownMenuTemplate")
    end
    UIDropDownMenu_Initialize(menu, function(_, level)
      if level ~= 1 then return end
      local function Add(label, scope)
        local info = UIDropDownMenu_CreateInfo()
        info.text = "|cffebe6d6" .. label .. "|r"
        info.checked = appearanceScope == scope
        info.isNotRadio = true
        info.func = function()
          appearanceScope = scope
          D.RefreshPanel()
        end
        UIDropDownMenu_AddButton(info, level)
      end
      Add("All Windows", "all")
      for i, win in ipairs(D.DB().windows) do
        Add("Window " .. i .. " ("
          .. D.ModeLabel(win.mode) .. ")", i)
      end
    end, "MENU")
    ToggleDropDownMenu(1, nil, menu, self, 0, 0)
    if D.WatchDropDownMenu then
      D.WatchDropDownMenu(self)
    end
  end)
  local function CycleBtn(y, getKey, list, applyKey)
    local btn = HouseButton(settings, "", 220, 24)
    btn:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, y)
    btn:SetScript("OnClick", function()
      local nextKey = D.NextInCatalogue(list,
        ScopedLook()[applyKey])
      D.SetAppearance(D.DB(), appearanceScope,
        applyKey, nextKey)
      if D.ApplyAppearance then D.ApplyAppearance() end
      D.RefreshPanel()
    end)
    return btn
  end
  -- Test Display (0.4.15): ONE tick box (Thaxtin), beside
  -- the Apply-to dropdown it serves. Sample rows in all
  -- windows; untick or close panel for live data.
  testCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  testCheck:SetPoint("TOPLEFT", settings, "TOPLEFT",
    336, -442)
  local testLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  testLabel:SetPoint("LEFT", testCheck, "RIGHT", 4, 0)
  testLabel:SetText("Test Display")
  testLabel:SetTextColor(0.92, 0.90, 0.84)
  testCheck:SetScript("OnClick", function(self)
    if D.SetTestDisplay then
      D.SetTestDisplay(self:GetChecked() and true or false)
    end
  end)
  fontBtn = CycleBtn(-478, nil, D.FONTS, "font")
  bgBtn = CycleBtn(-508, nil, D.BACKGROUNDS, "background")
  barBtn = CycleBtn(-538, nil, D.BAR_TEXTURES, "barTexture")
  local sizeLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  sizeLabel:SetPoint("TOPLEFT", settings, "TOPLEFT",
    268, -478)
  sizeLabel:SetText("Font size")
  sizeLabel:SetTextColor(0.92, 0.90, 0.84)
  local minus = HouseButton(settings, "-", 28, 24)
  minus:SetPoint("TOPLEFT", settings, "TOPLEFT", 268, -498)
  sizeValue = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  sizeValue:SetPoint("LEFT", minus, "RIGHT", 10, 0)
  sizeValue:SetTextColor(1, 0.87, 0.60)
  local plus = HouseButton(settings, "+", 28, 24)
  plus:SetPoint("LEFT", sizeValue, "RIGHT", 10, 0)
  local function StepSize(delta)
    D.SetAppearance(D.DB(), appearanceScope, "fontSize",
      D.ClampFontSize(ScopedLook().fontSize + delta))
    if D.ApplyAppearance then D.ApplyAppearance() end
    D.RefreshPanel()
  end
  minus:SetScript("OnClick", function() StepSize(-1) end)
  plus:SetScript("OnClick", function() StepSize(1) end)
  -- Bar height stepper (0.4.21), same Apply-to scope as
  -- font size: All Windows writes everywhere and clears
  -- per-window choices; one window's choice wins.
  local barHeightLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  barHeightLabel:SetPoint("TOPLEFT", settings, "TOPLEFT",
    268, -526)
  barHeightLabel:SetText("Bar height")
  barHeightLabel:SetTextColor(0.92, 0.90, 0.84)
  local barMinus = HouseButton(settings, "-", 28, 24)
  barMinus:SetPoint("TOPLEFT", settings, "TOPLEFT",
    268, -546)
  barHeightValue = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  barHeightValue:SetPoint("LEFT", barMinus, "RIGHT", 10, 0)
  barHeightValue:SetTextColor(1, 0.87, 0.60)
  local barPlus = HouseButton(settings, "+", 28, 24)
  barPlus:SetPoint("LEFT", barHeightValue, "RIGHT", 10, 0)
  local function StepBarHeight(delta)
    D.SetAppearance(D.DB(), appearanceScope, "barHeight",
      D.ClampBarHeight(ScopedLook().barHeight + delta))
    if D.ApplyAppearance then D.ApplyAppearance() end
    D.RefreshPanel()
  end
  barMinus:SetScript("OnClick",
    function() StepBarHeight(-1) end)
  barPlus:SetScript("OnClick",
    function() StepBarHeight(1) end)
  -- Border tick (1.0.2, Thaxtin 2026-12-27): black
  -- meter border off by default; tick restores it.
  -- Same Apply-to scope as every Appearance setting.
  borderCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  borderCheck:SetPoint("TOPLEFT", settings, "TOPLEFT",
    400, -542)
  local borderLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  borderLabel:SetPoint("LEFT", borderCheck, "RIGHT", 4, 0)
  borderLabel:SetText("Border")
  borderLabel:SetTextColor(0.92, 0.90, 0.84)
  borderCheck:SetScript("OnClick", function(self)
    D.SetAppearance(D.DB(), appearanceScope, "border",
      self:GetChecked() and true or false)
    if D.ApplyAppearance then D.ApplyAppearance() end
    D.RefreshPanel()
  end)
  local appHelp = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormalSmall")
  appHelp:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -578)
  appHelp:SetWidth(484)
  appHelp:SetJustifyH("LEFT")
  appHelp:SetTextColor(0.70, 0.64, 0.55)
  appHelp:SetText("A window's own choice wins over All "
    .. "Windows. Choosing All Windows and changing a "
    .. "setting applies it everywhere and clears the "
    .. "per-window choices for that setting.")
  -- Warning Sounds (0.4.38; pickers Settings-only
  -- 0.4.50): enable ticks here mirror the minimap/Titan
  -- right-click menu (1.0.4, Thaxtin); each colour's
  -- dropdown + Preview stays here, out of the window
  -- Menu. Choosing or previewing never enables by
  -- itself; the tick does.
  SectionHead(settings, "WARNING SOUNDS", -622)
  -- Master tick below the section rule (1.0.3,
  -- Thaxtin screenshot: it sat on the gold line),
  -- grouped-only tick indented under it.
  warnCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  warnCheck:SetPoint("TOPLEFT", settings, "TOPLEFT",
    360, -634)
  local warnLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  warnLabel:SetPoint("LEFT", warnCheck, "RIGHT", 4, 0)
  warnLabel:SetText("Warning Sounds")
  warnLabel:SetTextColor(0.92, 0.90, 0.84)
  warnCheck:SetScript("OnClick", function(self)
    D.SetWarningSounds(self:GetChecked())
  end)
  warnGroupedCheck = CreateFrame("CheckButton", nil,
    settings, "UICheckButtonTemplate")
  warnGroupedCheck:SetPoint("TOPLEFT", settings,
    "TOPLEFT", 384, -658)
  local warnGroupedLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  warnGroupedLabel:SetPoint("LEFT", warnGroupedCheck,
    "RIGHT", 4, 0)
  warnGroupedLabel:SetText("Only while grouped")
  warnGroupedLabel:SetTextColor(0.92, 0.90, 0.84)
  warnGroupedCheck:SetScript("OnClick", function(self)
    D.SetWarningSoundsGroupedOnly(self:GetChecked())
  end)
  local function SoundBtn(y, label, field)
    local btn = HouseButton(settings, "", 220, 24)
    btn:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, y)
    btn:SetScript("OnClick", function(self)
      if D.HideHoverTooltips then D.HideHoverTooltips() end
      local menu = _G.IDATAWarningSoundMenu
      if not menu then
        menu = CreateFrame("Frame",
          "IDATAWarningSoundMenu", UIParent,
          "UIDropDownMenuTemplate")
      end
      UIDropDownMenu_Initialize(menu, function(_, level)
        if level ~= 1 then return end
        for _, def in ipairs(D.WARNING_SOUNDS) do
          local info = UIDropDownMenu_CreateInfo()
          info.text = "|cffebe6d6" .. def.label .. "|r"
          info.checked = D.DB()[field] == def.key
          info.isNotRadio = true
          info.func = function()
            D.DB()[field] = def.key
            D.RefreshPanel()
            if D.PlayWarningSound then
              D.PlayWarningSound(def.key)
            end
          end
          UIDropDownMenu_AddButton(info, level)
        end
      end, "MENU")
      ToggleDropDownMenu(1, nil, menu, self, 0, 0)
    if D.WatchDropDownMenu then
      D.WatchDropDownMenu(self)
    end
    end)
    local preview = HouseButton(settings, "Preview", 90, 24)
    preview:SetPoint("TOPLEFT", settings, "TOPLEFT", 258, y)
    preview:SetScript("OnClick", function()
      if D.PlayWarningSound then
        D.PlayWarningSound(D.DB()[field])
      end
    end)
    return btn
  end
  warnYellowBtn = SoundBtn(-682, "Yellow",
    "warningSoundYellow")
  warnRedBtn = SoundBtn(-712, "Red", "warningSoundRed")
  -- Sound delay stepper (0.4.54, Thaxtin 07:13 EST):
  -- shared quiet period in seconds, default 5, 0-15,
  -- in the clear space right of the Preview buttons so
  -- the section (and panel height) does not grow.
  local warnDelayLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  warnDelayLabel:SetPoint("TOPLEFT", settings, "TOPLEFT",
    366, -682)
  warnDelayLabel:SetText("Sound delay")
  warnDelayLabel:SetTextColor(0.92, 0.90, 0.84)
  local warnDelayMinus = HouseButton(settings, "-", 28, 24)
  warnDelayMinus:SetPoint("TOPLEFT", settings, "TOPLEFT",
    366, -706)
  warnDelayValue = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  warnDelayValue:SetPoint("LEFT", warnDelayMinus, "RIGHT",
    8, 0)
  warnDelayValue:SetTextColor(1, 0.87, 0.60)
  local warnDelayPlus = HouseButton(settings, "+", 28, 24)
  warnDelayPlus:SetPoint("LEFT", warnDelayValue, "RIGHT",
    8, 0)
  local function StepWarningSoundDelay(delta)
    local db = D.DB()
    db.warningSoundDelay = D.ClampWarningSoundDelay(
      D.ClampWarningSoundDelay(db.warningSoundDelay)
      + delta)
    D.RefreshPanel()
  end
  warnDelayMinus:SetScript("OnClick",
    function() StepWarningSoundDelay(-1) end)
  warnDelayPlus:SetScript("OnClick",
    function() StepWarningSoundDelay(1) end)
  local warnHelp = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormalSmall")
  warnHelp:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -744)
  warnHelp:SetWidth(484)
  warnHelp:SetJustifyH("LEFT")
  warnHelp:SetTextColor(0.70, 0.64, 0.55)
  warnHelp:SetText("Off by default. Tick Warning Sounds "
    .. "above: yellow as you close on the tank, red "
    .. "once a mob is on you (tank: yellow losing it, "
    .. "red lost). Only while grouped is on by "
    .. "default, so solo stays quiet. Sound delay "
    .. "quiets both bells.")

  -- What's New (SOP section 11): version landmark gold, body
  -- cream, last five.
  local wn = TextPage(panel)
  pages.whatsnew = wn
  do
    local parts = {}
    for i, entry in ipairs(WHATS_NEW) do
      if i > 5 then break end
      if type(entry) == "table" then
        parts[#parts + 1] = "|cffffd200" .. entry[1]
          .. "|r\n" .. entry[2]
      else
        parts[#parts + 1] = entry
      end
    end
    local fs = wn.child:CreateFontString(nil, "OVERLAY",
      "GameFontNormal")
    fs:SetPoint("TOPLEFT", 0, 0)
    fs:SetWidth(484)
    fs:SetJustifyH("LEFT")
    fs:SetTextColor(0.92, 0.90, 0.84)
    fs:SetText(table.concat(parts, "\n\n"))
    local h = 300
    local ok, gh = pcall(function() return fs:GetStringHeight() end)
    if ok and type(gh) == "number" and gh > 0 then h = gh + 6 end
    wn.child:SetSize(484, h)
  end

  -- About (SOP section 9 published shape): heading,
  -- settled one-liner directly under the title, author, open
  -- line, own CurseForge pointer + gold-box address,
  -- licence, family list (published only, canonical
  -- lines from the SOP), What's New pointer.
  local about = TextPage(panel)
  pages.about = about
  do
    local child = about.child
    local y = 0
    local function Block(text, font, r, g, b)
      local fs = child:CreateFontString(nil, "OVERLAY",
        font or "GameFontNormal")
      fs:SetPoint("TOPLEFT", 0, -y)
      fs:SetWidth(484)
      fs:SetJustifyH("LEFT")
      fs:SetTextColor(r or 0.92, g or 0.90, b or 0.84)
      fs:SetText(text)
      local h = 12
      local ok, gh = pcall(function()
        return fs:GetStringHeight()
      end)
      if ok and type(gh) == "number" and gh > 0 then h = gh end
      y = y + h + 14
      return fs
    end
    -- Gold-box link field (SOP section 9): gold border,
    -- click selects for Ctrl+C, typing locked (any edit
    -- reverts to the address).
    local function CopyBlock(address)
      local eb = CreateFrame("EditBox", nil, child,
        "BackdropTemplate")
      eb:SetPoint("TOPLEFT", 0, -y)
      eb:SetSize(484, 20)
      HouseBackdrop(eb, 0.04, 0.04, 0.05)
      eb:SetFontObject("GameFontNormal")
      eb:SetTextColor(1, 0.87, 0.60)
      eb:SetTextInsets(6, 6, 0, 0)
      eb:SetAutoFocus(false)
      eb:SetText(address)
      eb:SetCursorPosition(0)
      eb:SetScript("OnEditFocusGained", function(self)
        self:HighlightText()
      end)
      -- Mouse-up re-highlight (SOP section 9, live-proven
      -- IGOLD 1.1.2-T): focus alone can be undone by
      -- mouse-up cursor placement collapsing selection
      -- before Ctrl+C.
      eb:SetScript("OnMouseUp", function(self)
        self:HighlightText()
      end)
      eb:SetScript("OnTextChanged", function(self)
        if self:GetText() ~= address then
          self:SetText(address)
          self:HighlightText()
        end
      end)
      eb:SetScript("OnEditFocusLost", function(self)
        self:SetText(address)
        self:HighlightText(0, 0)
      end)
      eb:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
      end)
      eb:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
      end)
      y = y + 20 + 14
      return eb
    end
    Block("|cffffd200" .. D.FULL_NAME .. " v"
      .. D.VERSION .. "|r", "GameFontNormalLarge")
    Block(D.HOOK)
    Block("Thaxtin, author of the Ideal addons")
    Block("Open with /idata, the minimap swords button, "
      .. "or the Titan Panel readout.")
    Block("For full instructions, questions, or to "
      .. "report a problem, see this addon's page on "
      .. "CurseForge:")
    CopyBlock("https://www.curseforge.com/wow/addons/"
      .. "ideal-detailed-analysis-threat-analyzer-idata")
    Block("MIT License — Copyright (c) 2026 Thaxtin")
    Block("|cffffd200Other Ideal addons:|r")
    CopyBlock("https://www.curseforge.com/members/IdealThaxtin")
    Block("|cffffd200Ideal Reminder System (IRS)|r — Buff, "
      .. "weapon-enchant and item reminders for WoW Forever. Auto "
      .. "class presets, party Soulstone tracking, and "
      .. "click-to-add custom reminders — no IDs to type.")
    Block("|cffffd200Ideal Dungeon Level Explorer (IDLE)|r — "
      .. "dungeon timing at a glance: the level you can pick up "
      .. "ALL of a dungeon's quests, and the level you can "
      .. "realistically complete them all. Opens from its minimap "
      .. "button (the Dungeon Finder eye).")
    Block("|cffffd200Ideal Monster Observation Bank (IMOB)|r — "
      .. "Quietly learns the truth about WoW Forever mobs — what "
      .. "they cast, what they drop, and whether they run — from "
      .. "real fights, and banks it for your tooltips.")
    Block("|cffffd200Ideal Talent Comparison Helper (ITCH)|r — "
      .. "Shows you, in plain English, exactly what a talent or "
      .. "Legacy build does — every effect, with real numbers — "
      .. "and compares two builds side by side so you can see "
      .. "what you would gain and what you would lose.")
    Block("|cffffd200Ideal Gold Overview, Live Display "
      .. "(IGOLD)|r — Goblin-grade accounting. Today's net, "
      .. "yesterday, this week and this month, every character's "
      .. "balance and the all-characters total.")
    Block("|cffffd200Ideal One-Click Purveyor, Evaluator & Net "
      .. "(IOPEN)|r — Shows whether the profession items in your "
      .. "bags are worth more disenchanted or sold — labelled "
      .. "prices on every bag tooltip, and one click to process "
      .. "them.")
    Block("|cffffd200Ideal Echoed Chat History, On Return "
      .. "(IECHO)|r — Restores your chat history in the "
      .. "chat window after a reload or relog — in colour, "
      .. "with a gold divider marking where restored lines "
      .. "end and live chat begins.")
    Block("What changed in each build: see the What's New tab.")
    child:SetSize(484, y + 6)
  end

  -- SOP section 12 footer, final form, bottom centre.
  local foot = panel:CreateFontString(nil, "OVERLAY",
    "GameFontNormalSmall")
  foot:SetPoint("BOTTOM", panel, "BOTTOM", 0, 14)
  foot:SetWidth(524)
  foot:SetJustifyH("CENTER")
  foot:SetText("An Ideal addon by Thaxtin — " .. D.FULL_NAME
    .. " (/idata)")
  foot:SetTextColor(0.62, 0.53, 0.36)

  D.RefreshPanel()
  ShowPage("settings")
  panel:Hide()
end

-- Open (never toggle shut) the panel on Settings
-- (0.4.41): the window Menu's Settings entry lands here,
-- even if the panel was already up on another tab.
-- Build-failure reset (gone-after-reload): a
-- BuildPanel error left `panel` set and half-built;
-- every later toggle showed/hid the partial panel and
-- never rebuilt. On failure, drop the partial frame
-- so the next open builds fresh.
local function EnsurePanel()
  if panel then return true end
  local ok, err = pcall(BuildPanel)
  if not ok then
    if panel then panel:Hide() end
    panel = nil
    -- Never swallow: a silent BuildPanel failure made
    -- every left-click route dead with no error to
    -- report (Thaxtin live 2026-12-30, sim-traced).
    -- Reset above so the next open rebuilds fresh,
    -- then surface the error like IDLE TogglePanel
    -- (no pcall there at all).
    error(err, 0)
  end
  return true
end
function D.OpenSettings()
  if not EnsurePanel() then return end
  FitPanelToScreen(panel)
  if D.DB().panelX then
    CanonicalPanelSeat(panel, false)
  end
  D.RefreshPanel()
  panel:Show()
  if panel.Raise then panel:Raise() end
  ShowPage("settings")
end

-- Factory RESET re-seats the panel centre in-session
-- (placement sweep 2026-12-30): the wipe cleared
-- panelX/panelY but the built panel stayed at its
-- custom spot and the next drag re-saved it, quietly
-- un-resetting the seat until reload. Copied: panel
-- build no-saved-point centre branch.
function D.ResetPanelSeatAfterFactoryReset()
  panelDragged = false
  if not panel then return end
  FitPanelToScreen(panel)
  panel:ClearAllPoints()
  panel:SetPoint("CENTER")
  if panel.SetUserPlaced then panel:SetUserPlaced(false) end
end

function D.TogglePanel()
  if not EnsurePanel() then return end
  if panel:IsShown() then
    panel:Hide()
  else
    FitPanelToScreen(panel)
    if D.DB().panelX then
      CanonicalPanelSeat(panel, false)
    end
    D.RefreshPanel()
    panel:Show()
    if panel.Raise then panel:Raise() end
    ShowPage("settings")
  end
end
