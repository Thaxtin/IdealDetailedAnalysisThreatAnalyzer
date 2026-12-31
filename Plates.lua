-- Ideal Detailed Analysis & Threat Analyzer (IDATA) plate leg: blind scaled % + holder name right of the bar,
-- crossed-swords emblem top centre of the plate (0.4.0).
-- Holder parented to the
-- plate ROOT (never UnitFrame regions — IMAGE alpha-suppresses
-- those), geometry anchored to UnitFrame.healthBar, whose geometry
-- equals IMAGE's bar geometry. Nothing written onto Blizzard frames.

local D = IDATA

-- Warning sound playback (0.4.38): verified bell kit id,
-- Master channel (SOP26 canonical shape), pcall so a
-- missing sound never
-- errors a plate refresh. Preview plays regardless of the
-- enable tick; transitions check it in the decision.
function D.PlayWarningSound(key)
  local def = D.WarningSoundDef(key)
  if not def or not PlaySound then return false end
  local id = def.id
  return pcall(PlaySound, id, "Master")
end
local warnPrevLevel, warnLastPlayed = 0, nil
local warnLastPlayedLevel = nil
local kits = setmetatable({}, { __mode = "k" }) -- plate -> kit
local plates = {} -- unit -> plate

local COLOUR = {
  neutral = { 0.9, 0.9, 0.9 }, green = { 0.2, 0.9, 0.2 },
  yellow = { 1, 0.85, 0 }, red = { 1, 0.25, 0.25 },
  blue = { 0.35, 0.6, 1 },
}
-- Crossed swords (0.4.0, peer-proven): Classic combat
-- glyph cell of UI-StateIcon (IMAGE family precedent;
-- ElvUI/Grid2/BBF Forever), desaturated so the band
-- vertex colour tints true. Unknown "?" is a second
-- texture toggled by visibility (texcoord state never
-- leaks across a texture swap).
local SWORDS_TEX = "Interface\\CharacterFrame\\UI-StateIcon"
local SWORDS_COORDS = { 0.546875, 0.921875, 0.0703125,
  0.4453125 }
local ICON_UNKNOWN = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Outlined plate text (peer shape): reads over bright ground and
-- beside the level box; shadow kept under the outline.
local function Outline(fs)
  local path, size = fs:GetFont()
  if path and size then
    pcall(fs.SetFont, fs, path, size, "OUTLINE")
  end
  fs:SetShadowOffset(1, -1)
  fs:SetShadowColor(0, 0, 0, 1)
end

local function MakeKit(plate)
  local holder = CreateFrame("Frame", nil, plate)
  holder:SetFrameLevel((plate:GetFrameLevel() or 0) + 10)
  holder:EnableMouse(false)
  holder:SetSize(1, 1)

  local pct = holder:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  Outline(pct)
  pct:SetJustifyH("LEFT")
  pct:Hide()

  local who = holder:CreateFontString(nil, "OVERLAY",
    "GameFontNormalSmall")
  Outline(who)
  who:SetJustifyH("LEFT")
  who:Hide()

  local icon = CreateFrame("Frame", nil, holder)
  -- 36px (0.4.34, Thaxtin 04:14 EST dungeon: red swords
  -- visible but small; 1.5x the old 24). Bottom anchor
  -- unchanged, so it grows upward clear of the plate;
  -- tex/unknown/secret layers SetAllPoints follow.
  icon:SetSize(36, 36)
  icon:EnableMouse(false)
  local tex = icon:CreateTexture(nil, "OVERLAY")
  tex:SetAllPoints(icon)
  tex:SetTexture(SWORDS_TEX)
  tex:SetTexCoord(SWORDS_COORDS[1], SWORDS_COORDS[2],
    SWORDS_COORDS[3], SWORDS_COORDS[4])
  if tex.SetDesaturated then tex:SetDesaturated(true) end
  icon.tex = tex
  local unknown = icon:CreateTexture(nil, "OVERLAY")
  unknown:SetAllPoints(icon)
  unknown:SetTexture(ICON_UNKNOWN)
  unknown:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  unknown:Hide()
  icon.unknown = unknown
  -- Secret-band alpha layers (0.4.32, Sexy Nameplates peer
  -- shape): separate frames so each alpha is engine-driven
  -- from a secret the Lua side never reads -- yellow frame
  -- alpha from the secret status (0 hides, 1+ clamps full),
  -- red frame alpha from the secret isTanking boolean on top.
  local function SecretLayer(colour)
    local layer = CreateFrame("Frame", nil, icon)
    layer:SetAllPoints(icon)
    layer:EnableMouse(false)
    local lt = layer:CreateTexture(nil, "OVERLAY")
    lt:SetAllPoints(layer)
    lt:SetTexture(SWORDS_TEX)
    lt:SetTexCoord(SWORDS_COORDS[1], SWORDS_COORDS[2],
      SWORDS_COORDS[3], SWORDS_COORDS[4])
    if lt.SetDesaturated then lt:SetDesaturated(true) end
    lt:SetVertexColor(colour[1], colour[2], colour[3])
    layer:Hide()
    return layer
  end
  icon.secretYellow = SecretLayer(COLOUR.yellow)
  icon.secretRed = SecretLayer(COLOUR.red)
  icon:Hide()

  return { holder = holder, pct = pct, who = who, icon = icon }
