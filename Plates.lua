-- Ideal Detailed Analysis & Threat Analyzer (IDATA) plate leg: blind scaled % + holder name right of the bar,
-- crossed-swords emblem top centre of the plate (0.4.0).
-- Holder parented to the
-- plate ROOT (never UnitFrame regions — IMAGE alpha-suppresses
-- those), geometry anchored to UnitFrame.healthBar, whose geometry
-- equals IMAGE's bar geometry. Nothing written onto Blizzard frames.

local D = IDATA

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
  icon:SetSize(24, 24)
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
  -- 0.4.0), above the name line so stacked plates still
  -- show it; live offset check owed vs IMAGE chevron.
  kit.icon:ClearAllPoints()
  kit.icon:SetPoint("BOTTOM", anchor, "TOP", 0, 16)
end

local function HideKit(kit)
  kit.pct:Hide()
  kit.who:Hide()
  kit.icon:Hide()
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
    return
  end

  local band = UnitThreatSituation("player", unit)
  local bandSecret = D.IsSecret(band)
  local bandReadable = D.Readable(band) and band or nil

  -- Blind %: scaledPercentage handed untouched to the engine.
  -- Nil-check only; never read, compared, stored, or thresholded.
  local _, _, scaledPct = UnitDetailedThreatSituation("player", unit)
  local hasPct = scaledPct ~= nil

  local show, colourKey, you =
    D.LabelState(bandReadable, bandSecret, hasPct)
  if not show then
    HideKit(kit)
    return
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

  -- Holder name: blind in instances (grey), class colour only from
  -- a readable class token. "YOU" from guarded band, never UnitIsUnit.
  if db.plateHolder == false then
    kit.who:Hide()
  elseif you then
    kit.who:SetText("YOU")
    kit.who:SetTextColor(1, 0.25, 0.25)
    kit.who:Show()
  else
    local holderUnit = unit .. "target"
    local name = UnitName(holderUnit)
    if name ~= nil then
      local ok = pcall(kit.who.SetFormattedText, kit.who, "%s", name)
      if ok then
        local _, classToken = UnitClass(holderUnit)
        local cc = D.Readable(classToken) and RAID_CLASS_COLORS
          and RAID_CLASS_COLORS[classToken]
        -- Pet holder wears neutral grey (0.4.0), never a
        -- class colour the client invents for it.
        local guid = UnitGUID and UnitGUID(holderUnit)
        local isPet = (D.Readable(guid)
            and guid:sub(1, 4) == "Pet-")
          or classToken == "PET"
        if isPet then
          kit.who:SetTextColor(D.PET_COLOUR[1],
            D.PET_COLOUR[2], D.PET_COLOUR[3])
        elseif cc then
          kit.who:SetTextColor(cc.r, cc.g, cc.b)
        else
          kit.who:SetTextColor(0.75, 0.75, 0.75)
        end
        kit.who:Show()
      else
        kit.who:Hide()
      end
    else
      kit.who:Hide()
    end
  end

  -- Warning icon: band-driven, role-inverted, secret band hidden
  -- (tank "?" honesty state excepted). No curve route.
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
  })
  if state == "hidden" or db.plateEmblem == false then
    kit.icon:Hide()
  else
    if state == "unknown" then
      kit.icon.tex:Hide()
      kit.icon.unknown:SetVertexColor(1, 0.85, 0)
      kit.icon.unknown:Show()
    else
      kit.icon.unknown:Hide()
      local c = COLOUR[state] or COLOUR.neutral
      kit.icon.tex:SetVertexColor(c[1], c[2], c[3])
      kit.icon.tex:Show()
    end
    kit.icon:Show()
  end
end

local dirty = true
function D.RefreshPlates() dirty = true end

local function RefreshAll()
  for unit, plate in pairs(plates) do
    -- One plate's secret surprise must not blank the rest.
    pcall(UpdatePlate, unit, plate)
  end
end

function D.InitPlates()
  local ev = CreateFrame("Frame")
  local function reg(event) pcall(ev.RegisterEvent, ev, event) end
  reg("NAME_PLATE_UNIT_ADDED")
  reg("NAME_PLATE_UNIT_REMOVED")
  reg("UNIT_THREAT_SITUATION_UPDATE")
  reg("UNIT_THREAT_LIST_UPDATE")
  reg("UNIT_TARGET")
  reg("PLAYER_TARGET_CHANGED")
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
      if dirty then
        dirty = false
        RefreshAll()
      end
    end)
  end
end
