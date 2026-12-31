-- Ideal Detailed Analysis & Threat Analyzer (IDATA)
-- Build 1.0.7-T.
-- Three legs: meter windows, plate label, warning icon. No libraries.

local D = IDATA

-- Secret-value guards. issecretvalue is the converged guard in every
-- peer codebase read; canaccessvalue checked too where it exists.
local IsSecret = issecretvalue or function() return false end
local CanAccess = canaccessvalue or function() return true end
D.IsSecret = IsSecret
function D.Readable(v)
  return v ~= nil and not IsSecret(v) and CanAccess(v)
end

-- Stay-hover tooltips (Thaxtin, 2026-12-30): a tooltip
-- stays up for as long as the mouse hovers its surface
-- -- no timeout, no fade -- and leaves with the mouse.
-- One shared wiring for every GameTooltip surface (bar,
-- minimap, meter header/reset/grip/lock): OnEnter builds
-- and shows, OnLeave hides, and a throttled watcher
-- re-asserts the tooltip while the hover lasts, so a
-- host/client fade or a stray hide cannot time it out
-- under a stationary cursor. The watcher never steals
-- GameTooltip from another owner, never resurrects it
-- after a right-click menu suppressed it
-- (D.HideHoverTooltips sets the flag; next OnEnter
-- clears it), and treats a readable mouse-off as the
-- leave OnLeave missed when a frame moved away.
-- Copied: OnEnter/OnLeave GameTooltip shape from IMOB
-- Bar.lua:1463 / IDLE bar OnEnter (peer family shape);
-- keep-alive watcher is new, peer-checked IMOB/IDLE/
-- ITIME (none re-asserts; plain shape times out live).
-- ClearLines first per SOP 29 (ITIME Surfaces shape).
function D.HoverTooltip(frame, anchor, build)
  local hovered, acc = false, 0
  local watcher = CreateFrame("Frame")
  watcher:Hide()
  local function owner()
    if not GameTooltip or not GameTooltip.GetOwner then
      return nil
    end
    local ok, o = pcall(GameTooltip.GetOwner, GameTooltip)
    return ok and o or nil
  end
  local function show()
    if not GameTooltip then return end
    GameTooltip:SetOwner(frame, anchor)
    -- ClearLines first on every build (SOP 29; peer
    -- ITIME Surfaces.lua HoverTooltip show, IMOB copy).
    if type(GameTooltip.ClearLines) == "function" then
      GameTooltip:ClearLines()
    end
    build(GameTooltip)
    if GameTooltip.SetAlpha then
      GameTooltip:SetAlpha(1)
    end
    GameTooltip:Show()
  end
  local function leave()
    hovered = false
    watcher:Hide()
    if GameTooltip and owner() == frame then
      GameTooltip:Hide()
    end
  end
  watcher:SetScript("OnUpdate", function(_, elapsed)
    if not hovered then watcher:Hide() return end
    acc = acc + (elapsed or 0)
    if acc < 0.2 then return end
    acc = 0
    if D._tooltipSuppressed then return end
    if frame.IsMouseOver then
      local ok, over = pcall(frame.IsMouseOver, frame)
      if ok and D.Readable(over) and over == false then
        leave()
        return
      end
    end
    local o = owner()
    if o == frame then
      local shown = GameTooltip.IsShown
        and GameTooltip:IsShown()
      local alpha = GameTooltip.GetAlpha
        and GameTooltip:GetAlpha() or 1
      if not shown or (type(alpha) == "number"
          and alpha < 0.99) then
        if GameTooltip.SetAlpha then
          GameTooltip:SetAlpha(1)
        end
        GameTooltip:Show()
      end
    elseif o == nil then
      show()
    end
  end)
  frame:SetScript("OnEnter", function()
    hovered = true
    acc = 0
    watcher:Show()
    -- Tooltip hides under an open menu (SOP 29): do
    -- not clear suppression or resurrect on re-enter
    -- until watcher closes menu; then watcher shows it.
    if D._menuOpen then return end
    D._tooltipSuppressed = false
    show()
  end)
  frame:SetScript("OnLeave", leave)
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
  "warningSoundsGroupedOnly",
  "warningSoundYellow", "warningSoundRed",
  "warningSoundDelay", "showBar", "barScale", "barSnap",
  "barLocked",
  "barShowIcon", "barShowLabel", "barShowColored",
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
function D.DB()
  local db = IdealDetailedAnalysisThreatAnalyzerDB or {}
  IdealDetailedAnalysisThreatAnalyzerDB = db
  if dbInitializedFor == db then return db end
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
  D.NormalizeBarState(db)
  D.NormalizePanelPoint(db)
  D.NormalizeMinimapAngle(db)
  if not D.ValidRoleOverride(db.roleOverride) then
    db.roleOverride = "auto"
  end
  dbInitializedFor = db
  return db