end

local function AnchorKit(kit, plate)
  local bar = plate.UnitFrame and plate.UnitFrame.healthBar
  local anchor = bar or plate
  kit.pct:ClearAllPoints()
  kit.pct:SetPoint("LEFT", anchor, "RIGHT",
    D.PlateLabelOffset(), 2)
  -- Offset clears IMAGE level box (Logic.PlateLabelOffset). Holder
  -- stacked under the %: anchoring to secret text can be
  -- refused, so both strings side-anchor to the bar, never each other.
  kit.who:ClearAllPoints()
  kit.who:SetPoint("TOPLEFT", anchor, "RIGHT",
    D.PlateLabelOffset(), -9)
  -- Crossed swords top centre of the plate (Thaxtin
  -- 0.4.0), raised clear above the debuff-dot row
  -- (0.4.35, Thaxtin 04:18 EST dungeon: dots sat on
  -- top, swords inside them). Beacon peer shape: icon
  -- BOTTOM to plate TOP plus a debuff-row gap. Bottom
  -- at bar TOP +44 clears name line + dot row; 36px
  -- emblem spans +44..+80, layered icons follow.
  kit.icon:ClearAllPoints()
  kit.icon:SetPoint("BOTTOM", anchor, "TOP", 0, 44)
end

local function HideKit(kit)
  kit.pct:Hide()
  kit.who:Hide()
  kit.icon:Hide()
end

-- Holder name: blind in instances (grey), class colour only
-- from a readable class token. "YOU" from guarded band, never
-- UnitIsUnit. Peer shape (Nameplate ToT/Senpai/Sexy): the name
-- goes unread into SetText on this dedicated string, cleared
-- first so a sealed name and plain "YOU" never contaminate
-- each other (NKThreat ClearText shape).
local function UpdateHolder(kit, unit, db, you)
  if db.plateHolder == false then
    kit.who:Hide()
    return
  end
  if you then
    if kit.who.ClearText then pcall(kit.who.ClearText, kit.who) end
    kit.who:SetText("YOU")
    kit.who:SetTextColor(1, 0.25, 0.25)
    kit.who:Show()
    return
  end
  local holderUnit = unit .. "target"
  local name = UnitName(holderUnit)
  if name == nil then
    kit.who:Hide()
    return
  end
  if kit.who.ClearText then pcall(kit.who.ClearText, kit.who) end
  local ok = pcall(kit.who.SetText, kit.who, name)
  if not ok then
    kit.who:Hide()
    return
  end
  local _, classToken = UnitClass(holderUnit)
  -- Guard BEFORE any comparison (0.4.32 dungeon fault): in an
  -- instance the class token is secret, and comparing a secret
  -- to "PET" throws -- that throw, swallowed per plate, was
  -- blanking the holder name and the swords together while
  -- the % (rendered above it) showed fine.
  local classReadable = D.Readable(classToken)
  local cc = classReadable and RAID_CLASS_COLORS
    and RAID_CLASS_COLORS[classToken]
  -- Pet holder wears neutral grey (0.4.0), never a class
  -- colour the client invents for it; readable evidence only.
  local guid = UnitGUID and UnitGUID(holderUnit)
  local isPet = (D.Readable(guid)
      and guid:sub(1, 4) == "Pet-")
    or (classReadable and classToken == "PET")
  if isPet then
    kit.who:SetTextColor(D.PET_COLOUR[1],
      D.PET_COLOUR[2], D.PET_COLOUR[3])
  elseif cc then
    kit.who:SetTextColor(cc.r, cc.g, cc.b)
  else
    kit.who:SetTextColor(0.75, 0.75, 0.75)
  end
  kit.who:Show()
