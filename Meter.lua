-- Ideal Detailed Analysis & Threat Analyzer (IDATA) meter leg:
-- duplicate windows up to thirteen (0.3.1; fresh install one),
-- transparent and resizable (0.1.3, Thaxtin), every
-- mode Blizzard offers plus Threat (0.1.2), Current / Overall
-- sessions per window. Blizzard modes from C_DamageMeter (server
-- numbers, blind sinks in combat, API order kept, enum
-- feature-detected); threat from UnitDetailedThreatSituation over
-- group+pet x target with status-word fallback when values go
-- secret. No libraries, no breakdowns, no third window.

local D = IDATA
local windows = {} -- window objects, parallel to db.windows
local BuildWindow, ScreenSize -- forward declarations
-- RenderAll/PositionWindows are called by handlers defined
-- above their bodies; without these declarations those calls
-- resolve to nil globals (0.4.5 live: Crossed Swords tick
-- errored in D.ApplyAppearance, menu stuck open).
local RenderAll, PositionWindows, Layout
local frameSerial = 0 -- unique frame names across remove/add
local modeMenu, menuBtns, menuOwner, menuCatcher
local dirty = true
-- Show All Windows recovery (0.4.14): session-only override
-- of Hide Out of Combat / Hide When Solo. Cleared when the
-- combat/group state actually changes (ticks re-apply) or
-- when Show Meters is toggled. Never saved.
local showAllOverride = false
-- Test Display (0.4.15): session-only sample rows in every
-- window for appearance judging. Never saved; closing the
-- panel or unticking returns live data. While on, real
-- session/threat data is not read for display and Reset
-- is a no-op, so sample judging can never wipe a run.
local testDisplay = false
local lastVisibilityCombat, lastVisibilityGroup = nil, nil
-- Death identity cache (0.2.8): session-only, cleared on
-- Reset; see Logic.lua CountRows.
local deathCache = D.NewDeathCache()

-- One hide path for the mode menu: menu + outside-click
-- catcher always go together, owner cleared.
local function HideModeMenu()
  if modeMenu then modeMenu:Hide() end
  if menuCatcher then menuCatcher:Hide() end
  menuOwner = nil
end

-- Persistence belt (0.1.4): handlers capture a window's state
-- table at build time. Core.DB() now migrates once and
-- Logic.MigrateWindows preserves table identity, so captures
-- stay live — but every write below ALSO goes through the
-- fresh D.DB().windows[index] and re-points win.state at it,
-- so no orphan write path can survive a future migration
-- change. Panel.lua writes only through fresh D.DB() fields
-- and SetMeterWindowShown (audited, no captured state there).
local function FreshState(index)
  return D.DB().windows[index]
end
local function RefreshState(win)
  win.state = FreshState(win.index)
  return win.state
end

local function ClassColour(token)
  if D.Readable(token) and RAID_CLASS_COLORS
    and RAID_CLASS_COLORS[token] then
    local c = RAID_CLASS_COLORS[token]
    return c.r, c.g, c.b
  end
  return 0.85, 0.85, 0.85
end

-- Row geometry at the window's bar height (0.4.21):
-- height is the Appearance choice (12-24, default peer
-- 16), pitch height + 1, inset 3, first bar directly
-- under the 18px header. Right inset grows past the
-- scrollbar while it is shown (win.rowExtra).
local function LayoutRow(win, row, index)
  local barHeight = D.ClampBarHeight(win.barHeight)
  local y = -D.METER_HEADER_H
    - (index - 1) * D.MeterRowPitch(barHeight)
  row.frame:SetHeight(barHeight)
  -- Row text is one line tall, always (0.4.33): long names
  -- truncate inside the bar instead of wrapping over the
  -- rows below (Thaxtin dungeon DPS window).
  row.name:SetHeight(barHeight)
  row.value:SetHeight(barHeight)
  row.frame:SetPoint("TOPLEFT", win.frame, "TOPLEFT",
    D.METER_ROW_INSET, y)
  row.frame:SetPoint("TOPRIGHT", win.frame, "TOPRIGHT",
    -D.METER_ROW_INSET - (win.rowExtra or 0), y)
end

local function MakeRow(parent, index, win)
  local row = CreateFrame("Frame", nil, parent)
  local barHeight = D.ClampBarHeight(win and win.barHeight)
  row:SetHeight(barHeight)
  local y = -D.METER_HEADER_H
    - (index - 1) * D.MeterRowPitch(barHeight)
  row:SetPoint("TOPLEFT", parent, "TOPLEFT",
    D.METER_ROW_INSET, y)
  row:SetPoint("TOPRIGHT", parent, "TOPRIGHT",
    -D.METER_ROW_INSET - (win and win.rowExtra or 0), y)
  row:EnableMouse(false) -- bars never eat the header drag
  local bar = CreateFrame("StatusBar", nil, row)
  bar:EnableMouse(false)
  bar:SetAllPoints(row)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  bar:SetMinMaxValues(0, 100)
  bar:SetValue(0)
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(bar)
  -- Track keeps enough backing to read bars over a transparent
  -- window; the bar fill itself stays opaque.
  bg:SetColorTexture(0.15, 0.15, 0.15, 0.6)
  -- Peer row text (0.2.0): small font like ForeverMeter's bars,
  -- white with OUTLINE + hard shadow so it reads over any class
  -- colour and over a transparent window on bright ground.
  -- Peer row structure (0.1.6): rank+name left, value right
  -- column, name RIGHT anchored to value LEFT - gap so the
  -- name truncates and never overlaps the value (ForeverMeter
  -- MakeBar shape; EllesmereUI pos/label/amount columns).
  -- OUTLINE row text, shadow kept (both peers).
  local value = bar:CreateFontString(nil, "OVERLAY",
    "GameFontNormalSmall")
  value:SetPoint("RIGHT", bar, "RIGHT", -3, 0)
  value:SetJustifyH("RIGHT")
  value:SetJustifyV("MIDDLE")
  value:SetTextColor(1, 1, 1)
  value:SetShadowOffset(1, -1)
  value:SetShadowColor(0, 0, 0, 1)
  -- Class icon (0.4.0, peer mechanism): Blizzard class
  -- sheet + CLASS_ICON_TCOORDS, pet fileID for pet rows.
  local icon = bar:CreateTexture(nil, "OVERLAY")
  local iconSize = D.MeterIconSize(barHeight)
  icon:SetSize(iconSize, iconSize)
  icon:SetPoint("LEFT", bar, "LEFT", 3, 0)
  icon:Hide()
  local name = bar:CreateFontString(nil, "OVERLAY",
    "GameFontNormalSmall")
  name:SetPoint("LEFT", bar, "LEFT",
    (win and win.classIcons) and (iconSize + 6) or 5, 0)
  name:SetPoint("RIGHT", value, "LEFT", -D.METER_NAME_VALUE_GAP, 0)
  name:SetJustifyH("LEFT")
  name:SetJustifyV("MIDDLE")
  -- Single line, no wrap (0.4.33): the LEFT/RIGHT anchors
  -- already bound the name short of the value column, but
  -- FontStrings wrap by default, so a long name folded to
  -- a second line and overflowed its bar. Word wrap off +
  -- one max line truncates with an ellipsis instead; the
  -- value column stays clear in every mode.
  name:SetWordWrap(false)
  if name.SetMaxLines then
    pcall(name.SetMaxLines, name, 1)
  end
  name:SetHeight(barHeight)
  value:SetWordWrap(false)
  if value.SetMaxLines then
    pcall(value.SetMaxLines, value, 1)
  end
  value:SetHeight(barHeight)
  name:SetShadowOffset(1, -1)
  name:SetShadowColor(0, 0, 0, 1)
  for _, fs in ipairs({ name, value }) do
    local font, size = fs:GetFont()
    if font and size then
      pcall(fs.SetFont, fs, font, size, "OUTLINE")
    end
  end
  -- Own-row marker: thin gold edge down the left of the row
  -- (plus gold name text). Never a full gold fill under text
  -- (0.1.5: gold bar + gold text was unreadable).
  local edge = bar:CreateTexture(nil, "OVERLAY")
  edge:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
  edge:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
  edge:SetWidth(3)
  edge:SetColorTexture(1, 0.85, 0.25, 1)
  edge:Hide()
  row:Hide()
  return { frame = row, bar = bar, name = name, value = value,
    edge = edge, icon = icon }
end

-- One row's Appearance look: bar texture, font/size,
-- icon size and name offset all scale with bar height
-- (0.4.21). New pooled rows get it at creation, so a
-- window grown by resize never shows a default-look row.
local function ApplyRowLook(win, row)
  local look = win.look
  if not look then return end
  local db = D.DB()
  local fontPath = D.FontDef(look.font).path
  local size = D.ClampFontSize(look.fontSize)
  row.bar:SetStatusBarTexture(
    D.BarTextureDef(look.barTexture).path)
  pcall(row.name.SetFont, row.name, fontPath, size,
    "OUTLINE")
  pcall(row.value.SetFont, row.value, fontPath, size,
    "OUTLINE")
  local iconSize = D.MeterIconSize(win.barHeight)
  row.icon:SetSize(iconSize, iconSize)
  -- Name clears the class icon when icons are on.
  row.name:ClearAllPoints()
  row.name:SetPoint("LEFT", row.bar, "LEFT",
    db.classIcons and (iconSize + 6) or 5, 0)
  row.name:SetPoint("RIGHT", row.value, "LEFT",
    -D.METER_NAME_VALUE_GAP, 0)
  if not db.classIcons then row.icon:Hide() end
end

-- Resize bounds follow the window's bar height: min is
-- header + 3 rows, max header + 25 rows, at that pitch.
local function ApplyResizeBounds(win)
  local frame = win.frame
  local minH = D.MeterMinHeight(win.barHeight)
  local maxH = D.MeterMaxHeight(win.barHeight)
  if frame.SetResizeBounds then
    pcall(frame.SetResizeBounds, frame,
      D.METER_MIN_W, minH, D.METER_MAX_W, maxH)
  else
    if frame.SetMinResize then
      pcall(frame.SetMinResize, frame,
        D.METER_MIN_W, minH)
    end
    if frame.SetMaxResize then
      pcall(frame.SetMaxResize, frame,
        D.METER_MAX_W, maxH)
    end
  end
end