end

-- Chat output (SOP section 18): nothing automatic.
-- Slash replies and factory RESET confirmation print
-- to the frame named "Test" in test builds when it
-- exists (Rule 18), else the default chat frame.
-- Copied: IsTestBuild + gold T line from
-- IdealReminderSystem/Core.lua:243/3847 (SOP 27).
local function PrintFrame()
  if D.IsTestBuild and D.IsTestBuild()
    and GetChatWindowInfo then
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
      local name = GetChatWindowInfo(i)
      if name == "Test" then
        local f = _G["ChatFrame" .. i]
        if f and f.AddMessage then return f end
      end
    end
  end
  return DEFAULT_CHAT_FRAME
end
function D.Print(msg)
  local f = PrintFrame()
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
-- Copied: shared-setter shape from D.SetIncludePets /
-- D.SetLocked above (Core.lua:171/177), so Settings,
-- minimap and Titan warning ticks mirror one write path.
function D.SetWarningSounds(on)
  D.DB().warningSounds = on and true or false
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
end
function D.SetWarningSoundsGroupedOnly(on)
  D.DB().warningSoundsGroupedOnly = on and true or false
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
end
-- Copied: shared-setter shape from D.SetIncludePets /
-- D.SetLocked above, so the window Menu Plates ticks
-- and the Settings plate ticks (for players using no
-- meter windows) mirror one write path.
function D.SetPlateOption(kind, on)
  if kind ~= "plateEmblem" and kind ~= "plateHolder"
    and kind ~= "platePct" then return end
  D.DB()[kind] = on and true or false
  if D.RefreshPlates then D.RefreshPlates() end
  if D.RefreshPanel then D.RefreshPanel() end
end
-- Role picker lives in Settings as well as the window
-- Menu (no-window players still steer the swords);
-- one setter keeps panel, plates and Titan in step.
function D.SetRoleOverride(role)
  if not D.ValidRoleOverride(role) then return end
  D.DB().roleOverride = role
  if D.RefreshPlates then D.RefreshPlates() end
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
  if D.RefreshBar then D.RefreshBar() end
end
-- Show bar / Snap to other Ideal bars ticks (1.0.7,
-- SOP section 28): one write path for panel, minimap/Titan/bar menus and
-- /idata bar, so every surface mirrors.
-- Copied: FlipBarShow one-write shape from IDLE
-- IdealDungeonLevelExplorer.lua FlipBarShow; shared-
-- setter shape from D.SetIncludePets above.
function D.SetShowBar(on)
  D.DB().showBar = on and true or false
  if D.ApplyBarVisibility then D.ApplyBarVisibility() end
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
end
function D.FlipBarShow()
  D.SetShowBar(D.DB().showBar == false)