end

-- Warning icon: band-driven, role-inverted. Secret band: tank
-- keeps the "?" honesty state; DPS/healer get alpha-layer
-- swords (Sexy Nameplates peer route -- yellow alpha from the
-- secret status, red alpha from the secret isTanking boolean,
-- both handed untouched to engine sinks; no curve route).
-- isTanking/status here are blind: nil-checks and sinks only.
local function UpdateIcon(kit, unit, db, bandReadable,
    bandSecret, isTanking, status, hasPct)
  local isTank = D.PlayerIsTank()
  local otherTank = false
  if isTank and bandReadable and bandReadable <= 1 then
    otherTank = D.OtherTankHolds(unit)
  end
  local engaged = false
  if bandSecret and isTank then engaged = D.MobEngaged(unit) end
  local state = D.IconState(bandReadable, {
    isTank = isTank, otherTank = otherTank,
    engaged = engaged, bandSecret = bandSecret,
    hasPct = hasPct,
  })
  if state == "hidden" or db.plateEmblem == false then
    kit.icon:Hide()
    return state
  end
  kit.icon.tex:Hide()
  kit.icon.unknown:Hide()
  kit.icon.secretYellow:Hide()
  kit.icon.secretRed:Hide()
  if state == "unknown" then
    kit.icon.unknown:SetVertexColor(1, 0.85, 0)
    kit.icon.unknown:Show()
  elseif state == "secret" then
    -- Yellow under, red over: band 0 -> both invisible,
    -- band 1 -> yellow, band 2/3 -> red covers yellow.
    local okY = pcall(kit.icon.secretYellow.SetAlpha,
      kit.icon.secretYellow, status)
    if okY then kit.icon.secretYellow:Show() end
    if isTanking ~= nil
      and kit.icon.secretRed.SetAlphaFromBoolean then
      local okR = pcall(
        kit.icon.secretRed.SetAlphaFromBoolean,
        kit.icon.secretRed, isTanking)
      if okR then kit.icon.secretRed:Show() end
    end
    if not okY then
      -- Alpha sink refused: honesty "?" beats a blank plate.
      kit.icon.unknown:SetVertexColor(1, 0.85, 0)
      kit.icon.unknown:Show()
    end
  else
    local c = COLOUR[state] or COLOUR.neutral
    kit.icon.tex:SetVertexColor(c[1], c[2], c[3])
    kit.icon.tex:Show()
  end
  kit.icon:Show()
  return state
end

local function UpdatePlate(unit, plate)
  local kit = kits[plate]
  if not kit then return end
  -- Enemy plates only; guarded reads, secret = leave hidden.
  local canAttack = UnitCanAttack and UnitCanAttack("player", unit)
  local dead = UnitIsDead and UnitIsDead(unit)
  if (D.Readable(canAttack) and not canAttack)
    or (D.Readable(dead) and dead) then
    HideKit(kit)
    return 0
  end

  local band = UnitThreatSituation("player", unit)
  local bandSecret = D.IsSecret(band)
  local bandReadable = D.Readable(band) and band or nil

  -- Blind %: scaledPercentage handed untouched to the engine.
  -- Nil-check only; never read, compared, stored, or thresholded.
  -- isTanking/status captured blind for the secret-band alpha
  -- layers; nil-checks and engine sinks only, never read.
  local isTanking, status, scaledPct =
    UnitDetailedThreatSituation("player", unit)
  local hasPct = scaledPct ~= nil

  local show, colourKey, you =
    D.LabelState(bandReadable, bandSecret, hasPct)
  if not show then
    HideKit(kit)
    return 0
  end

  AnchorKit(kit, plate)
  local db = D.DB()

  if hasPct and db.platePct ~= false then
    local ok = pcall(kit.pct.SetFormattedText, kit.pct,
      "%.0f%%", scaledPct)
    if ok then
      local c = COLOUR[colourKey] or COLOUR.neutral
      kit.pct:SetTextColor(c[1], c[2], c[3])
      kit.pct:Show()
    else
      kit.pct:Hide()
    end
  else
    kit.pct:Hide()
  end

  -- Holder and icon isolated (0.4.32): one leg's secret
  -- surprise must never blank the other -- the dungeon fault
  -- was exactly that, a throw in the holder path killing the
  -- swords below it on every plate.
  pcall(UpdateHolder, kit, unit, db, you)
  local okIcon, state = pcall(UpdateIcon, kit, unit, db,
    bandReadable, bandSecret, isTanking, status, hasPct)
  -- Sounds only while the emblem leg is on: unticking the
  -- swords silences their voice too.
  if db.plateEmblem == false then return 0 end
  return okIcon and D.WarningLevel(state) or 0