-- Row pool grows with window height, never shrinks away: rows
-- past the fitted count just hide (no overflow, no clipping).
local function EnsureRows(win, count)
  while #win.rows < count do
    local row = MakeRow(win.frame, #win.rows + 1, win)
    win.rows[#win.rows + 1] = row
    ApplyRowLook(win, row)
  end
  win.visibleRows = count
  for i, r in ipairs(win.rows) do
    if i <= count then
      LayoutRow(win, r, i)
    else
      r.frame:Hide()
    end
  end
end

-- Transparent by default (0.1.3); chrome visible (0.1.9,
-- ForeverMeter SkinFrame shape): the opacity slider governs
-- the body fill only. Black border is off by default
-- (Thaxtin 2026-12-27, empty DPS window boxed in black);
-- Appearance Border tick restores it per Apply-to scope.
-- Title strip stays 0.9, so a 0-opacity window is still
-- titled and grabbable.
local function ApplyOpacity(win)
  local body, border, title = D.ChromeAlphas(D.DB().meterOpacity)
  local look = D.AppearanceFor(D.DB(), win.index)
  local r, g, b, a = D.BackgroundFill(
    look.background, D.DB().meterOpacity)
  win.frame:SetBackdropColor(r, g, b, a)
  -- Peer colours (0.2.0): black border when ticked, dark
  -- header strip; gold lives in title text, not frame.
  win.frame:SetBackdropBorderColor(0, 0, 0,
    look.border and border or 0)
  win.headerBg:SetColorTexture(0.1, 0.1, 0.1, title)
end
function D.ApplyMeterOpacity()
  for _, win in ipairs(windows) do ApplyOpacity(win) end
end

-- Appearance (0.4.0): font/size, background, bar texture,
-- bar height (0.4.21), class icons, lock. Defaults keep
-- the 0.3.1 look.
local function ApplyAppearance(win)
  local db = D.DB()
  local look = D.AppearanceFor(db, win.index)
  win.look = look
  win.barHeight = D.ClampBarHeight(look.barHeight)
  win.classIcons = db.classIcons
  ApplyResizeBounds(win)
  -- Physical height stays the player's choice and the
  -- fitted row count adapts (Layout below); only a size
  -- outside the new bar height's min/max clamps, so a
  -- tall-bar window never clips under three rows and a
  -- short-bar window never keeps a tall empty box.
  local fw, fh = win.frame:GetWidth(), win.frame:GetHeight()
  if fw and fh then
    local cw, ch = D.ClampMeterSize(fw, fh, win.barHeight)
    if cw ~= fw or ch ~= fh then
      win.frame:SetSize(cw, ch)
      local fresh = RefreshState(win)
      fresh.w, fresh.h = cw, ch
    end
  end
  local body, border, title = D.ChromeAlphas(db.meterOpacity)
  local r, g, b, a = D.BackgroundFill(look.background,
    db.meterOpacity)
  win.frame:SetBackdropColor(r, g, b, a)
  win.frame:SetBackdropBorderColor(0, 0, 0,
    look.border and border or 0)
  win.headerBg:SetColorTexture(0.1, 0.1, 0.1, title)
  local fontPath = D.FontDef(look.font).path
  local size = D.ClampFontSize(look.fontSize)
  pcall(win.titleText.SetFont, win.titleText, fontPath,
    size, "OUTLINE")
  for _, row in ipairs(win.rows) do
    ApplyRowLook(win, row)
  end
  Layout(win) -- fitted row count at the new bar height
  if win.grip then
    if db.locked then win.grip:Hide() else win.grip:Show() end
  end
  if win.lockIcon then
    if db.locked then win.lockIcon:Show()
    else win.lockIcon:Hide() end
  end
  -- Header lock (0.4.18) sits left of Menu; title's right
  -- edge stops at the lock while locked, at Menu otherwise,
  -- so title/Menu/Reset/X never overlap.
  if win.titleText and win.menuBtn then
    win.titleText:ClearAllPoints()
    win.titleText:SetPoint("LEFT", win.header, "LEFT", 4, 0)
    if db.locked and win.lockIcon then
      win.titleText:SetPoint("RIGHT", win.lockIcon, "LEFT",
        -4, 0)
    else
      win.titleText:SetPoint("RIGHT", win.menuBtn, "LEFT",
        -4, 0)
    end
  end
end
function D.ApplyAppearance()
  for _, win in ipairs(windows) do ApplyAppearance(win) end
  dirty = true
  RenderAll()
end
function D.ApplyLock()
  for _, win in ipairs(windows) do ApplyAppearance(win) end
end
-- Class/pet icon for a row; secret/absent class = no icon
-- (peer degrade). Pet rows wear the pet icon (EUI shape).
local PET_ICON = 132161
local function PaintIcon(row, class, isPet)
  if not D.DB().classIcons then row.icon:Hide() return end
  if isPet then
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.icon:SetTexture(PET_ICON)
    row.icon:Show()
    return
  end
  local coords = D.Readable(class) and CLASS_ICON_TCOORDS
    and CLASS_ICON_TCOORDS[class]
  if coords then
    row.icon:SetTexture(
      "Interface\\Glues\\CharacterCreate\\"
      .. "UI-CharacterCreate-Classes")
    row.icon:SetTexCoord(coords[1], coords[2],
      coords[3], coords[4])
    row.icon:Show()
  else
    row.icon:Hide()
  end
end
-- Readable-only pet test for a Blizzard source (Logic).
local function SourceIsPet(src, modeKey)
  return D.IsPetSource(
    D.Readable(src.classFilename) and src.classFilename
      or nil,
    D.Readable(src.sourceCreatureID)
      and src.sourceCreatureID or nil,
    D.Readable(src.sourceGUID) and src.sourceGUID or nil,
    modeKey)
end

-- Scrollbar (0.2.3): thin right-edge track + thumb, shown
-- only when rows overflow (Thaxtin: hidden unless needed).
-- Mouse-disabled indicator: wheel scrolls, thumb never eats
-- header drag or the resize grip. Rows inset past it while
-- shown so the value column never hides underneath.
local function UpdateScrollbar(win)
  if not win.scrollTrack then return end
  win.scroll = D.ClampScroll(win.scroll, win.totalRows,
    win.visibleRows)
  local trackH = win.scrollTrack:GetHeight() or 0
  local model = D.ScrollbarModel(win.totalRows, win.visibleRows,
    win.scroll, trackH)
  local extra = model.shown and (D.METER_SCROLLBAR_W + 2) or 0
  if win.rowExtra ~= extra then
    win.rowExtra = extra
    for i, r in ipairs(win.rows) do
      LayoutRow(win, r, i)
    end
  end
  if model.shown then
    win.scrollTrack:Show()
    win.scrollThumb:SetHeight(model.thumbH)
    win.scrollThumb:ClearAllPoints()
    win.scrollThumb:SetPoint("TOP", win.scrollTrack, "TOP",
      0, -model.thumbY)
    win.scrollThumb:Show()
  else
    win.scrollTrack:Hide()
    win.scrollThumb:Hide()
  end
end

-- Fit controls + rows to the window's current size at
-- its bar height: taller bars fit fewer rows in the
-- same physical height, shorter bars more (0.4.21).
Layout = function(win)
  local w, h = win.frame:GetWidth(), win.frame:GetHeight()
  if not w or not h or w <= 0 or h <= 0 then return end
  w, h = D.ClampMeterSize(w, h, win.barHeight)
  EnsureRows(win, D.RowsForHeight(h, win.barHeight))
  UpdateScrollbar(win)
end

-- Blind number into a FontString, peer shape (0.1.6 addendum):
-- value may be secret; it is never read here, only handed to
-- engine format sinks. Per-second: "%.1f/s" always (ForeverMeter
-- secret branch -- no magnitude test possible on a secret, and
-- 0.8/s must not read 1). Total: AbbreviateNumbers on the
-- integer total only (under 1000 it returns raw decimals --
-- never on a float/per-second), "%.0f" fallback (%d throws on
-- a secret, %.0f accepts). Count: "%.0f".
local function BlindNumber(fs, value, kind)
  if value == nil then fs:SetText(""); return end
  if kind == "perSecond" then
    if not pcall(fs.SetFormattedText, fs, "%.1f/s", value) then
      fs:SetText("")
    end
    return
  end
  if kind == "total" and AbbreviateNumbers then
    local ok, abbrev = pcall(AbbreviateNumbers, value)
    if ok and abbrev ~= nil then
      if pcall(fs.SetFormattedText, fs, "%s", abbrev) then
        return
      end
    end
  end
  if not pcall(fs.SetFormattedText, fs, "%.0f", value) then
    fs:SetText("")
  end
end

local function HideRows(win)
  win.totalRows, win.scroll = 0, 0
  for _, r in ipairs(win.rows) do r.frame:Hide() end
  UpdateScrollbar(win)
end

-- Count-mode entries from session sources: identity key
-- only from readable GUID/name, recap readable-only.
-- Secret fields never enter Lua logic.
local function CountEntries(sources, modeKey)
  local entries = {}
  for i, src in ipairs(sources) do
    entries[i] = {
      key = (D.Readable(src.sourceGUID) and src.sourceGUID)
        or (D.Readable(src.name) and src.name) or nil,
      name = D.Readable(src.name) and src.name or nil,
      class = D.Readable(src.classFilename)
        and src.classFilename or nil,
      isLocalPlayer = D.Readable(src.isLocalPlayer)
        and src.isLocalPlayer or nil,
      total = D.Readable(src.totalAmount)
        and src.totalAmount or nil,
      recapKnown = D.Readable(src.deathRecapID),
      recap = D.Readable(src.deathRecapID)
        and src.deathRecapID or nil,
      src = src,
      isPet = SourceIsPet(src, modeKey or "deaths"),
    }
  end
  return entries
end

-- Feign Death filtering (0.2.9): scan both Deaths
-- sessions on the render tick so first-seen timing holds
-- even when no Deaths window is showing, and seed
-- historical recaps at load (seen before any mark, never
-- tagged after the fact). Mark cleanup first, peer shape:
-- readable 0 HP or stood-up ends a mark before observing,
-- so a real death after feigning counts.
local function ScanDeaths()
  local now = GetTime and GetTime() or 0
  for _, m in ipairs(deathCache.feignMarks or {}) do
    if m.ends > now and m.unit then
      local hp = UnitHealth and UnitHealth(m.unit)
      if D.Readable(hp) and hp <= 0 then
        D.EndFeignMarks(deathCache, now,
          function(x) return x == m end)
      elseif UnitIsFeignDeath then
        local ok, feigning = pcall(UnitIsFeignDeath, m.unit)
        if ok and D.Readable(feigning) and not feigning
          and now > m.start + 1 then
          D.EndFeignMarks(deathCache, now,
            function(x) return x == m end)
        end
      end
    end
  end
  local enumTable = Enum and Enum.DamageMeterType or nil
  local meterType = enumTable and enumTable.Deaths or nil
  local sessionTypes = Enum and Enum.DamageMeterSessionType
  if not (C_DamageMeter
    and C_DamageMeter.GetCombatSessionFromType)
    or meterType == nil or not sessionTypes then return end
  for _, sessionType in ipairs({ sessionTypes.Overall,
    sessionTypes.Current }) do
    if sessionType ~= nil then
      local ok, session = pcall(
        C_DamageMeter.GetCombatSessionFromType,
        sessionType, meterType)
      if ok and session and session.combatSources then
        D.ObserveDeaths(deathCache,
          CountEntries(session.combatSources, "deaths"), now)
      end
    end
  end
end

-- One render path for every Blizzard mode, either window:
-- identical blind-sink discipline whatever the mode. Secret
-- names/amounts go untouched into FontString/StatusBar sinks;
-- nothing secret is read, compared or sorted in Lua; API row
-- order kept; percent column only when amounts are readable;
-- own row anchored by isLocalPlayer (NeverSecret).
local function RenderBlizzard(win, def)
  local state = win.state
  local sessionLabel = state.session == "overall"
    and "Overall" or "Current"
  win.titleText:SetText(win.index .. ". "
    .. def.label .. " (" .. sessionLabel .. ")")
  local enumTable = Enum and Enum.DamageMeterType or nil
  local meterType = enumTable and enumTable[def.enum] or nil
  local sessionType = Enum and Enum.DamageMeterSessionType
    and (state.session == "overall"
      and Enum.DamageMeterSessionType.Overall
      or Enum.DamageMeterSessionType.Current)
  if not (C_DamageMeter
    and C_DamageMeter.GetCombatSessionFromType)
    or sessionType == nil or meterType == nil then
    win.titleText:SetText(win.index .. ". "
      .. def.label .. " unavailable")
    HideRows(win)
    return
  end
  local ok, session = pcall(
    C_DamageMeter.GetCombatSessionFromType, sessionType, meterType)
  if not ok or not session or not session.combatSources then
    HideRows(win)
    return
  end
  local sources = session.combatSources
  -- Include Pets off (0.4.0 default): drop identifiable
  -- pet/creature rows. Peer evidence: Blizzard folds pet
  -- output into the owner row and no peer filters meter
  -- pets, so this catches a separate pet row if emitted;
  -- merged pet output cannot be separated (What's New).
  if not D.DB().includePets then
    local kept = {}
    for _, src in ipairs(sources) do
      if not SourceIsPet(src, def.key) then
        kept[#kept + 1] = src
      end
    end
    sources = kept
  end
  local maxAmount = session.maxAmount
  local totalReadable = D.Readable(session.totalAmount)
    and session.totalAmount or nil
  -- Percent column only when amounts are readable (out of combat).
  local readableRows = nil
  if totalReadable and def.kind ~= "count" then
    local plain = {}
    for i, src in ipairs(sources) do
      plain[i] = {
        total = D.Readable(src.totalAmount)
          and src.totalAmount or nil,
      }
    end
    readableRows = D.BuildMeterRows(plain, totalReadable)
  end
  -- Count modes (0.2.4/0.2.5): aggregate per player in Logic.
  -- Identity key only from readable GUID/name -- a secret
  -- identity stays an unkeyed blind row, never read/grouped.
  -- Deaths recap ID passed readable-only for the peer
  -- displayable-death filter (positive recap or no row).
  local countRows, countMax = nil, nil
  if def.kind == "count" then
    local entries = CountEntries(sources, def.key)
    if not D.DB().includePets then
      local kept = {}
      for _, e in ipairs(entries) do
        if not e.isPet then kept[#kept + 1] = e end
      end
      entries = kept
    end
    -- Deaths aggregates in combat too (0.2.8) via the
    -- recap identity cache, feign recaps excluded
    -- (0.2.9); Interrupts/Dispels keep the 0.2.6 stable
    -- rule (no stable id to cache against).
    local inCombat = UnitAffectingCombat
      and D.Readable(UnitAffectingCombat("player"))
      and UnitAffectingCombat("player") or false
    countRows, countMax = D.CountRows(entries, def.key,
      inCombat, deathCache, GetTime and GetTime() or 0)
  end
  win.totalRows = countRows and #countRows or #sources
  win.scroll = D.ClampScroll(win.scroll, win.totalRows,
    win.visibleRows)
  for i, r in ipairs(win.rows) do
    local idx = i + win.scroll
    -- 0.2.7: count modes never fall back to raw sources
    -- past the aggregated rows (duplicate zero rows live).
    local agg, src = D.MeterRowAt(countRows, sources, i,
      win.scroll, win.visibleRows)
    if not src then
      r.frame:Hide()
    else
      r.frame:Show()
      -- Blind bar: secret max/value straight into the StatusBar.
      -- Aggregated count row: bar scales to the top count.
      if agg and agg.key ~= nil then
        r.bar:SetMinMaxValues(0, math.max(countMax or 1, 1))
        r.bar:SetValue(agg.count)
      elseif agg and def.key == "deaths" then
        -- Unkeyed death row: totalAmount is not a count, so
        -- no bar fill from it (peer max is fixed 1, value is
        -- death time/blank -- never a printed 0).
        r.bar:SetMinMaxValues(0, 1)
        r.bar:SetValue(0)
      elseif maxAmount ~= nil and src.totalAmount ~= nil then
        pcall(r.bar.SetMinMaxValues, r.bar, 0, maxAmount)
        pcall(r.bar.SetValue, r.bar, src.totalAmount)
      else
        r.bar:SetMinMaxValues(0, 100)
        r.bar:SetValue(0)
      end
      local rowIsPet = SourceIsPet(src, def.key)
      local cr, cg, cb = ClassColour(
        agg and agg.class or src.classFilename)
      if rowIsPet then
        cr, cg, cb = D.PET_COLOUR[1], D.PET_COLOUR[2],
          D.PET_COLOUR[3]
      end
      PaintIcon(r, agg and agg.class or src.classFilename,
        rowIsPet)
      if def.key == "enemyDamageTaken"
        and not D.Readable(src.classFilename) then
        cr, cg, cb = 0.75, 0.30, 0.25 -- enemies wear red-grey
      end
      -- Class-coloured bar for everyone, own row included
      -- (slightly deepened so white text keeps contrast);
      -- own row is marked by gold name + gold edge, anchored
      -- by isLocalPlayer (NeverSecret).
      r.bar:SetStatusBarColor(cr * 0.85, cg * 0.85, cb * 0.85)
      local own = (agg and agg.isLocalPlayer)
        or (D.Readable(src.isLocalPlayer)
          and src.isLocalPlayer)
      if own then
        r.name:SetTextColor(1, 0.85, 0.25)
        r.edge:Show()
      else
        r.name:SetTextColor(1, 1, 1)
        r.edge:Hide()
      end
      if agg and agg.name ~= nil then
        r.name:SetText(idx .. ". " .. agg.name)
      elseif src.name ~= nil then
        -- Rank + name, blind: secret name through format sink.
        if not pcall(r.name.SetFormattedText, r.name, "%d. %s",
          idx, src.name) then
          r.name:SetText("")
        end
      else
        r.name:SetText("")
      end
      -- Value column (0.1.5): DPS/HPS show amountPerSecond,
      -- never totalAmount wearing a "/s" suffix. Bar fill
      -- stays totalAmount against session maxAmount (peer
      -- shape: per-second is a column on the damage session,
      -- bars scale by total -- a per-second value against a
      -- total max would render as a sliver). Percent is the
      -- total's share, whole number.
      local field, suffix = D.MeterValueField(def.kind,
        src.amountPerSecond ~= nil)
      -- Percent: count rows carry their own; readableRows
      -- is indexed by raw source and must never leak into
      -- count modes (0.2.7 audit).
      local pct = nil
      if agg then
        pct = agg.pct
      elseif not countRows and readableRows
        and readableRows[idx] then
        pct = readableRows[idx].pct
      end
      -- Per-second readable fallback (0.1.7, FM PerSecond):
      -- API amountPerSecond 0/nil out of combat -> total over
      -- session duration. Only readable numbers enter the math;
      -- a secret amountPerSecond stays on the blind sink below.
      local perSecondReadable = nil
      if def.kind == "perSecond"
        and (src.amountPerSecond == nil
          or D.Readable(src.amountPerSecond)) then
        perSecondReadable = D.PerSecondValue(
          D.Readable(src.totalAmount) and src.totalAmount or nil,
          D.Readable(src.amountPerSecond)
            and src.amountPerSecond or nil,
          D.Readable(session.durationSeconds)
            and session.durationSeconds or nil)
      end
      if agg and agg.key == nil and def.key == "deaths" then
        r.value:SetText("")
      elseif agg and agg.key ~= nil then
        local text = tostring(agg.count)
        if pct then
          text = text .. "  " .. D.FormatMeterPct(pct)
        end
        r.value:SetText(text)
      elseif perSecondReadable ~= nil then
        local text = D.FormatMeterValue(perSecondReadable) .. "/s"
        if pct then
          text = text .. "  " .. D.FormatMeterPct(pct)
        end
        r.value:SetText(text)
      elseif D.Readable(src[field]) then
        -- Readable: peer tier formatter (74.2272 -> 74,
        -- 1634 -> 1.6k). Never AbbreviateNumbers bare on a
        -- float -- under 1000 it prints raw decimals (0.1.6).
        -- Percent whole, right column, readable only.
        local text = D.FormatMeterValue(src[field]) .. suffix
        if pct then
          text = text .. "  " .. D.FormatMeterPct(pct)
        end
        r.value:SetText(text)
      else
        -- Blind path (in combat / secret): field straight
        -- into the FontString sink, never read. Kind picks
        -- the peer sink; fallback total wears no /s.
        local blindKind = suffix == "/s" and "perSecond"
          or def.kind
        BlindNumber(r.value, src[field], blindKind)
      end
    end
  end
  UpdateScrollbar(win)
end

local function EnemyToken()
  if not (UnitExists and UnitExists("target")) then return nil end
  local canAttack = UnitCanAttack
    and UnitCanAttack("player", "target")
  if D.Readable(canAttack) and canAttack then return "target" end
  -- Friendly target: follow to its target, behind secret handling
  -- (live test M3 settles readability; rows degrade, never error).
  if UnitExists("targettarget") then
    local ttAttack = UnitCanAttack
      and UnitCanAttack("player", "targettarget")
    if D.Readable(ttAttack) and ttAttack then
      return "targettarget"
    end
  end
  return nil
end

local function RenderThreat(win)
  local enemy = EnemyToken()
  if not enemy then
    win.titleText:SetText(win.index
      .. ". Threat (no target)")
    HideRows(win)
    return
  end
  local entries = {}
  for _, token in ipairs(D.ThreatRoster()) do
    local isTanking, status, _, rawPct =
      UnitDetailedThreatSituation(token, enemy)
    local secret = D.IsSecret(isTanking) or D.IsSecret(status)
      or D.IsSecret(rawPct)
    local name = UnitName(token)
    local _, classToken = UnitClass(token)
    if secret then
      -- ForeverMeter fallback: discard numbers, status word only.
      local st = UnitThreatSituation(token, enemy)
      entries[#entries + 1] = {
        name = D.Readable(name) and name or token,
        class = D.Readable(classToken) and classToken or nil,
        isPlayer = token == "player",
        isPet = D.IsPetToken(token),
        secret = true,
        status = D.Readable(st) and st or nil,
      }
    else
      entries[#entries + 1] = {
        name = D.Readable(name) and name or token,
        class = D.Readable(classToken) and classToken or nil,
        isPlayer = token == "player",
        isPet = D.IsPetToken(token),
        isTanking = isTanking and true or false,
        status = status, rawPct = rawPct, secret = false,
      }
    end
  end
  local built = D.BuildThreatRows(entries)
  if #built == 0 then
    win.titleText:SetText(win.index
      .. ". Threat unavailable")
  else
    -- ForeverMeter title shape: target name in the title. Readable
    -- name truncated in Logic; secret name blind-sunk untouched
    -- (title width truncates visually, word wrap off below).
    local enemyName = UnitName(enemy)
    if D.Readable(enemyName) then
      win.titleText:SetText(D.ThreatTitle(win.index, enemyName))
    elseif enemyName ~= nil then
      local ok = pcall(win.titleText.SetFormattedText,
        win.titleText, "%d. Threat - %s",
        win.index, enemyName)
      if not ok then
        win.titleText:SetText(win.index
          .. ". Threat")
      end
    else
      win.titleText:SetText(win.index
        .. ". Threat")
    end
  end
  win.totalRows = #built
  win.scroll = D.ClampScroll(win.scroll, win.totalRows,
    win.visibleRows)
  for i, r in ipairs(win.rows) do
    local idx = i + win.scroll
    local row = i <= win.visibleRows and built[idx] or nil
    if not row then
      r.frame:Hide()
    else
      r.frame:Show()
      r.bar:SetMinMaxValues(0, 100)
      r.bar:SetValue(row.fill)
      local cr, cg, cb = ClassColour(row.class)
      if row.isPet then
        cr, cg, cb = D.PET_COLOUR[1], D.PET_COLOUR[2],
          D.PET_COLOUR[3]
      end
      PaintIcon(r, row.class, row.isPet)
      r.bar:SetStatusBarColor(cr * 0.85, cg * 0.85, cb * 0.85)
      if row.isPlayer then r.edge:Show() else r.edge:Hide() end
      r.name:SetText(string.format("%d. %s", idx, row.name or ""))
      if row.warn then
        r.name:SetTextColor(1, 0.85, 0)
      elseif row.isPlayer then
        r.name:SetTextColor(1, 0.85, 0.25)
      else
        r.name:SetTextColor(1, 1, 1)
      end
      if row.pct then
        r.value:SetText(string.format("%.0f%%", row.pct))
      else
        r.value:SetText(row.word or "")
      end
    end
  end
  UpdateScrollbar(win)
end


-- Loot Rolls session log (0.4.37): C_LootHistory is the
-- peer-proven structured source (ClearLoot/Platyplus/
-- Better Loot Rolls); events only set dirty, render reads
-- fresh. Session-only: drops already in history at login
-- are baselined out, Reset re-baselines (log clears with
-- the meters, Auto-Reset in Instance included).
local lootBaseline = nil -- set of "encounter:key" seen
local function LootDropKey(encounterID, drop)
  if D.Readable(encounterID)
    and type(drop) == "table"
    and D.Readable(drop.lootListKey) then
    return tostring(encounterID) .. ":"
      .. tostring(drop.lootListKey)
  end
  return nil
end
local function SanitizeRoll(r)
  if type(r) ~= "table" then return nil end
  local out = {}
  if D.Readable(r.playerName) then
    out.name = r.playerName
  elseif r.playerName ~= nil then
    out.blindName = r.playerName -- blind sink only
  end
  if D.Readable(r.playerClass) then
    out.class = r.playerClass
  end
  if D.Readable(r.state) then out.state = r.state end
  if D.Readable(r.roll) and type(r.roll) == "number" then
    out.roll = r.roll
  end
  out.isSelf = D.Readable(r.isSelf) and r.isSelf == true
  out.isWinner = D.Readable(r.isWinner)
    and r.isWinner == true
  return out
end
local function CollectLootDrops()
  local drops, keys = {}, {}
  if not (C_LootHistory
    and C_LootHistory.GetAllEncounterInfos) then
    return drops, keys
  end
  local ok, infos = pcall(
    C_LootHistory.GetAllEncounterInfos)
  if not ok or type(infos) ~= "table" then
    return drops, keys
  end
  for _, info in ipairs(infos) do
    if type(info) == "table" then
      local encID = D.Readable(info.encounterID)
        and info.encounterID or nil
      local encDrops = type(info.drops) == "table"
        and info.drops or nil
      if not encDrops and encID ~= nil
        and C_LootHistory.GetSortedDropsForEncounter then
        local ok2, got = pcall(
          C_LootHistory.GetSortedDropsForEncounter, encID)
        if ok2 and type(got) == "table" then
          encDrops = got
        end
      end
      for _, drop in ipairs(encDrops or {}) do
        if type(drop) == "table" then
          local key = LootDropKey(encID, drop)
          if key then keys[key] = true end
          if not (key and lootBaseline
            and lootBaseline[key]) then
            local clean = { rollInfos = {} }
            if D.Readable(drop.itemHyperlink) then
              clean.itemName = drop.itemHyperlink
                :match("%[(.-)%]") or drop.itemHyperlink
            elseif drop.itemHyperlink ~= nil then
              clean.blindItemName = drop.itemHyperlink
            end
            if D.Readable(drop.startTime)
              and type(drop.startTime) == "number" then
              clean.startTime = drop.startTime
            end
            clean.allPassed = D.Readable(drop.allPassed)
              and drop.allPassed == true
            clean.winner = SanitizeRoll(drop.winner)
            if type(drop.rollInfos) == "table" then
              for _, r in ipairs(drop.rollInfos) do
                local sr = SanitizeRoll(r)
                if sr then
                  clean.rollInfos[#clean.rollInfos + 1] = sr
                end
              end
            end
            drops[#drops + 1] = clean
          end
        end
      end
    end
  end
  return drops, keys
end
local function BaselineLootLog()
  local _, keys = CollectLootDrops()
  lootBaseline = keys
end
local function RenderLoot(win)
  win.titleText:SetText(win.index .. ". Loot Rolls")
  local rows = D.BuildLootRows(CollectLootDrops())
  win.totalRows = #rows
  win.scroll = D.ClampScroll(win.scroll, win.totalRows,
    win.visibleRows)
  for i, r in ipairs(win.rows) do
    local idx = i + win.scroll
    local row = i <= win.visibleRows and rows[idx] or nil
    if not row then
      r.frame:Hide()
    else
      r.frame:Show()
      r.bar:SetMinMaxValues(0, 100)
      r.bar:SetValue(row.fill or 0)
      if row.header then
        r.bar:SetStatusBarColor(0.45, 0.32, 0.10)
        PaintIcon(r, nil, false)
        r.name:SetTextColor(1, 0.85, 0.25)
      else
        local cr, cg, cb = ClassColour(row.class)
        r.bar:SetStatusBarColor(cr * 0.85, cg * 0.85,
          cb * 0.85)
        PaintIcon(r, row.class, false)
        if row.own then
          r.name:SetTextColor(1, 0.85, 0.25)
        elseif row.winner then
          r.name:SetTextColor(0.45, 1, 0.45)
        else
          r.name:SetTextColor(1, 1, 1)
        end
      end
      if row.own or row.winner then
        r.edge:Show()
      else
        r.edge:Hide()
      end
      local prefix = row.header and "" or "  "
      if row.name ~= nil then
        r.name:SetText(prefix .. row.name)
      elseif row.blindName ~= nil then
        if not pcall(r.name.SetFormattedText, r.name,
          "%s%s", prefix, row.blindName) then
          r.name:SetText(prefix)
        end
      else
        r.name:SetText(prefix)
      end
      r.value:SetText(row.value or "")
    end
  end
  UpdateScrollbar(win)
end

local function RenderTest(win, def)
  win.titleText:SetText(win.index
    .. ". " .. def.label .. " (Test)")
  local rows = D.TestDisplayRows(def.key)
  win.totalRows = #rows
  win.scroll = D.ClampScroll(win.scroll, win.totalRows,
    win.visibleRows)
  for i, r in ipairs(win.rows) do
    local idx = i + win.scroll
    local row = i <= win.visibleRows and rows[idx] or nil
    if not row then
      r.frame:Hide()
    else
      r.frame:Show()
      r.bar:SetMinMaxValues(0, 100)
      r.bar:SetValue(row.fill)
      local cr, cg, cb = ClassColour(row.class)
      if row.isPet then
        cr, cg, cb = D.PET_COLOUR[1], D.PET_COLOUR[2],
          D.PET_COLOUR[3]
      end
      PaintIcon(r, row.class, row.isPet)
      r.bar:SetStatusBarColor(cr * 0.85, cg * 0.85, cb * 0.85)
      if row.own then
        r.name:SetTextColor(1, 0.85, 0.25)
        r.edge:Show()
      else
        r.name:SetTextColor(1, 1, 1)
        r.edge:Hide()
      end
      r.name:SetText(string.format("%d. %s", idx, row.name))
      if def.kind == "loot" then
        r.value:SetText(row.value or "")
      elseif def.kind == "threat" then
        r.value:SetText(string.format("%.0f%%", row.value))
      elseif def.kind == "count" then
        r.value:SetText(row.value .. "  "
          .. D.FormatMeterPct(row.pct))
      elseif def.kind == "perSecond" then
        r.value:SetText(D.FormatMeterValue(row.value)
          .. "/s  " .. D.FormatMeterPct(row.pct))
      else
        r.value:SetText(D.FormatMeterValue(row.value)
          .. "  " .. D.FormatMeterPct(row.pct))
      end
    end
  end
  UpdateScrollbar(win)
end

local function Render(win)
  if not win.frame:IsShown() then return end
  RefreshState(win) -- read the saved table, never a stale capture
  local def = D.ModeDef(win.state.mode) or D.ModeDef("damage")
  -- Mode/session live in the header Menu (0.2.0 peer shape);
  -- the title already names both, so no header button row.
  -- Per-window pcall: one secret surprise blanks one window's
  -- render, not both.
  if testDisplay then
    pcall(RenderTest, win, def)
  elseif def.kind == "threat" then
    pcall(RenderThreat, win)
  elseif def.kind == "loot" then
    pcall(RenderLoot, win)
  else
    pcall(RenderBlizzard, win, def)
  end
end
RenderAll = function()
  for _, win in ipairs(windows) do Render(win) end
end

-- Reset button (0.2.2, ForeverMeter ResetData shape): global
-- Blizzard session reset, no confirm, no combat restriction.
-- Threat windows carry it too (peer shape): threat has no
-- session to clear, its rows re-read live next tick. Session
-- choices (Current/Overall) stay as picked. DAMAGE_METER_RESET
-- is already registered; render now so bars clear on click.
function D.ResetMeterData()
  if testDisplay then return end -- sample judging, no wipe
  for _, win in ipairs(windows) do win.scroll = 0 end
  D.ClearDeathCache(deathCache)
  BaselineLootLog() -- loot log clears with the meters
  D.ResetMeter(C_DamageMeter)
  dirty = true
  RenderAll()
end
D.RefreshMeter = function() dirty = true end

-- Fail-safe factory RESET (0.4.24): session-only state
-- dies first (Test Display sample rows, Show All
-- override, death cache, scroll, open menu), so the
-- wipe that follows can never be masked or undone by a
-- stale override. Core.FactoryReset wipes the DB in
-- place between these two calls.
function D.PrepareMeterFactoryReset()
  HideModeMenu()
  testDisplay = false
  showAllOverride = false
  D.ClearDeathCache(deathCache)
  for _, win in ipairs(windows) do win.scroll = 0 end
end
-- After the wipe: extra window frames hide and leave the
-- roster (WoW frames cannot be destroyed; hidden and
-- unreferenced is closed), the surviving first frame
-- re-reads the fresh state at fresh size/position/look,
-- meter sessions clear, live data renders. No reload.
function D.RebuildMeterAfterFactoryReset()
  HideModeMenu()
  testDisplay = false
  showAllOverride = false
  if not windows[1] then
    D.InitMeter()
    D.ResetMeterData()
    return
  end
  for i = #windows, 2, -1 do
    windows[i].frame:Hide()
    windows[i] = nil
  end
  local win = windows[1]
  win.index = 1
  win.scroll, win.totalRows = 0, 0
  local state = RefreshState(win)
  win.frame:SetSize(state.w, state.h)
  Layout(win)
  ApplyOpacity(win)
  ApplyAppearance(win)
  PositionWindows()
  D.ApplyWindowVisibility()
  D.ResetMeterData() -- sessions + death cache cleared
  dirty = true
  RenderAll()
end

-- Show/hide one window (Settings ticks, last window's X).
-- Persisted, so a closed window stays closed across relog
-- until ticked back.
-- Effective visibility (0.4.0): manual shown, then
-- per-window Hide Out of Combat / Hide When Solo.
-- Read combat/group once, secret-safe: an unreadable
-- (secret) read keeps the last known state instead of
-- flapping to false -- a flap looked exactly like a real
-- transition and cleared the Show All override mid-flight
-- (Thaxtin live 2026-12-26 03:27 EST: windows vanished on
-- grab and would not come back).
local function ReadVisibilityState()
  local inCombat = lastVisibilityCombat or false
  if UnitAffectingCombat then
    local v = UnitAffectingCombat("player")
    if D.Readable(v) then inCombat = v and true or false end
  end
  local inGroup = lastVisibilityGroup or false
  if IsInGroup or IsInRaid then
    local g = IsInGroup and IsInGroup()
    local r = IsInRaid and IsInRaid()
    if D.Readable(g) and D.Readable(r) then
      inGroup = (g or r) and true or false
    elseif D.Readable(g) and g then inGroup = true
    elseif D.Readable(r) and r then inGroup = true end
  end
  return inCombat, inGroup
end
function D.ApplyWindowVisibility()
  local inCombat, inGroup = ReadVisibilityState()
  -- A real combat/group transition ends the temporary
  -- Show All Windows override; roster/zone/flight noise
  -- that changes neither state leaves it standing.
  if showAllOverride and lastVisibilityCombat ~= nil
    and (lastVisibilityCombat ~= inCombat
      or lastVisibilityGroup ~= inGroup) then
    showAllOverride = false
  end
  lastVisibilityCombat, lastVisibilityGroup = inCombat, inGroup
  for _, win in ipairs(windows) do
    local state = RefreshState(win)
    if testDisplay or D.WindowVisible(state, inCombat,
        inGroup, showAllOverride) then
      win.frame:Show()
    else
      win.frame:Hide()
      if modeMenu and menuOwner == win then
        HideModeMenu()
      end
    end
  end
  dirty = true
end
-- Auto-hide recovery (Thaxtin 2026-12-26 03:02 EST):
-- bring auto-hidden windows back without touching their
-- Hide ticks or manual shown state. The override lasts
-- until combat/group state changes or Show Meters toggles.
function D.ShowAllWindows()
  D.InitMeter()
  -- Idempotent, never a toggle: every click re-arms the
  -- override. Baseline first, so a stale last-known state
  -- cannot clear it inside this same Apply (the 03:27
  -- live fault: click, grab, gone, never back).
  lastVisibilityCombat, lastVisibilityGroup =
    ReadVisibilityState()
  showAllOverride = true
  -- Visibility first, then chain clamp (panel audit):
  -- positioning while still hidden excluded followers
  -- from the chain bbox, and the clamp loop below
  -- detached a follower a whole-chain shift would
  -- have saved.
  D.ApplyWindowVisibility()
  PositionWindows()
  -- Recovery means visible: clamp every shown window back
  -- on screen in case a grab/snap left it off an edge.
  local sw, sh = ScreenSize()
  for _, win in ipairs(windows) do
    if win.frame:IsShown() then
      local x, y = win.frame:GetLeft(), win.frame:GetTop()
      if x and y then
        local cx, cy = D.ClampRectToScreen(x, y,
          win.frame:GetWidth(), win.frame:GetHeight(),
          sw, sh)
        if cx ~= x or cy ~= y then
          win.frame:ClearAllPoints()
          win.frame:SetPoint("TOPLEFT", UIParent,
            "BOTTOMLEFT", cx, cy)
          local st = RefreshState(win)
          -- Canonical state matches the frame: a clamp
          -- that tore a follower off its seat detaches
          -- it, or the next PositionWindows would snap
          -- it back off screen (bar conflict lesson).
          st.anchor = nil
          st.x, st.y = cx, cy
        end
      end
    end
  end
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
end
function D.ShowAllOverrideActive()
  return showAllOverride
end
-- One tick box in Settings (Thaxtin). On: every window
-- shows sample rows, auto-hidden and closed included,
-- saved shown/hide state untouched. Off: live data and
-- normal visibility return at once.
function D.SetTestDisplay(on)
  D.InitMeter()
  testDisplay = on and true or false
  D.ApplyWindowVisibility()
  if testDisplay then PositionWindows() end
  dirty = true
  RenderAll()
  if D.RefreshPanel then D.RefreshPanel() end
end
function D.TestDisplayActive()
  return testDisplay
end
function D.SetMeterWindowShown(index, shown)
  if not windows[index] then D.InitMeter() end
  local win = windows[index]
  if not win then return end
  local state = RefreshState(win)
  state.shown = shown and true or false
  D.ApplyWindowVisibility()
  -- Unhide re-seats/clamps (panel audit): a window
  -- hidden during a resolution shrink reappeared
  -- off screen.
  if state.shown then PositionWindows() end
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
end
function D.MeterWindowShown(index)
  local state = D.DB().windows[index]
  return state and state.shown ~= false
end
function D.MeterWindowMode(index)
  local state = D.DB().windows[index]
  return state and state.mode or "damage"
end

-- /idata meter + minimap: toggle all together.
function D.ToggleMeter()
  D.InitMeter()
  showAllOverride = false -- Show Meters ends the override
  local shown = D.NextBothShown(D.DB().windows)
  for i = 1, #windows do D.SetMeterWindowShown(i, shown) end
  dirty = true
end

function D.MeterWindowCount()
  return #D.DB().windows
end

-- Duplicate Window (0.3.1): copy state in Logic, build the
-- new frame, cap thirteen. Placement (0.4.22): auto-clamped
-- snapped beside the source/existing windows in a free
-- spot -- never stacked on the pile (Thaxtin live: five
-- duplicates in one stack) -- centre only when no adjacent
-- seat is free. Every window's live rect counts, shown or
-- auto-hidden, so Show All never reveals an overlap.
function D.DuplicateMeterWindow(index)
  D.InitMeter()
  local src = windows[index]
  if not src then return false end
  local state = RefreshState(src)
  local others = {}
  for _, other in ipairs(windows) do
    local f = other.frame
    local l, r = f:GetLeft(), f:GetRight()
    local t, b = f:GetTop(), f:GetBottom()
    if l and r and t and b then
      others[#others + 1] = { index = other.index,
        rect = { l, r, t, b } }
    end
  end
  local sw, sh = ScreenSize()
  local placement = D.DuplicatePlacement(index,
    state.w or D.METER_DEFAULT_W,
    state.h or D.METER_DEFAULT_H, others, sw, sh)
  local copy = D.DuplicateWindow(D.DB().windows, index,
    placement)
  if not copy then return false end
  local newIndex = #D.DB().windows
  if not placement then
    -- No live geometry: old offset from the original's live
    -- point (saved point may be nil on a default anchor).
    local left, top = src.frame:GetLeft(), src.frame:GetTop()
    if left and top then
      copy.x, copy.y = D.ClampRectToScreen(left + 24,
        top - 24, copy.w or D.METER_DEFAULT_W,
        copy.h or D.METER_DEFAULT_H, sw, sh)
    end
  end
  D.DuplicateWindowAppearance(D.DB(), index, newIndex)
  windows[newIndex] = BuildWindow(newIndex)
  PositionWindows()
  D.ApplyWindowVisibility()
  dirty = true
  Render(windows[newIndex])
  if D.RefreshPanel then D.RefreshPanel() end
  return true
end

-- X removes the window (0.3.1); the last window's X hides it
-- instead, recoverable from Settings/minimap. Anchors to a
-- removed window detach in Logic; survivors reindex.
function D.RemoveMeterWindow(index)
  D.InitMeter()
  local win = windows[index]
  if not win then return false end
  if #windows <= 1 then
    D.SetMeterWindowShown(index, false)
    return true
  end
  if modeMenu and menuOwner == win then HideModeMenu() end
  -- Follower physical points first: detaching anchors
  -- to the removed window must land where they stand,
  -- not the stale pre-snap point.
  MaterializePoints()
  if not D.RemoveWindow(D.DB().windows, index) then
    return false
  end
  D.RemoveWindowAppearance(D.DB(), index)
  win.frame:Hide()
  table.remove(windows, index)
  for i, w in ipairs(windows) do
    w.index = i
    RefreshState(w)
  end
  PositionWindows()
  dirty = true
  RenderAll()
  if D.RefreshPanel then D.RefreshPanel() end
  return true
end

-- Size All Windows Like This (0.4.0): every other window
-- takes this width/height; positions stay, snapped
-- followers reflow flush via their frame anchors.
function D.SizeAllMeterWindows(index)
  D.InitMeter()
  local src = windows[index]
  if not src then return false end
  local state = RefreshState(src)
  state.w, state.h = src.frame:GetWidth(),
    src.frame:GetHeight()
  if D.SizeAllWindows(D.DB().windows, index) == 0 then
    return false
  end
  for i, win in ipairs(windows) do
    local st = RefreshState(win)
    win.frame:SetSize(st.w, st.h)
    Layout(win)
    ApplyAppearance(win)
  end
  -- Equal widths can manufacture an overlap pile
  -- (BOTTOM/LEFT vs BOTTOM/RIGHT); heal before seat.
  D.CanonicalizeWindowAnchors(D.DB().windows)
  PositionWindows()
  dirty = true
  RenderAll()
  return true
end

-- Default Window Size (0.4.30): this window from its
-- Menu, every window from the mirror menus. Sizes reset
-- in Logic; frames resize in place, PositionWindows
-- re-seats absolute points unchanged and snapped
-- followers reflow flush via their frame anchors.
local function ApplyDefaultSizes()
  for _, win in ipairs(windows) do
    local st = RefreshState(win)
    win.frame:SetSize(st.w, st.h)
    Layout(win)
    ApplyAppearance(win)
  end
  PositionWindows()
  dirty = true
  RenderAll()
end
function D.DefaultMeterWindowSize(index)
  D.InitMeter()
  if not windows[index] then return false end
  if not D.ResetWindowToDefaultSize(D.DB(), index) then
    return false
  end
  ApplyDefaultSizes()
  return true
end
function D.DefaultAllMeterWindowSizes()
  D.InitMeter()
  if D.ResetAllWindowsToDefaultSize(D.DB()) == 0 then
    return false
  end
  ApplyDefaultSizes()
  return true
end

-- Solid dark own mode menu (family menu shape: black background,
-- cream entries, gold header, selected entry gold with a tick).
-- One shared menu; menuOwner is the window it edits. Entries
-- rebuilt on open from AvailableModes, so a mode whose enum is
-- missing on this client simply is not offered.
local function BuildModeMenu()
  modeMenu = CreateFrame("Frame", "IDATAModeMenu", UIParent,
    "BackdropTemplate")
  modeMenu:SetFrameStrata("DIALOG")
  modeMenu:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
  })
  modeMenu:SetBackdropColor(0, 0, 0, 0.95)
  modeMenu:SetBackdropBorderColor(0.85, 0.65, 0.25, 1)
  modeMenu:EnableMouse(true)
  -- Outside click closes (dropdown peer shape): catcher
  -- under the menu eats the first click elsewhere.
  menuCatcher = CreateFrame("Frame", nil, UIParent)
  menuCatcher:SetAllPoints(UIParent)
  menuCatcher:SetFrameStrata("DIALOG")
  menuCatcher:EnableMouse(true)
  menuCatcher:SetScript("OnMouseDown", HideModeMenu)
  menuCatcher:Hide()
  modeMenu:SetFrameLevel(menuCatcher:GetFrameLevel() + 10)
  -- Esc closes too.
  if UISpecialFrames then
    local listed = false
    for _, name in ipairs(UISpecialFrames) do
      if name == "IDATAModeMenu" then listed = true end
    end
    if not listed then
      UISpecialFrames[#UISpecialFrames + 1] = "IDATAModeMenu"
    end
  end
  modeMenu:SetScript("OnHide", function()
    if menuCatcher then menuCatcher:Hide() end
    menuOwner = nil
  end)
  menuBtns = {}
  -- Pool: Mode header + every mode + Session header + 2 sessions.
  for i = 1, #D.MODES + 19 do
    local btn = CreateFrame("Button", nil, modeMenu)
    btn:SetSize(216, 18)
    btn:SetPoint("TOPLEFT", modeMenu, "TOPLEFT", 4,
      -4 - (i - 1) * 18)
    local fs = btn:CreateFontString(nil, "OVERLAY",
      "GameFontNormal")
    fs:SetPoint("LEFT", btn, "LEFT", 6, 0)
    fs:SetJustifyH("LEFT")
    btn.label = fs
    local hi = btn:CreateTexture()
    hi:SetAllPoints(btn)
    hi:SetColorTexture(1, 0.85, 0.4, 0.16)
    btn:SetHighlightTexture(hi)
    menuBtns[i] = btn
  end
  HideModeMenu()
end

local function ToggleModeMenu(win)
  if not modeMenu then BuildModeMenu() end
  if modeMenu:IsShown() and menuOwner == win then
    HideModeMenu()
    return
  end
  menuOwner = win
  RefreshState(win)
  -- Menu model from Logic (0.2.0): Mode entries then Session
  -- entries, current choices starred, session greyed
  -- in Threat (which ignores it). One click each, John Proof.
  local model = D.MenuModel(win.state,
    Enum and Enum.DamageMeterType or nil, #windows,
    { includePets = D.DB().includePets,
      locked = D.DB().locked,
      plateEmblem = D.DB().plateEmblem,
      plateHolder = D.DB().plateHolder,
      platePct = D.DB().platePct,
      classIcons = D.DB().classIcons,
      roleOverride = D.DB().roleOverride,
      menuSections = D.DB().menuSections })
  for i, btn in ipairs(menuBtns) do
    local entry = model[i]
    if entry then
      btn:Show()
      if entry.kind == "header" then
        btn.label:SetText(entry.label)
        btn.label:SetTextColor(0.83, 0.69, 0.22) -- gold header
        btn:EnableMouse(false)
        btn:SetScript("OnClick", nil)
      elseif entry.kind == "section" then
        -- Collapsible category (0.4.42): gold heading,
        -- [-] open / [+] closed, click folds or unfolds and
        -- the menu reopens in place at its new height.
        btn:EnableMouse(true)
        btn.label:SetText(D.MenuSectionMarker(entry.open)
          .. entry.label)
        btn.label:SetTextColor(0.83, 0.69, 0.22)
        btn:SetScript("OnClick", function()
          local ok, err = pcall(function()
            D.ToggleMenuSection(D.DB(), entry.key)
            ToggleModeMenu(win) ToggleModeMenu(win)
          end)
          if not ok then HideModeMenu() error(err, 0) end
        end)
      else
        btn:EnableMouse(true)
        btn.label:SetText(D.MenuSelectedMarker(entry.selected)
          .. entry.label)
        if not entry.enabled then
          btn.label:SetTextColor(0.45, 0.45, 0.45)
        elseif entry.selected then
          btn.label:SetTextColor(1, 0.85, 0.25)
        else
          btn.label:SetTextColor(0.92, 0.90, 0.84) -- cream
        end
        btn:SetScript("OnClick", function()
         local ok, err = pcall(function()
          if not entry.enabled then return end
          if entry.kind == "settings" then
            HideModeMenu()
            if D.OpenSettings then D.OpenSettings() end
            return
          elseif entry.kind == "duplicate" then
            HideModeMenu()
            D.DuplicateMeterWindow(win.index)
            return
          elseif entry.kind == "sizeAll" then
            HideModeMenu()
            D.SizeAllMeterWindows(win.index)
            return
          elseif entry.kind == "defaultSize" then
            HideModeMenu()
            D.DefaultMeterWindowSize(win.index)
            return
          elseif entry.kind == "includePets" then
            D.SetIncludePets(not D.DB().includePets)
            ToggleModeMenu(win) ToggleModeMenu(win)
            return
          elseif entry.kind == "lock" then
            D.SetLocked(not D.DB().locked)
            ToggleModeMenu(win) ToggleModeMenu(win)
            return
          elseif entry.kind == "plateEmblem"
            or entry.kind == "plateHolder"
            or entry.kind == "platePct" then
            D.SetPlateOption(entry.kind,
              D.DB()[entry.kind] == false)
            ToggleModeMenu(win) ToggleModeMenu(win)
            return
          elseif entry.kind == "classIcons" then
            local db = D.DB()
            db.classIcons = db.classIcons == false
            if D.ApplyAppearance then
              D.ApplyAppearance()
            end
            ToggleModeMenu(win) ToggleModeMenu(win)
            return
          elseif entry.kind == "role" then
            D.SetRoleOverride(
              D.NextRoleOverride(D.DB().roleOverride))
            ToggleModeMenu(win) ToggleModeMenu(win)
            return
          elseif entry.kind == "hideOOC"
            or entry.kind == "hideSolo" then
            local fresh2 = RefreshState(win)
            fresh2[entry.kind] = not fresh2[entry.kind]
            D.ApplyWindowVisibility()
            if win.frame:IsShown() then
              ToggleModeMenu(win) ToggleModeMenu(win)
            else
              HideModeMenu()
            end
            return
          end
          local fresh = RefreshState(win)
          if entry.kind == "mode" then
            fresh.mode = entry.key
          else
            fresh.session = entry.key
          end
          win.scroll = 0 -- peer shape: change resets scroll
          if D.RefreshBroker then D.RefreshBroker() end
          if D.RefreshPanel then D.RefreshPanel() end
          HideModeMenu()
          dirty = true
          Render(win)
         end)
         if not ok then HideModeMenu() error(err, 0) end
        end)
      end
    else
      btn:Hide()
    end
  end
  -- Columns fit (0.4.40; single column whenever it
  -- fits 0.4.46): split down columns only when the
  -- entries genuinely overflow the screen height.
  local cols, rows, menuW, menuH = D.MenuColumns(
    #model, UIParent:GetWidth(), UIParent:GetHeight())
  for i, btn in ipairs(menuBtns) do
    if model[i] then
      local col = math.floor((i - 1) / rows)
      local row = (i - 1) % rows
      btn:ClearAllPoints()
      btn:SetPoint("TOPLEFT", modeMenu, "TOPLEFT",
        4 + col * D.MENU_COL_W, -4 - row * D.MENU_ROW_H)
    end
  end
  modeMenu:SetSize(menuW, menuH)
  modeMenu:ClearAllPoints()
  -- Auto-flip (0.4.13): downward from the Menu button as
  -- before, upward when downward would run off the screen
  -- bottom, clamped to both side edges -- peer dropdown
  -- shape, any window at any screen position. Mirror
  -- menus ride Blizzard ToggleDropDownMenu, which already
  -- flips and clamps itself.
  local aRight = win.menuBtn:GetRight()
  local aBottom = win.menuBtn:GetBottom()
  local aTop = win.menuBtn:GetTop()
  if aRight and aBottom and aTop then
    local left, top = D.MenuPlacement(aRight, aBottom,
      aTop, menuW, menuH,
      UIParent:GetWidth(), UIParent:GetHeight())
    modeMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
      left, top)
  else
    modeMenu:SetPoint("TOPRIGHT", win.menuBtn,
      "BOTTOMRIGHT", 0, -2)
  end
  menuCatcher:Show()
  modeMenu:Show()
end

-- Default anchor: bottom-right of centre, cascading so
-- duplicates never stack exactly.

-- Snap anchor seat lives in Logic (D.SnapAnchorPoint, FM
-- ANCHOR_POINTS shape): a snapped follower anchors to the
-- parent FRAME flush with the 2px gap, so dragging the parent
-- carries it; dragging the follower detaches it.

ScreenSize = function()
  return UIParent:GetWidth(), UIParent:GetHeight()
end

-- Place one window from its saved state: snapped to its
-- anchor window when valid, else its absolute point, else
-- the default cascading anchor.
local function PositionWindow(win)
  if win.dragging then return end
  local state = RefreshState(win)
  local other = state.anchor and windows[state.anchor.to]
  win.frame:ClearAllPoints()
  if state.anchor and other
    and D.AnchorValid(D.DB().windows, win.index) then
    local a = D.SnapAnchorPoint(state.anchor.side,
      state.anchor.align)
    win.frame:SetPoint(a[1], other.frame, a[2], a[3], a[4])
  elseif state.x and state.y then
    win.frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
      state.x, state.y)
  else
    local step = (win.index - 1) % 6
    win.frame:SetPoint("TOPLEFT", UIParent, "CENTER",
      40 + step * 24, -40 - step * 24)
  end
end
-- Placement final word for windows (copied IMOB
-- Bar.lua PLAYER_LOGOUT SaveOwn shape): a snapped
-- follower's saved x/y was its pre-snap drop point;
-- parent drags/resizes reflow it physically with no
-- point update, so anchor death (parent deleted,
-- canonicalize detach) teleported it to the stale
-- spot. Materialize every window's physical point;
-- the anchor still wins in PositionWindow, so this
-- is pure fallback truth.
local function MaterializePoints()
  for _, win in ipairs(windows) do
    local x, y = win.frame:GetLeft(), win.frame:GetTop()
    -- 0,0 is never a real top-left seat (top edge at
    -- the screen bottom): unshown-frame bogus geometry
    -- must not become the fallback point.
    if D.FiniteNumber(x) and D.FiniteNumber(y)
        and not (x == 0 and y == 0) then
      local st = RefreshState(win)
      st.x, st.y = x, y
    end
  end
end
D.MaterializeMeterPoints = MaterializePoints
-- Restore clamp (placement sweep 2026-12-30): saved
-- points seated verbatim, so a resolution/UI-scale
-- change stranded windows/chains off screen (panel
-- clamped on build, meters never did). A connected
-- chain that fits shifts whole by the overflow delta
-- (snap preserved, root point saved); a chain that
-- cannot fit clamps its root and detaches off-screen
-- followers to their clamped physical point (Show All
-- clamp-and-detach shape). Shown windows only: a
-- hidden follower hanging off must not drag the
-- visible strip.
local clampingChains = false
local function ClampChainsToScreen()
  if clampingChains then return end
  local sw, sh = ScreenSize()
  if not D.FiniteNumber(sw) or not D.FiniteNumber(sh)
      or sw <= 0 or sh <= 0 then
    return
  end
  clampingChains = true
  local done = {}
  for _, win in ipairs(windows) do
    if not done[win.index] then
      local members = D.ConnectedWindows(
        D.DB().windows, win.index)
      local left, right, top, bottom
      for _, i in ipairs(members) do
        done[i] = true
        local m = windows[i]
        if m and m.frame:IsShown() then
          local l, r = m.frame:GetLeft(), m.frame:GetRight()
          local t, b = m.frame:GetTop(), m.frame:GetBottom()
          if D.FiniteNumber(l) and D.FiniteNumber(r)
              and D.FiniteNumber(t) and D.FiniteNumber(b) then
            left = left and math.min(left, l) or l
            right = right and math.max(right, r) or r
            top = top and math.max(top, t) or t
            bottom = bottom and math.min(bottom, b) or b
          end
        end
      end
      if left then
        local dx, dy = 0, 0
        if left < 0 then dx = -left end
        if right + dx > sw then dx = sw - right end
        if bottom < 0 then dy = -bottom end
        if top + dy > sh then dy = sh - top end
        if (dx ~= 0 or dy ~= 0)
            and right - left <= sw
            and top - bottom <= sh then
          -- Shift the chain root (no valid anchor);
          -- followers ride their frame anchors.
          for _, i in ipairs(members) do
            local st = D.DB().windows[i]
            if st and not (st.anchor
                and D.AnchorValid(D.DB().windows, i)) then
              local m = windows[i]
              local x, y = m.frame:GetLeft(),
                m.frame:GetTop()
              if D.FiniteNumber(x) and D.FiniteNumber(y) then
                local fresh = RefreshState(m)
                fresh.x, fresh.y = x + dx, y + dy
              end
              break
            end
          end
          for _, i in ipairs(members) do
            if windows[i] then PositionWindow(windows[i]) end
          end
        elseif dx ~= 0 or dy ~= 0 then
          for _, i in ipairs(members) do
            local m = windows[i]
            if m and m.frame:IsShown() then
              local x, y = m.frame:GetLeft(),
                m.frame:GetTop()
              if D.FiniteNumber(x) and D.FiniteNumber(y) then
                local cx, cy = D.ClampRectToScreen(x, y,
                  m.frame:GetWidth(), m.frame:GetHeight(),
                  sw, sh)
                if cx ~= x or cy ~= y then
                  local st = RefreshState(m)
                  st.anchor = nil
                  st.x, st.y = cx, cy
                  PositionWindow(m)
                end
              end
            end
          end
        end
      end
    end
  end
  MaterializePoints()
  clampingChains = false
end
PositionWindows = function()
  for _, win in ipairs(windows) do PositionWindow(win) end
  ClampChainsToScreen()
end

-- Save a window's absolute point through the fresh DB table
-- (0.1.4 belt: captured state re-pointed, never orphaned).
local function SavePoint(win, x, y)
  local fresh = RefreshState(win)
  fresh.x, fresh.y = x, y
end

-- Dropped near another window's edge: snap to the nearest,
-- any of the four sides (0.2.1 widened catch, 0.3.1 many
-- windows). Returns true when snapped.
local function TrySnap(win)
  local f = win.frame
  local rect = { f:GetLeft(), f:GetRight(),
    f:GetTop(), f:GetBottom() }
  local others, blockers = {}, {}
  for _, other in ipairs(windows) do
    if other ~= win then
      local o = other.frame
      local entry = { index = other.index,
        rect = { o:GetLeft(), o:GetRight(),
          o:GetTop(), o:GetBottom() } }
      -- Hidden panels cannot be snapped to, but their
      -- seat still counts as occupied (Show All must
      -- never reveal a pile).
      blockers[#blockers + 1] = entry
      if other.frame:IsShown() then
        others[#others + 1] = entry
      end
    end
  end
  local sw, sh = ScreenSize()
  local to, side, align = D.BestSnap(rect, others,
    blockers, sw, sh)
  if not to then return false end
  local fresh = RefreshState(win)
  fresh.anchor = { to = to, side = side, align = align }
  if not D.AnchorValid(D.DB().windows, win.index) then
    fresh.anchor = nil
    return false
  end
  return true
end

BuildWindow = function(index)
  local state = D.DB().windows[index]
  frameSerial = frameSerial + 1
  local frame = CreateFrame("Frame",
    "IDATAMeter" .. frameSerial,
    UIParent, "BackdropTemplate")
  local look = D.AppearanceFor(D.DB(), index)
  local w, h = D.ClampMeterSize(state.w, state.h,
    look.barHeight)
  state.w, state.h = w, h
  local fresh = FreshState(index)
  fresh.w, fresh.h = w, h
  frame:SetSize(w, h)
  -- Positioned by PositionWindows once windows exist (a
  -- snapped window anchors to its parent window's frame).
  frame:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
  })
  frame:SetMovable(true)
  frame:SetResizable(true)
  if frame.SetResizeBounds then
    pcall(frame.SetResizeBounds, frame,
      D.METER_MIN_W, D.MeterMinHeight(look.barHeight),
      D.METER_MAX_W, D.MeterMaxHeight(look.barHeight))
  else
    if frame.SetMinResize then
      pcall(frame.SetMinResize, frame,
        D.METER_MIN_W, D.MeterMinHeight(look.barHeight))
    end
    if frame.SetMaxResize then
      pcall(frame.SetMaxResize, frame,
        D.METER_MAX_W, D.MeterMaxHeight(look.barHeight))
    end
  end
  frame:EnableMouse(true)
  -- Screen clamp (peer shape): a window cannot be dragged
  -- off-screen. SetUserPlaced(false): named frames otherwise
  -- get client layout-local restore that fights addon layout
  -- (ForeverMeter MakeWindow trap, adopted).
  frame:SetClampedToScreen(true)
  if frame.SetUserPlaced then frame:SetUserPlaced(false) end
  -- Drag handlers live on the header Button below (0.2.0 peer
  -- shape). 0.1.9 registered drag on the whole frame, but the
  -- surfaces that look grabbable -- big Mode/Current buttons,
  -- close, bar rows -- are children eating the mouse first;
  -- only bare transparent body dragged, so Thaxtin read it as
  -- "no drag" until a grab landed there and it snapped. The
  -- dark title strip is now the obvious handle, full width.
  -- Own unprotected frames: move/resize work in combat.
  -- Dragging a snapped follower detaches it; dragging the
  -- parent carries the follower via its frame anchor.
  local win -- forward: handlers read win.index live, so a
  -- removal shifting indices never orphans a handler
  local function OnHeaderDragStart()
    if D.DB().locked then return end
    if win then win.dragging = true end
    -- Dragged panel rides above its neighbours (bar
    -- layering lesson: same-level panels hide under
    -- each other on overlap).
    if frame.Raise then frame:Raise() end
    -- Deferred detach (placement sweep): re-seat the
    -- frame absolute for StartMoving but keep the saved
    -- anchor until drop -- a drag interrupted by
    -- auto-hide/logout/lock-toggle used to lose the
    -- seat before the drop was known.
    if win and RefreshState(win).anchor then
      local x, y = frame:GetLeft(), frame:GetTop()
      if x and y then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
      end
    end
    frame:StartMoving()
  end
  local function OnHeaderDragStop()
    if win then win.dragging = false end
    frame:StopMovingOrSizing()
    -- Locked grab is a no-op end to end: drag start never
    -- moved it, so drag stop must not save/snap/reposition
    -- either (03:27 live: grabbing while locked made the
    -- stack disappear).
    if D.DB().locked then
      PositionWindows() -- restore the seat, save nothing
      return
    end
    if frame.SetUserPlaced then frame:SetUserPlaced(false) end
    if not win then return end
    local x, y = frame:GetLeft(), frame:GetTop()
    if not x or not y then
      PositionWindows()
      return
    end
    if x and y then
      local sw, sh = ScreenSize()
      x, y = D.ClampRectToScreen(x, y,
        frame:GetWidth(), frame:GetHeight(), sw, sh)
      frame:ClearAllPoints()
      frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
      SavePoint(win, x, y)
    end
    -- Snap to the other window when dropped against its edge;
    -- otherwise the detach/absolute point stands. Either way
    -- the saved state is what a reload lands on. (Snap itself
    -- live-proved 0.1.9: Thaxtin "wait just snapped".)
    if not TrySnap(win) then
      RefreshState(win).anchor = nil
    end
    PositionWindows()
    dirty = true
  end

  win = {
    index = index, state = state, frame = frame,
    rows = {}, visibleRows = D.METER_DEFAULT_ROWS,
    scroll = 0, totalRows = 0, rowExtra = 0,
    look = look,
    barHeight = D.ClampBarHeight(look.barHeight),
    classIcons = D.DB().classIcons,
  }

  -- Header strip (0.2.0, ForeverMeter MakeWindow shape): one
  -- 18px dark strip, title left, small dark Menu/Reset/X right.
  -- The header Button is the drag surface; its children are
  -- only the two small buttons, so the strip reads as the
  -- handle. Hover highlight + tooltip for discoverability.
  local header = CreateFrame("Button", nil, frame)
  header:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
  header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
  header:SetHeight(D.METER_HEADER_H - 2)
  header:RegisterForDrag("LeftButton")
  header:RegisterForClicks("LeftButtonUp")
  header:SetScript("OnDragStart", OnHeaderDragStart)
  header:SetScript("OnDragStop", OnHeaderDragStop)
  local headerHi = header:CreateTexture(nil, "HIGHLIGHT")
  headerHi:SetAllPoints(header)
  headerHi:SetColorTexture(1, 0.85, 0.4, 0.12)
  D.HoverTooltip(header, "ANCHOR_TOP", function(tooltip)
    -- Exact SOP drag hint (sections 19/28), same words
    -- as minimap/bar; purpose line stays IDATA's own.
    tooltip:SetText("Left click and hold: drag")
    tooltip:AddLine(
      "Moves this window. Menu picks the mode and "
      .. "session, or duplicates this window. Drag "
      .. "against another window to snap them together.",
      0.9, 0.9, 0.9)
  end)
  -- Menu button is the sole window-menu entry (0.4.36,
  -- Thaxtin 04:24 EST): no right-click duplicate on the
  -- window. Minimap/Titan right-click menus unchanged.
  win.header = header
  win.headerBg = header:CreateTexture(nil, "BACKGROUND")
  win.headerBg:SetAllPoints(header)

  -- Small dark header buttons (peer MakeHeaderButton shape):
  -- grey backdrop, black border, small font, gold on hover.
  local function HeaderButton(text, width)
    local btn = CreateFrame("Button", nil, header,
      "BackdropTemplate")
    btn:SetSize(width, D.METER_HEADER_BTN_H)
    btn:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
    })
    btn:SetBackdropColor(0.25, 0.25, 0.25, 0.9)
    btn:SetBackdropBorderColor(0, 0, 0, 1)
    btn:SetNormalFontObject("GameFontHighlightSmall")
    btn:SetHighlightFontObject("GameFontNormalSmall")
    btn:SetText(text)
    return btn
  end
  local close = HeaderButton("X", D.METER_CLOSE_W)
  close:SetPoint("RIGHT", header, "RIGHT", -2, 0)
  close:SetScript("OnClick", function()
    D.RemoveMeterWindow(win.index)
  end)
  -- Reset beside Menu (0.2.2, peer 38x14; order Menu, Reset,
  -- X -- X stays far right). Honest tooltip: the reset is
  -- global to Blizzard's sessions, never a surprise.
  win.resetBtn = HeaderButton("Reset", D.METER_RESET_W)
  win.resetBtn:SetPoint("RIGHT", close, "LEFT", -2, 0)
  win.resetBtn:SetScript("OnClick", function()
    D.ResetMeterData()
  end)
  D.HoverTooltip(win.resetBtn, "ANCHOR_TOP",
    function(tooltip)
      tooltip:SetText("Reset meter data")
      tooltip:AddLine(
        "Clears current and overall, every window.",
        0.9, 0.9, 0.9)
    end)
  win.menuBtn = HeaderButton("Menu", D.METER_MENU_W)
  win.menuBtn:SetPoint("RIGHT", win.resetBtn, "LEFT", -2, 0)
  win.menuBtn:SetScript("OnClick", function()
    ToggleModeMenu(win)
  end)

  win.titleText = header:CreateFontString(nil, "OVERLAY",
    "GameFontNormalSmall")
  win.titleText:SetPoint("LEFT", header, "LEFT", 4, 0)
  win.titleText:SetPoint("RIGHT", win.menuBtn, "LEFT", -4, 0)
  win.titleText:SetJustifyH("LEFT")
  win.titleText:SetWordWrap(false)
  win.titleText:SetTextColor(1, 0.82, 0)
  win.titleText:SetShadowOffset(1, -1)
  win.titleText:SetShadowColor(0, 0, 0, 1)

  -- Resize grip, bottom-right corner, always visible (0.1.9,
  -- ForeverMeter grip shape): peer grabber texture + highlight
  -- on hover, full alpha whatever the body opacity, tooltip so
  -- the affordance reads at a glance (John Proof).
  local grip = CreateFrame("Button", nil, frame)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
  grip:SetFrameLevel(frame:GetFrameLevel() + 10)
  grip:SetAlpha(1)
  grip:SetNormalTexture(
    "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture(
    "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:RegisterForDrag("LeftButton")
  D.HoverTooltip(grip, "ANCHOR_TOP", function(tooltip)
    tooltip:SetText("Left click and hold: drag")
    tooltip:AddLine(
      "Resizes this window; connected windows follow.",
      0.9, 0.9, 0.9)
  end)
  -- Manual cursor-follow sizing (peer plumbing): StartSizing
  -- fires no OnMouseUp on this client, so the old
  -- OnMouseDown/OnMouseUp grip could never finish a resize
  -- (Thaxtin live: "cant resize anything"). Drag events are
  -- the reliable route: pin the top-left corner absolute,
  -- follow the cursor each frame, clamp to meter bounds and
  -- screen edges, write size through the fresh DB table live.
  local sizing = false
  -- Connected resize (0.4.31): the grip's new width AND
  -- height land on every window in the snap-connected
  -- chain, live during the drag, so the whole connected
  -- block grows/shrinks together and snapped followers
  -- reflow flush via their frame anchors. Each member
  -- clamps to its own bar height's bounds. Unconnected
  -- windows untouched; locked never reaches here (grip
  -- hidden and drag-start refused while locked).
  local function ApplyConnectedSize(nw, nh)
    local db = D.DB()
    D.ResizeConnectedWindows(db.windows, win.index, nw, nh)
    for _, i in ipairs(
        D.ConnectedWindows(db.windows, win.index)) do
      local member = windows[i]
      if member then
        local cw, ch = D.ClampMeterSize(nw, nh,
          member.barHeight)
        member.frame:SetSize(cw, ch)
        local st = RefreshState(member)
        st.w, st.h = cw, ch
        Layout(member)
      end
    end
    dirty = true
  end
  local function FollowCursor()
    if not sizing then return end
    local left, top = frame:GetLeft(), frame:GetTop()
    if not left or not top then return end
    local cx, cy = GetCursorPosition()
    local scale = frame:GetEffectiveScale() or 1
    if scale <= 0 then scale = 1 end
    local sw, sh = ScreenSize()
    local nw, nh = D.ResizeSize(left, top,
      cx / scale, cy / scale, sw, sh, win.barHeight)
    ApplyConnectedSize(nw, nh)
  end
  grip:SetScript("OnDragStart", function()
    if D.DB().locked then return end
    if frame.Raise then frame:Raise() end
    local left, top = frame:GetLeft(), frame:GetTop()
    if not left or not top then return end
    sizing = true
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    grip:SetScript("OnUpdate", FollowCursor)
  end)
  grip:SetScript("OnDragStop", function()
    if not sizing then return end
    sizing = false
    grip:SetScript("OnUpdate", nil)
    local sw, sh = D.ClampMeterSize(
      frame:GetWidth(), frame:GetHeight(), win.barHeight)
    ApplyConnectedSize(sw, sh)
    local x, y = frame:GetLeft(), frame:GetTop()
    if x and y then SavePoint(win, x, y) end
    -- Re-apply snap anchor / absolute point after sizing (a
    -- snapped follower re-seats against its parent; a resized
    -- parent carries its follower with it). Whole chain
    -- reflows flush at the new shared width/height.
    -- Equalized widths can pile BOTTOM/LEFT against
    -- BOTTOM/RIGHT; heal overlaps before seating.
    D.CanonicalizeWindowAnchors(D.DB().windows)
    PositionWindows()
    dirty = true
    RenderAll()
  end)
  -- Hide mid-resize (auto-hide transition): end the
  -- sizing state and re-seat the anchor, or the frame
  -- stayed pinned absolute with sizing stuck on.
  frame:SetScript("OnHide", function()
    -- Hide mid-drag (combat auto-hide): the saved
    -- anchor stands (deferred detach); clear the drag
    -- flag and re-seat so reshow lands on the seat,
    -- not the absolute mid-drag point (panel audit).
    if win and win.dragging then
      win.dragging = false
      frame:StopMovingOrSizing()
      PositionWindows()
    end
    if sizing then
      sizing = false
      grip:SetScript("OnUpdate", nil)
      PositionWindows()
    end
  end)
  win.grip = grip

  -- Locked indicator (0.4.12, Thaxtin 02:59 EST): when
  -- locked the resize grip disappears, so a lock sits in
  -- title heading instead -- locked reads at a glance. Shown only while
  -- locked (ApplyAppearance), all windows.
  -- Art (0.4.17, Thaxtin 03:13 EST): the familiar gold
  -- padlock, transparent around it -- only the lock
  -- shows, no dark backing square. PetBattle-LockIcon
  -- is the in-game gold lock peer addons use for locked
  -- frames/items; crop to its glyph (peer texcoords).
  -- Header lock (0.4.18, Thaxtin 03:16 EST "put the lock
  -- in the title heading", left of Menu): 14px in the 18px
  -- header strip, clear of bars and title (title right
  -- edge re-anchors in ApplyAppearance). Window default
  -- stays five rows -- no spare row needed.
  local lockIcon = CreateFrame("Frame", nil, header)
  lockIcon:SetSize(14, 14)
  lockIcon:SetPoint("RIGHT", win.menuBtn, "LEFT", -3, 0)
  lockIcon:SetFrameLevel(frame:GetFrameLevel() + 10)
  lockIcon:SetAlpha(1)
  local lockTex = lockIcon:CreateTexture(nil, "OVERLAY")
  lockTex:SetAllPoints(lockIcon)
  lockTex:SetTexture(
    "Interface\\PetBattles\\PetBattle-LockIcon")
  lockTex:SetTexCoord(0.0546875, 0.9453125,
    0.0703125, 0.9453125)
  lockIcon:EnableMouse(true)
  D.HoverTooltip(lockIcon, "ANCHOR_TOP",
    function(tooltip)
      tooltip:SetText(
        "Windows locked -- unlock in the Menu")
    end)
  lockIcon:Hide()
  win.lockIcon = lockIcon

  -- Scrollbar track/thumb (0.2.3): right edge below header,
  -- stopping above the grip so the two never fight. Hidden
  -- until overflow (UpdateScrollbar). Mouse disabled.
  local track = CreateFrame("Frame", nil, frame)
  track:SetWidth(D.METER_SCROLLBAR_W)
  track:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1,
    -D.METER_HEADER_H - 1)
  track:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 18)
  track:SetFrameLevel(frame:GetFrameLevel() + 5)
  track:EnableMouse(false)
  local trackBg = track:CreateTexture(nil, "BACKGROUND")
  trackBg:SetAllPoints(track)
  trackBg:SetColorTexture(0, 0, 0, 0.45)
  win.scrollThumb = track:CreateTexture(nil, "OVERLAY")
  win.scrollThumb:SetWidth(D.METER_SCROLLBAR_W)
  win.scrollThumb:SetColorTexture(0.85, 0.65, 0.25, 0.9)
  win.scrollTrack = track
  track:Hide()
  win.scrollThumb:Hide()

  -- Wheel scrolls rows (0.2.3, peer body-wheel shape, 1
  -- row/notch). Header wheel scrolls too -- peer cycles mode
  -- there, rejected: surprise flips while aiming to scroll.
  local function OnWheel(_, delta)
    local nextScroll = D.ScrollWheel(win.scroll, delta,
      win.totalRows, win.visibleRows)
    if nextScroll ~= win.scroll then
      win.scroll = nextScroll
      dirty = true
      Render(win)
    end
  end
  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", OnWheel)
  header:EnableMouseWheel(true)
  header:SetScript("OnMouseWheel", OnWheel)

  frame:SetScript("OnSizeChanged", function()
    Layout(win)
    dirty = true
  end)

  ApplyOpacity(win)
  Layout(win)
  ApplyAppearance(win)
  if state.shown ~= false then
    frame:Show() -- John Proof default: on, zero setup
  else
    frame:Hide()
  end
  return win
end

-- Retry-safe (gone-after-reload): windows[1] standing
-- used to mean "initialized", so a build error partway
-- left the rest unbuilt and the event frame uncreated
-- forever. The flag lands only at the end; a retry
-- builds just the missing windows and wires events
-- once. Visibility applies BEFORE positioning: frames
-- build shown, so the chain clamp counted auto-hidden
-- (Hide When Solo / Out of Combat) windows in its
-- bbox and could shift/detach the visible chain --
-- the Show All visibility-before-clamp lesson, at init.
local meterInitialized, meterEv = false, nil
function D.InitMeter()
  if meterInitialized then return end
  for i = 1, #D.DB().windows do
    if not windows[i] then windows[i] = BuildWindow(i) end
  end
  D.ApplyWindowVisibility()
  PositionWindows() -- saved points / snap anchor, as left
  D.ApplyWindowVisibility()
  if meterEv then meterInitialized = true return end
  local ev = CreateFrame("Frame")
  meterEv = ev
  local function reg(event) pcall(ev.RegisterEvent, ev, event) end
  reg("DAMAGE_METER_CURRENT_SESSION_UPDATED")
  reg("DAMAGE_METER_COMBAT_SESSION_UPDATED")
  reg("DAMAGE_METER_RESET")
  reg("ADDON_RESTRICTION_STATE_CHANGED")
  reg("UNIT_THREAT_LIST_UPDATE")
  reg("UNIT_THREAT_SITUATION_UPDATE")
  reg("PLAYER_TARGET_CHANGED")
  reg("PLAYER_REGEN_ENABLED")
  reg("PLAYER_REGEN_DISABLED")
  reg("UNIT_SPELLCAST_SUCCEEDED")
  reg("ENCOUNTER_START")
  reg("GROUP_ROSTER_UPDATE")
  -- Loot Rolls (0.4.37): peer event set; unknown names
  -- pcall-refused, CHAT_MSG_LOOT is the backup refresh.
  reg("START_LOOT_ROLL")
  reg("CANCEL_LOOT_ROLL")
  reg("LOOT_HISTORY_ROLL_CHANGED")
  reg("LOOT_HISTORY_ROLL_COMPLETE")
  reg("LOOT_ROLLS_COMPLETE")
  reg("LOOT_HISTORY_ENCOUNTER_ADDED")
  reg("CHAT_MSG_LOOT")
  -- Placement final word + display change re-clamp
  -- (placement sweep 2026-12-30).
  reg("PLAYER_LOGOUT")
  reg("DISPLAY_SIZE_CHANGED")
  reg("UI_SCALE_CHANGED")
  -- Seed historical Deaths recaps before any feign mark
  -- can exist: already-counted entries stay counted.
  pcall(ScanDeaths)
  BaselineLootLog() -- session log starts empty at login
  ev:SetScript("OnEvent", function(_, event, unit, _, spellID)
    dirty = true
    if event == "PLAYER_LOGOUT" then
      MaterializePoints()
    elseif event == "DISPLAY_SIZE_CHANGED"
        or event == "UI_SCALE_CHANGED" then
      PositionWindows()
    end
    if event == "PLAYER_REGEN_ENABLED"
      or event == "PLAYER_REGEN_DISABLED"
      or event == "GROUP_ROSTER_UPDATE" then
      D.ApplyWindowVisibility()
    end
    local now = GetTime and GetTime() or 0
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
      -- Peer shape: secret spellID bail (comparing one
      -- throws); group units only; GUID/name readable.
      if not D.Readable(spellID)
        or spellID ~= D.FEIGN_SPELL_ID then return end
      if type(unit) ~= "string"
        or not (unit == "player"
          or unit:match("^party%d$")
          or unit:match("^raid%d+$")) then return end
      local guid = UnitGUID and UnitGUID(unit)
      if not D.Readable(guid) then guid = nil end
      local name = UnitName and UnitName(unit)
      if not D.Readable(name) then name = nil end
      D.MarkFeign(deathCache, guid, name, unit, now)
    elseif event == "PLAYER_REGEN_DISABLED"
      or event == "ENCOUNTER_START" then
      -- New segment: stale marks would mis-filter real
      -- deaths (peer clear). History stays for entries
      -- first seen secret during the window.
      D.EndFeignMarks(deathCache, now)
    elseif event == "GROUP_ROSTER_UPDATE" then
      D.EndFeignMarks(deathCache, now, function(m)
        return m.unit ~= nil
          and not (UnitExists and UnitExists(m.unit))
      end)
    end
  end)

  -- 0.2s coalesced redraw tick; events only set the dirty flag.
  local elapsed = 0
  ev:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed >= 0.2 then
      elapsed = 0
      if dirty or (UnitAffectingCombat
        and UnitAffectingCombat("player")) then
        dirty = false
        if not testDisplay then pcall(ScanDeaths) end
        RenderAll()
      end
    end
  end)
  dirty = true
  meterInitialized = true
end
