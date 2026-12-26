-- Ideal Detailed Analysis & Threat Analyzer (IDATA)
-- Build 0.4.56 (functional subtitle under panel title).
-- Three legs: meter windows, plate label, warning icon. No libraries.
-- Chat output goes to the frame named "Test" (house Rule 18, test build).

local D = IDATA

-- Secret-value guards. issecretvalue is the converged guard in every
-- peer codebase read; canaccessvalue checked too where it exists.
local IsSecret = issecretvalue or function() return false end
local CanAccess = canaccessvalue or function() return true end
D.IsSecret = IsSecret
function D.Readable(v)
  return v ~= nil and not IsSecret(v) and CanAccess(v)
end

-- SavedVariables: meter windows, one to thirteen
-- (mode/session/position/size/shown/anchor each), shared
-- background opacity, minimap tick
-- (+angle), role override. Nothing else (POC scope).
-- Single source of truth: Logic.FreshDB (0.4.24), so a
-- fresh install and the fail-safe RESET can never drift.
local freshDefaults = D.FreshDB()
local DEFAULTS = {}
for _, key in ipairs({
  "meterOpacity", "minimapShow", "minimapAngle",
  "roleOverride", "includePets", "locked",
  "autoResetInstance", "classIcons", "plateEmblem",
  "plateHolder", "platePct", "warningSounds",
  "warningSoundYellow", "warningSoundRed",
  "warningSoundDelay",
}) do
  DEFAULTS[key] = freshDefaults[key]
end
-- Migrate/normalize ONCE per load (0.1.4 persistence fix).
-- Meter.lua captures db.windows[index] at BuildWindow and
-- writes position/size/session into that captured table;
-- re-migrating on every DB() call replaced db.windows with
-- fresh tables and orphaned those captures, so the writes
-- never reached SavedVariables. After the first call DB()
-- returns the same db/windows table identity untouched.
-- The flag is keyed to the db table itself, so if the
-- SavedVariables global is ever swapped for a new table,
-- that table still gets its one migration. Legacy fields
-- stay in the file, unread, after migration.
local dbInitializedFor = nil
-- Rename copy-over (0.3.0, IOPEN pattern): settings saved under
-- the pre-rename SavedVariables global are deep-copied into the
-- new global once, only when the new one is still empty, so
-- window positions/modes survive the rename. The old global is
-- listed in the .toc so the client loads it, and is left
-- untouched (read-only fallback, never wiped or written).
-- This reference is the one allowed pre-rename remnant.
local function DeepCopy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, val in pairs(v) do out[DeepCopy(k)] = DeepCopy(val) end
  return out