end

local dirty = true
local refreshCount, lastError = 0, nil
function D.RefreshPlates() dirty = true end
-- Copied: identity resync from Dino Nameplates Forever
-- DNP_RefreshForeverVisiblePlates/DNP_GetForeverUnitForPhysicalPlate:
-- Blizzard rebuilds/recycles physical plates in-place (friendly
-- plate toggle on group join) without NAME_PLATE_UNIT_ADDED, so a
-- cached unit->plate map points at stale/hidden plates. Rebind
-- from C_NamePlate identity every refresh; hide orphan kits.
local enumCount, unitCount, plateCount = 0, 0, 0
local function BindPlate(unit, plate, seen)
  if not (unit and plate) then return end
  local forbidden = plate.IsForbidden and plate:IsForbidden()
  if D.Readable(forbidden) and forbidden then return end
  plates[unit] = plate; seen[unit] = true
  if not kits[plate] then kits[plate] = MakeKit(plate) end
end
-- Copied: Dino DNP_GetForeverUnitForPhysicalPlate token resolve:
-- plate's own token verified by identity, else identity scan.
local function UnitForPlate(plate)
  if plate.explicitUnitToken
    or plate.explicitEnemyFrameOptions then return nil end
  local token = plate.namePlateUnitToken or plate.unitToken
  if D.Readable(token) and type(token) == "string"
    and token:match("^nameplate%d+$")
    and C_NamePlate.GetNamePlateForUnit(token) == plate then
    return token
  end
  for i = 1, 40 do
    local unit = "nameplate" .. i
    if C_NamePlate.GetNamePlateForUnit(unit) == plate then
      return unit
    end
  end
end
local function SyncPlates()
  if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return end
  local seen = {}
  enumCount, unitCount, plateCount = 0, 0, 0
  -- Direct physical enumeration (Dino DNP_RefreshForeverFrom-
  -- BlizzardDriver): GetNamePlates is ground truth even when
  -- token/UnitExists reads come back empty (John plates=0).
  if C_NamePlate.GetNamePlates then
    local ok, list = pcall(C_NamePlate.GetNamePlates)
    if ok and type(list) == "table" then
      enumCount = #list
      for _, plate in ipairs(list) do
        if plate and D.Readable(plate) then
          BindPlate(UnitForPlate(plate), plate, seen)
        end
      end
    end
  end
  for i = 1, 40 do
    local unit = "nameplate" .. i
    local exists = UnitExists and UnitExists(unit)
    if D.Readable(exists) and exists then
      unitCount = unitCount + 1
    end
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if plate then
      plateCount = plateCount + 1
      BindPlate(unit, plate, seen)
    end
  end
  for unit, plate in pairs(plates) do
    if not seen[unit] then
      if kits[plate] then HideKit(kits[plate]) end
      plates[unit] = nil
    end
  end