end
-- Display-block ticks (SOP 28): one write path for
-- Settings and minimap/bar menus; Titan's own block
-- drives Titan. RefreshPanel so a menu flip shows on
-- the open panel at once (SOP section 17 live redraw).
function D.SetBarDisplay(key, on)
  if key ~= "barShowIcon" and key ~= "barShowLabel"
    and key ~= "barShowColored" then return end
  D.DB()[key] = on and true or false
  if D.RefreshBar then D.RefreshBar() end
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
end
function D.SetBarSnap(on)
  D.DB().barSnap = on and true or false
  if D.ApplyBarSnap then D.ApplyBarSnap() end
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
end
-- Lock bar tick (SOP section 28 Option B): one write
-- path for Settings and every right-click menu.
-- Copied: shared-setter shape from D.SetBarSnap above.
function D.SetBarLocked(on)
  D.DB().barLocked = on and true or false
  if D.RefreshPanel then D.RefreshPanel() end
  if D.RefreshBroker then D.RefreshBroker() end
end
function D.TankTokens()
  if not tankTokens then BuildRoster() end
  return tankTokens
end

-- Role: Auto ladder + manual override (Logic.ResolveRole decides;
-- here we only gather guarded signals).
local cachedRole = nil
-- Copied: UnitClassBase("player") druid check from
-- Platynator PowerBar.lua:92; bear form 5/8 definitive
-- from Threat Plates Nameplate.lua PLAYER_IS_TANK_BY_CLASS.
-- Human/no form: GetShapeshiftFormID may return nil; nil
-- non-secret is a readable "no form", not inconclusive --
-- treating it as nil let aura/cache tank win (John human
-- green 2026-12-28, second hand-delivery).
function D.RoleSignals()
  local assigned = UnitGroupRolesAssigned
    and UnitGroupRolesAssigned("player")
  local assignedSecret = assigned ~= nil and IsSecret(assigned)
  if not D.Readable(assigned) then assigned = nil end
  local maintank = GetPartyAssignment
    and GetPartyAssignment("MAINTANK", "player")
  local maintankSecret = maintank ~= nil and IsSecret(maintank)
  if not D.Readable(maintank) then maintank = nil end
  local formID = GetShapeshiftFormID and GetShapeshiftFormID()
  local formSecret = formID ~= nil and IsSecret(formID)
  local formTank = nil
  if D.Readable(formID) then formTank = D.IsTankForm(formID)
  elseif formID == nil and GetShapeshiftFormID then
    formTank = false end
  local classToken = UnitClassBase and UnitClassBase("player")
  if not D.Readable(classToken) then
    local _, token = UnitClass and UnitClass("player")
    classToken = D.Readable(token) and token or nil
  end
  local druidFormTank = nil
  if classToken == "DRUID" and formTank ~= nil then
    druidFormTank = formTank
  end
  local auraTank, auraSecret = nil, false
  if UnitHasEffectivelyTankAura then
    local ok, v = pcall(UnitHasEffectivelyTankAura, "player")
    if ok then
      auraSecret = v ~= nil and IsSecret(v)
      if D.Readable(v) then auraTank = v and true or false end
    end
  end
  return {
    override = D.DB().roleOverride,
    assigned = assigned, assignedSecret = assignedSecret,
    maintank = maintank, maintankSecret = maintankSecret,
    formID = D.Readable(formID) and formID or nil,
    formSecret = formSecret, formTank = formTank,
    classToken = classToken, druidFormTank = druidFormTank,
    auraTank = auraTank, auraSecret = auraSecret,
    cached = cachedRole,
  }
end
function D.PlayerRole()
  local role = D.ResolveRole(D.RoleSignals())
  cachedRole = role
  return role
end
local function Dbg(v, secret)
  if secret then return "secret" end
  if v == nil then return "nil" end
  return tostring(v)