end
function D.DB()
  local db = IdealDetailedAnalysisThreatAnalyzerDB or {}
  IdealDetailedAnalysisThreatAnalyzerDB = db
  if dbInitializedFor == db then return db end
  if next(db) == nil
    and type(IdealGaugeForUnwantedAggroRiskAndDamageDB)
      == "table" then
    for k, v in pairs(
      IdealGaugeForUnwantedAggroRiskAndDamageDB) do
      db[k] = DeepCopy(v)
    end
  end
  for k, v in pairs(DEFAULTS) do
    if db[k] == nil then db[k] = v end
  end
  -- One-time John Proof reset (0.4.10): plate features and
  -- class icons shipped default-on in 0.4.0, but a saved
  -- false from the broken-menu era is indistinguishable
  -- from an explicit off. Force them on once; the flag
  -- preserves every later explicit off choice.
  if not db.plateDefaults0410 then
    db.plateEmblem, db.plateHolder, db.platePct = true, true, true
    db.classIcons = true
    db.plateDefaults0410 = true
  end
  -- One-time John Proof enable (0.4.11, Thaxtin "on by
  -- default no?"): auto-reset starts on; a saved false
  -- from before this ruling is indistinguishable from an
  -- explicit off, so force on once -- later off sticks.
  if not db.autoResetDefault0411 then
    db.autoResetInstance = true
    db.autoResetDefault0411 = true
  end
  -- Window migration: fresh/legacy starts with one window;
  -- existing saved windows (any count to thirteen) normalized
  -- in place (mode enum-checked, size clamped, identity kept).
  db.windows = D.MigrateWindows(db,
    Enum and Enum.DamageMeterType or nil)
  db.meterOpacity = D.ClampOpacity(db.meterOpacity)
  D.NormalizeAppearance(db)
  D.NormalizeWarningSounds(db)
  D.NormalizeMenuSections(db)
  if not D.ValidRoleOverride(db.roleOverride) then
    db.roleOverride = "auto"
  end
  dbInitializedFor = db
  return db
end

-- Test-frame chat routing (Rule 18): frame named "Test" when it
-- exists, default chat frame otherwise. Never general chat spam.
local function TestFrame()
  local n = NUM_CHAT_WINDOWS or 10
  for i = 1, n do
    local name = GetChatWindowInfo and GetChatWindowInfo(i)
    if name == "Test" then return _G["ChatFrame" .. i] end
  end
  return DEFAULT_CHAT_FRAME
end
function D.Print(msg)
  local f = TestFrame()
  if f and f.AddMessage then
    f:AddMessage("|cff00ccffIDATA|r " .. tostring(msg))
  end
end

-- Roster tokens, cached until GROUP_ROSTER_UPDATE. Group + pets.
local roster, tankTokens = nil, nil
local function BuildRoster()
  roster, tankTokens = {}, {}
  local function add(unit, isPet)
    if UnitExists and not UnitExists(unit) then return end
    roster[#roster + 1] = unit
    if not isPet then
      local role = UnitGroupRolesAssigned
        and UnitGroupRolesAssigned(unit)
      local maintank = GetPartyAssignment
        and GetPartyAssignment("MAINTANK", unit)
      if (D.Readable(role) and role == "TANK")
        or (D.Readable(maintank) and maintank) then
        tankTokens[#tankTokens + 1] = unit
      end
    end
  end
  if IsInRaid and IsInRaid() then
    local n = GetNumGroupMembers and GetNumGroupMembers() or 0
    for i = 1, n do
      add("raid" .. i)
      add("raid" .. i .. "pet", true)
    end
  else
    add("player")
    add("pet", true)
    for i = 1, 4 do
      add("party" .. i)
      add("party" .. i .. "pet", true)
    end
  end
  -- Own pet can hold threat for the other-tank probe.
  if UnitExists and UnitExists("pet") then
    tankTokens[#tankTokens + 1] = "pet"
  end
end
function D.Roster()
  if not roster then BuildRoster() end
  return roster
end
-- Threat collector tokens: pet tokens only when Include
-- Pets is on (0.4.0, peer showPets shape). Token form is
-- ours, so pet detection here is exact, never secret.
function D.ThreatRoster()
  local out = {}
  for _, token in ipairs(D.Roster()) do
    if D.DB().includePets or not token:match("pet$") then
      out[#out + 1] = token
    end
  end
  return out
end
function D.IsPetToken(token)
  return type(token) == "string"
    and token:match("pet$") ~= nil
end
-- Shared setters (single write path: Menu, Settings,
-- minimap and Titan ticks all land here, SOP section 17).
function D.SetIncludePets(on)
  D.DB().includePets = on and true or false
  if D.RefreshMeter then D.RefreshMeter() end
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
end
function D.SetLocked(on)
  D.DB().locked = on and true or false
  if D.ApplyLock then D.ApplyLock() end
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
end
function D.SetAutoResetInstance(on)
  D.DB().autoResetInstance = on and true or false
  if D.RefreshPanel then D.RefreshPanel() end
end
function D.TankTokens()
  if not tankTokens then BuildRoster() end
  return tankTokens
end

-- Role: Auto ladder + manual override (Logic.ResolveRole decides;
-- here we only gather guarded signals).
local cachedRole = nil
function D.PlayerRole()
  local assigned = UnitGroupRolesAssigned
    and UnitGroupRolesAssigned("player")
  if not D.Readable(assigned) then assigned = nil end
  local maintank = GetPartyAssignment
    and GetPartyAssignment("MAINTANK", "player")
  if not D.Readable(maintank) then maintank = nil end
  local formID = GetShapeshiftFormID and GetShapeshiftFormID()
  local formTank = nil
  if D.Readable(formID) then formTank = D.IsTankForm(formID) end
  local auraTank = nil
  if UnitHasEffectivelyTankAura then
    local ok, v = pcall(UnitHasEffectivelyTankAura, "player")
    if ok and D.Readable(v) then auraTank = v and true or false end
  end
  local role = D.ResolveRole({
    override = D.DB().roleOverride,
    assigned = assigned, maintank = maintank,
    formTank = formTank, auraTank = auraTank,
    cached = cachedRole,
  })
  cachedRole = role
  return role
end
function D.PlayerIsTank()
  return D.PlayerRole() == "tank"
end

-- Fail-safe factory RESET (0.4.24, Thaxtin): wipe every
-- IDATA setting back to fresh-install state, close all
-- windows but one Damage window, clear current meter
-- data. Distinct from the meter Reset button, which only
-- clears sessions. No reload: the DB is wiped in place
-- (Logic.WipeDBToFresh) and Meter rebuilds around the
-- surviving first frame. Panel confirms before calling.
function D.FactoryReset()
  local db = D.DB()
  if D.PrepareMeterFactoryReset then
    D.PrepareMeterFactoryReset()
  end
  D.WipeDBToFresh(db)
  dbInitializedFor = db
  cachedRole = nil
  if D.RebuildMeterAfterFactoryReset then
    D.RebuildMeterAfterFactoryReset()
  elseif D.ResetMeterData then
    D.ResetMeterData()
  end
  if D.RefreshMinimapPosition then
    D.RefreshMinimapPosition()
  end
  if D.ApplyMinimapVisibility then
    D.ApplyMinimapVisibility()
  end
  if D.RefreshPlates then D.RefreshPlates() end
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
  D.Print("factory RESET complete: fresh-install "
    .. "defaults, one Damage window.")
  return true
end

-- Another tank/pet holds this mob (readable probe, secret = no).
function D.OtherTankHolds(mobUnit)
  for _, token in ipairs(D.TankTokens()) do
    local st = UnitThreatSituation(token, mobUnit)
    if D.Readable(st) and st >= 2 then return true end
  end
  return false
end

-- Mob positively fighting the group (for the tank "?" state).
function D.MobEngaged(mobUnit)
  for _, token in ipairs(D.Roster()) do
    local st = UnitThreatSituation(token, mobUnit)
    if D.Readable(st) and st >= 1 then return true end
  end
  return false
end

local ev = CreateFrame("Frame")
local function SafeRegister(event)
  -- Event set varies by client; unknown event must not break load.
  pcall(ev.RegisterEvent, ev, event)
end
SafeRegister("PLAYER_LOGIN")
SafeRegister("PLAYER_ENTERING_WORLD")
SafeRegister("GROUP_ROSTER_UPDATE")
local wasInInstance = nil
ev:SetScript("OnEvent", function(_, event, isInitial, isReload)
  if event == "PLAYER_ENTERING_WORLD" then
    -- Auto-reset (0.4.11): once per observed entry into an
    -- instance, same Reset path as the button. Login or
    -- reload already inside never resets (mid-run data
    -- survives a reload); leaving re-arms the next entry.
    local inInst = IsInInstance and IsInInstance() or false
    if D.Readable(inInst) then
      inInst = inInst and true or false
    else
      inInst = false
    end
    local doReset
    doReset, wasInInstance = D.AutoResetDecision(
      D.DB().autoResetInstance, wasInInstance, inInst,
      isInitial, isReload)
    if doReset and D.ResetMeterData then
      D.ResetMeterData()
    end
  elseif event == "GROUP_ROSTER_UPDATE" then
    roster, tankTokens = nil, nil
  elseif event == "PLAYER_LOGIN" then
    D.DB()
    D.Print("v" .. D.VERSION
      .. " proof of concept loaded. /idata for the panel.")
    if D.InitMeter then D.InitMeter() end
    if D.InitPlates then D.InitPlates() end
    if D.InitMinimap then D.InitMinimap() end
    if D.InitBroker then D.InitBroker() end
  end
end)

SLASH_IDATA1 = "/idata"
SlashCmdList.IDATA = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "meter" then
    if D.ToggleMeter then D.ToggleMeter() end
  elseif msg == "role auto" or msg == "role tank"
    or msg == "role healer" or msg == "role dps" then
    D.DB().roleOverride = msg:sub(6)
    D.Print("role override: " .. D.DB().roleOverride)
    if D.RefreshPlates then D.RefreshPlates() end
    if D.RefreshPanel then D.RefreshPanel() end
    if D.RefreshBroker then D.RefreshBroker() end
  elseif msg == "pets" then
    D.SetIncludePets(not D.DB().includePets)
    D.Print("include pets: "
      .. (D.DB().includePets and "on" or "off"))
  elseif msg == "lock" then
    D.SetLocked(not D.DB().locked)
    D.Print("windows locked: "
      .. (D.DB().locked and "on" or "off"))
  elseif msg == "help" then
    D.Print("/idata panel, /idata meter, /idata pets, "
      .. "/idata lock, /idata role auto|tank|healer|dps")
  else
    if D.TogglePanel then D.TogglePanel() end
  end
end