end
function D.PlateDebugLine()
  local db = D.DB(); local np, nk = 0, 0
  for _ in pairs(plates) do np = np + 1 end
  for _ in pairs(kits) do nk = nk + 1 end
  local band = UnitThreatSituation and UnitThreatSituation("player","target")
  local _, _, pct = UnitDetailedThreatSituation and UnitDetailedThreatSituation("player","target") or nil
  local grouped = IsInGroup and IsInGroup()
  local function CVar(name)
    local v = GetCVar and GetCVar(name)
    return D.Readable(v) and tostring(v) or "?"
  end
  return "platedebug v" .. D.VERSION
    .. " role=" .. D.PlayerRole()
    .. " grouped=" .. tostring(D.Readable(grouped) and grouped or "secret/nil")
    .. " pctTick=" .. tostring(db.platePct ~= false)
    .. " emblemTick=" .. tostring(db.plateEmblem ~= false)
    .. " holderTick=" .. tostring(db.plateHolder ~= false)
    .. " plates=" .. np .. " kits=" .. nk
    .. " enum=" .. enumCount .. " units=" .. unitCount
    .. " getPlate=" .. plateCount
    .. " cvarEnemy=" .. CVar("nameplateShowEnemies")
    .. " cvarFriend=" .. CVar("nameplateShowFriends")
    .. " refreshes=" .. refreshCount
    .. " targetBand=" .. (D.IsSecret(band) and "secret" or tostring(band))
    .. " targetPct=" .. (pct == nil and "nil" or (D.IsSecret(pct) and "secret" or "value"))
    .. " lastError=" .. tostring(lastError)
end

local function RefreshAll()
  refreshCount = refreshCount + 1
  SyncPlates()
  local level = 0
  for unit, plate in pairs(plates) do
    -- One plate's secret surprise must not blank the rest.
    local ok, plateLevel = pcall(UpdatePlate, unit, plate)
    if ok and type(plateLevel) == "number"
      and plateLevel > level then
      level = plateLevel
    end
  end
  -- Aggregate transition (0.4.38): one sound for the pull,
  -- not one per plate. Rise-only + one shared sound-delay
  -- quiet period across yellow/red in Logic (0.4.54),
  -- yellow->red escalation always sounds (0.4.55);
  -- readable states only (secret never counted). The
  -- level is recorded below even when a rise is
  -- suppressed, so nothing queues up to ding late.
  local db = D.DB()
  local now = GetTime and GetTime() or 0
  local grouped = false
  if IsInGroup then
    local ok, v = pcall(IsInGroup)
    grouped = ok and D.Readable(v) and v == true
  end
  if not grouped and IsInRaid then
    local ok, v = pcall(IsInRaid)
    grouped = ok and D.Readable(v) and v == true
  end
  local which = D.WarningSoundDecision(warnPrevLevel,
    level, now, warnLastPlayed,
    D.WarningSoundsEnabled(db, grouped),
    db.warningSoundDelay, warnLastPlayedLevel)
  if which then
    warnLastPlayed = now
    warnLastPlayedLevel = which == "red" and 2 or 1
    D.PlayWarningSound(which == "red"
      and db.warningSoundRed or db.warningSoundYellow)
  end
  warnPrevLevel = level
end

local platesInitialized = false
function D.InitPlates()
  if platesInitialized then return end
  local ev = CreateFrame("Frame")
  local function reg(event) pcall(ev.RegisterEvent, ev, event) end
  reg("NAME_PLATE_UNIT_ADDED")
  reg("NAME_PLATE_UNIT_REMOVED")
  reg("UNIT_THREAT_SITUATION_UPDATE")
  reg("UNIT_THREAT_LIST_UPDATE")
  reg("UNIT_TARGET")
  reg("PLAYER_TARGET_CHANGED")
  reg("GROUP_ROSTER_UPDATE")
  reg("PLAYER_ENTERING_WORLD")
  ev:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" and unit then
      local plate = C_NamePlate
        and C_NamePlate.GetNamePlateForUnit(unit)
      if plate then
        local forbidden = plate.IsForbidden
          and plate:IsForbidden()
        if not (D.Readable(forbidden) and forbidden) then
          plates[unit] = plate
          if not kits[plate] then kits[plate] = MakeKit(plate) end
          dirty = true
        end
      end
    elseif event == "NAME_PLATE_UNIT_REMOVED" and unit then
      local plate = plates[unit]
      if plate and kits[plate] then HideKit(kits[plate]) end
      plates[unit] = nil
    else
      dirty = true
    end
  end)
  -- Events + 0.25s ticker (converged peer shape; threat data itself
  -- arrives from the server every ~1-2s).
  if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(0.25, function()
      -- Unconditional + pcall: a missed event or one refresh
      -- error must never leave plates dead (John group-join).
      dirty = false
      local ok, err = pcall(RefreshAll)
      if not ok then lastError = tostring(err) end
    end)
  end
  platesInitialized = true
end