end
function D.RoleDebugLine()
  local s = D.RoleSignals()
  local role, source = D.ResolveRole(s)
  return "roledebug v" .. D.VERSION
    .. " role=" .. role .. "/" .. source
    .. " override=" .. Dbg(s.override)
    .. " assigned=" .. Dbg(s.assigned, s.assignedSecret)
    .. " maintank=" .. Dbg(s.maintank, s.maintankSecret)
    .. " class=" .. Dbg(s.classToken)
    .. " formID=" .. Dbg(s.formID, s.formSecret)
    .. " formTank=" .. Dbg(s.formTank)
    .. " druidFormTank=" .. Dbg(s.druidFormTank)
    .. " auraTank=" .. Dbg(s.auraTank, s.auraSecret)
    .. " cached=" .. Dbg(s.cached)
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
  if D.ResetBarAfterFactoryReset then
    D.ResetBarAfterFactoryReset()
  end
  if D.ResetPanelSeatAfterFactoryReset then
    D.ResetPanelSeatAfterFactoryReset()
  end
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
-- Init leg isolation (gone-after-reload, Thaxtin
-- 2026-12-30): the five legs ran bare in sequence, so
-- one leg erroring at PLAYER_LOGIN (meter first) took
-- every later surface with it -- windows, minimap,
-- Titan and bar all gone after a reload, panel only
-- reachable by slash. Each leg now runs pcall-isolated
-- and a failed leg retries once on entering world;
-- every Init is idempotent/retry-safe, so the retry
-- completes the missing leg instead of duplicating.
-- Copied: pcall-isolated registration shape from own
-- Logic.RegisterBrokerFeed; Safe wrapper shape from
-- ITIME Store.lua Safe.
local initFailed = false
local function SafeInit(fn)
  if not fn then return end
  local ok = pcall(fn)
  if not ok then initFailed = true end
end
local function InitLegs()
  SafeInit(D.InitMeter)
  SafeInit(D.InitPlates)
  SafeInit(D.InitMinimap)
  SafeInit(D.InitBroker)
  SafeInit(D.InitBar)
end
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
    if initFailed then
      initFailed = false
      InitLegs()
    end
  elseif event == "GROUP_ROSTER_UPDATE" then
    roster, tankTokens = nil, nil
  elseif event == "PLAYER_LOGIN" then
    D.DB()
    InitLegs()
    -- SOP section 27: one gold line, test builds only.
    if D.IsTestBuild and D.IsTestBuild()
      and DEFAULT_CHAT_FRAME then
      DEFAULT_CHAT_FRAME:AddMessage(
        "|cffffd200TEST BUILD RUNNING: IDATA "
        .. D.VERSION .. "|r")
    end
  end
end)

SLASH_IDATA1 = "/idata"
SlashCmdList.IDATA = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "meter" then
    if D.ToggleMeter then D.ToggleMeter() end
  elseif msg == "role auto" or msg == "role tank"
    or msg == "role healer" or msg == "role dps" then
    D.SetRoleOverride(msg:sub(6))
    D.Print("role override: " .. D.DB().roleOverride)
    if D.RefreshPlates then D.RefreshPlates() end
    if D.RefreshPanel then D.RefreshPanel() end
    if D.RefreshBroker then D.RefreshBroker() end
  elseif msg == "roledebug" then
    D.Print(D.RoleDebugLine())
  elseif msg == "platedebug" then
    D.Print(D.PlateDebugLine and D.PlateDebugLine() or "platedebug unavailable")
  elseif msg == "bar" then
    D.FlipBarShow()
    D.Print("bar: "
      .. (D.DB().showBar ~= false and "on" or "off"))
  elseif msg == "pets" then
    D.SetIncludePets(not D.DB().includePets)
    D.Print("include pets: "
      .. (D.DB().includePets and "on" or "off"))
  elseif msg == "lock" then
    D.SetLocked(not D.DB().locked)
    D.Print("windows locked: "
      .. (D.DB().locked and "on" or "off"))
  elseif msg == "help" then
    D.Print("/idata panel, /idata meter, /idata bar, "
      .. "/idata pets, /idata lock, "
      .. "/idata role auto|tank|healer|dps")
  else
    if D.TogglePanel then D.TogglePanel() end
  end
end
