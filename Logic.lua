-- Ideal Detailed Analysis & Threat Analyzer (IDATA) — pure logic.
-- No WoW API here: callers guard secret values first and pass only
-- readable data (or explicit secret flags) into these functions.
-- That split is what the bench suite tests headless.

IDATA = IDATA or {}
local D = IDATA
D.VERSION = "1.0.6-T"
-- Copied: IsTestBuild from IdealReminderSystem/Core.lua:243
-- (SOP section 27); publish drops the -T and the marker
-- code with it.
function D.IsTestBuild()
  return type(D.VERSION) == "string"
    and D.VERSION:sub(-2) == "-T"
end
-- Settled hook (Thaxtin, 2026-12-26 06:32 EST): About
-- under the title and .toc Notes verbatim (house pattern).
D.HOOK = "Details! We don't need no stinking details!"
-- Functional subtitle (HQ ruling, 2026-12-26): under the
-- panel title in the banner area, SOP basics. The hook
-- stays separate in About.
D.SUBTITLE = "Damage, threat and loot-roll meters, "
  .. "with threat on every nameplate."
D.FULL_NAME = "Ideal Detailed Analysis & Threat Analyzer"
D.ADDON_FOLDER = "IdealDetailedAnalysisThreatAnalyzer"
-- Custom button art (0.4.1): one path, minimap + Titan.
D.BUTTON_ICON = "Interface\\AddOns\\IdealDetailedAnalysisThreatAnalyzer\\Media\\IDATASwords"

-- Band (UnitThreatSituation 0-3, readable) -> warning icon state.
-- opts: isTank (bool), otherTank (bool, another tank/pet holds it),
-- engaged (bool, mob positively fighting the group; for the "?" state),
-- bandSecret (bool), hasPct (bool, detailed call returned a %).
-- Returns "hidden"|"yellow"|"red"|"green"|"blue"|"unknown"|"secret".
-- "secret" = DPS/healer alpha layers (Plates.lua): yellow swords
-- alpha from the secret status, red swords alpha from the secret
-- isTanking boolean -- Sexy Nameplates' peer-proven blind route,
-- never a curve evaluation (Beacon's disputed route, rejected).
function D.IconState(band, opts)
  opts = opts or {}
  if opts.bandSecret then
    if opts.isTank then
      -- Tank honesty state: engaged + own state unknown -> "?".
      if opts.engaged then return "unknown" end
      return "hidden"
    end
    -- On the threat table (a % came back) but band sealed, the
    -- dungeon/boss case: layered swords still tell the truth --
    -- nothing at band 0, yellow at 1, red once it is on you.
    if opts.hasPct then return "secret" end
    return "hidden"
  end
  if band == nil then return "hidden" end -- not on threat table
  if opts.isTank then
    if band == 3 then return "green" end
    if band == 2 then return "yellow" end
    -- band 0/1: lost it. Blue when another tank/pet holds it.
    if opts.otherTank then return "blue" end
    return "red"
  end
  -- DPS / healer
  if band == 0 then return "hidden" end
  if band == 1 then return "yellow" end
  return "red" -- 2/3: it is on you
end

-- Warning sounds (0.4.38, Thaxtin 06:08 EST): two sounds,
-- yellow Auction Bell / red Alarm Bell by default, OFF by
-- default, each customizable in Settings with preview.
-- In-game SOUNDKIT ids only (Forever peer-proven: IRS shipped
-- PlaySound(8959,"Master") raid warning; Forever API sheet
-- READY_CHECK 8960, LEVEL_UP 888, checkbox 856, menu 850;
-- alarm clock 12889 peer catalogue). Key + fallback id so a
-- missing SOUNDKIT entry still plays the same sound.
-- 0.4.40 (Thaxtin 06:20 EST): Soft Click / Scroll Tick /
-- Menu Open were useless -- too quiet to warn with. Gone,
-- replaced by loud distinct bells and whistles from the
-- curated IRS sound list (irs-sound-list.md): Auction Bell,
-- Queue Horn, Boss Warning. Saved removed choices fall
-- through NormalizeWarningSounds to the colour defaults.
-- 0.4.52 (Thaxtin 06:41 EST): Boss Warning useless live,
-- replaced by Alarm Bell (ALARM_CLOCK_WARNING_2 12867,
-- strong tier on the IRS list, ID verified strong).
-- Saved bossWarning picks migrate to alarmBell.
-- 0.4.53 (Thaxtin 06:45 EST): Auction Bell is the
-- yellow default, Alarm Bell the red default, and the
-- two bells sit at the top of the list. Saved explicit
-- choices kept; junk normalizes to the new defaults.
-- 0.4.54 (Thaxtin 07:13 EST): yellow-red-yellow-red
-- dinged twice within seconds in his pet test; with
-- lots of mobs that bounce could get spammy. Sound
-- delay is ONE shared quiet period across both colours
-- (Settings stepper, default 5s, 0-15s): the first rise
-- sounds, every repeat rise -- red included, no
-- override -- is suppressed until the delay passes.
-- The aggregate level keeps tracking while suppressed,
-- so a mob still sitting at red when the delay expires
-- does not belatedly ding; the next genuine rise does.
-- 0.4.55 (Thaxtin 07:15 EST): live, a wand hit dinged
-- yellow, then Searing Pain zoomed to red inside the
-- delay and the red bell never rang -- the escalation
-- is the warning that matters most. Yellow -> red
-- escalation ALWAYS sounds. The shared delay still
-- suppresses repeats and the de-escalation bounce
-- (red -> yellow -> red inside the delay after a red
-- bell stays silent): lastPlayedLevel remembers which
-- colour sounded last, so a bounce back to red is not
-- mistaken for a fresh escalation.
D.WARNING_SOUND_DELAY_DEFAULT = 5
D.WARNING_SOUND_DELAY_MIN = 0
D.WARNING_SOUND_DELAY_MAX = 15
function D.ClampWarningSoundDelay(v)
  if type(v) ~= "number" or v ~= v then
    return D.WARNING_SOUND_DELAY_DEFAULT
  end
  v = math.floor(v + 0.5)
  if v < D.WARNING_SOUND_DELAY_MIN then
    return D.WARNING_SOUND_DELAY_MIN
  end
  if v > D.WARNING_SOUND_DELAY_MAX then
    return D.WARNING_SOUND_DELAY_MAX
  end
  return v
end
-- Complete 24 live-verified bells (SOP section 26),
-- defaults first; claimed IDATA defaults unchanged.
D.WARNING_SOUNDS = {
  { key = "auctionBell", label = "Auction Bell", id = 5274 },
  { key = "alarmBell", label = "Alarm Bell", id = 12867 },
  { key = "shaysBell", label = "Shay's Bell", id = 6555 },
  { key = "bellTollHorde", label = "Bell Toll Horde", id = 6595 },
  { key = "bellTollNightElf", label = "Bell Toll Night Elf", id = 6674 },
  { key = "bellTollTribal", label = "Bell Toll Tribal", id = 6675 },
  { key = "bellTollAlliance", label = "Bell Toll Alliance", id = 7256 },
  { key = "lordaeronBell", label = "Lordaeron Bell", id = 4225 },
  { key = "nightmareBellOpen", label = "Nightmare Bell Open", id = 8156 },
  { key = "alarmClock", label = "Alarm Clock 3", id = 12889 },
  { key = "alarmClock1", label = "Alarm Clock 1", id = 18871 },
  { key = "readyCheck", label = "Ready Check", id = 8960 },
  { key = "darkIronBellDestroy", label = "Dark Iron Bell Destroy", id = 18279 },
  { key = "divineBellDestroyed", label = "Divine Bell Destroyed", id = 34386 },
  { key = "boralusChurchBell", label = "Boralus Church Bell", id = 172713 },
  { key = "bastionCorruptedBell", label = "Bastion Corrupted Bell", id = 172754 },
  { key = "bellChimesLoop", label = "Bell Chimes Loop", id = 232003 },
  { key = "buoyBell", label = "Buoy Bell", id = 294437 },
  { key = "alertBellRing", label = "Alert Bell Ring", id = 316493 },
  { key = "alertBellTrill", label = "Alert Bell Trill", id = 316712 },
  { key = "alertSlotBell", label = "Alert Slot Bell", id = 316717 },
  { key = "alertWar3Bell", label = "Alert War3 Bell", id = 316773 },
  { key = "alertWar3ShimmerBell", label = "Alert War3 Shimmer Bell", id = 316779 },
  { key = "alarmBellTriangle", label = "Alarm Bell Triangle", id = 321009 },
}
function D.WarningSoundDef(key)
  for _, e in ipairs(D.WARNING_SOUNDS) do
    if e.key == key then return e end
  end
  return nil
end
function D.NormalizeWarningSounds(db)
  db = type(db) == "table" and db or {}
  -- 0.4.52: Boss Warning replaced by Alarm Bell; a saved
  -- bossWarning pick follows to the replacement.
  if db.warningSoundYellow == "bossWarning" then
    db.warningSoundYellow = "alarmBell"
  end
  if db.warningSoundRed == "bossWarning" then
    db.warningSoundRed = "alarmBell"
  end
  -- 1.0.4 SOP26 bells only: saved non-bell picks fall
  -- through WarningSoundDef below to colour defaults.
  if type(db.warningSounds) ~= "boolean" then
    db.warningSounds = false
  end
  -- 1.0.3 (Thaxtin): grouped-only guard defaults ON;
  -- master Warning Sounds still defaults OFF above.
  if type(db.warningSoundsGroupedOnly) ~= "boolean" then
    db.warningSoundsGroupedOnly = true
  end
  if not D.WarningSoundDef(db.warningSoundYellow) then
    db.warningSoundYellow = "auctionBell"
  end
  if not D.WarningSoundDef(db.warningSoundRed) then
    db.warningSoundRed = "alarmBell"
  end
  db.warningSoundDelay =
    D.ClampWarningSoundDelay(db.warningSoundDelay)
  return db
end
-- Master + grouped-only gate (1.0.3): sounds play
-- only when master is on and, if the indented tick is
-- on, the player is currently grouped. Preview is not
-- gated -- it answers the player's own click.
function D.WarningSoundsEnabled(db, grouped)
  if type(db) ~= "table" or db.warningSounds ~= true then
    return false
  end
  if db.warningSoundsGroupedOnly ~= false
    and grouped ~= true then
    return false
  end
  return true
end
-- Aggregate readable warning level across plates:
-- 0 none, 1 yellow, 2 red. Secret/unknown/green/blue/hidden
-- never count -- sounds fire on readable transitions only,
-- the secret band cannot be read to trigger honestly.
function D.WarningLevel(state)
  if state == "red" then return 2 end
  if state == "yellow" then return 1 end
  return 0
end
-- Pure transition decision: play "yellow"/"red"/nil.
-- Only on a rise to that level. Yellow -> red
-- escalation always sounds (0.4.55), even inside the
-- shared sound-delay quiet period (0.4.54) -- unless
-- red was the colour that sounded last, which makes
-- it a red->yellow->red bounce repeat, and the delay
-- suppresses those. Every other rise waits out the
-- delay from lastPlayed (the single time either
-- colour last sounded). Callers still record the new
-- aggregate level on every refresh, suppressed or
-- not (state tracked, no queue).
function D.WarningSoundDecision(prevLevel, level, now,
    lastPlayed, enabled, delay, lastPlayedLevel)
  if not enabled then return nil end
  if type(level) ~= "number" or level <= (prevLevel or 0) then
    return nil
  end
  local escalation = (prevLevel or 0) == 1 and level >= 2
    and lastPlayedLevel ~= 2
  local quiet = D.ClampWarningSoundDelay(delay)
  if not escalation
    and type(lastPlayed) == "number"
    and type(now) == "number"
    and now - lastPlayed < quiet then
    return nil
  end
  return level >= 2 and "red" or "yellow"
end

-- Plate label decision from readable state only. The % value itself
-- never reaches here (blind sink in Plates.lua).
-- status: readable band or nil; statusSecret: bool; hasPct: the
-- detailed call returned a non-nil scaled % (nil-check only upstream).
-- Returns show (bool), colourKey, you (bool: mob is on the player).
function D.LabelState(status, statusSecret, hasPct)
  if not hasPct and not statusSecret and status == nil then
    return false, "neutral", false -- not on the threat table
  end
  if statusSecret then
    return hasPct and true or false, "neutral", false
  end
  if status == nil then return false, "neutral", false end
  if status >= 2 then return true, "red", true end
  if status == 1 then return true, "yellow", false end
  return true, "green", false
end

-- Plate label offset (0.1.8, live-measured): peers anchor label text
-- to the healthBar side with a 4px gap (Sexy/NKThreat/Senpai/NToT),
-- but IMAGE's level box sits right of the bar, ~44 units wide, so
-- the old +16 start hid the % digits under the box (Thaxtin
-- 2026-12-25 screenshot: only "%" peeking out, holder half under).
-- Label starts past the box plus the peer gap; on stock plates the
-- same offset just leaves clear space. Coexistence anchor only --
-- no IMAGE detection or yield (Thaxtin ruling).
D.PLATE_LEVEL_BOX_W = 44
D.PLATE_LABEL_GAP = 4
function D.PlateLabelOffset()
  return D.PLATE_LEVEL_BOX_W + D.PLATE_LABEL_GAP
end

-- Threat window title (ForeverMeter shape: "Threat - <target>").
-- Readable name truncated here; secret name never reaches Lua --
-- Meter.lua blind-sinks it and the title width truncates visually.
D.THREAT_TITLE_NAME_MAX = 24
function D.ThreatTitle(index, name)
  local prefix = tostring(index or 1)
    .. ". Threat"
  if type(name) ~= "string" or name == "" then
    return prefix .. " (no target)"
  end
  if #name > D.THREAT_TITLE_NAME_MAX then
    name = name:sub(1, D.THREAT_TITLE_NAME_MAX - 3) .. "..."
  end
  return prefix .. " - " .. name
end

-- Role ladder: manual override > assigned role / MAINTANK >
-- tank form/aura > cached last-known > dps.
-- signals: override ("auto"|"tank"|"healer"|"dps"), assigned ("TANK"|"DAMAGER"|
-- "HEALER"|"NONE"|nil when secret/unreadable), maintank (bool|nil),
-- formTank (bool|nil), auraTank (bool|nil), cached ("tank"|"healer"|"dps"|nil).
-- Returns role ("tank"|"healer"|"dps"), source string. Healer
-- emblem logic matches DPS: aggro is bad (yellow insecure, red held).
function D.ResolveRole(signals)
  signals = signals or {}
  if signals.override == "tank" then return "tank", "override" end
  if signals.override == "healer" then return "healer", "override" end
  if signals.override == "dps" then return "dps", "override" end
  -- Druid form is definitive (Threat Plates class fallback,
  -- Nameplate.lua PLAYER_IS_TANK_BY_CLASS): readable non-bear
  -- form beats assigned/aura/cache tank signals. John feral
  -- solo non-bear green swords 2026-12-28.
  if signals.druidFormTank == true then return "tank", "form" end
  if signals.druidFormTank == false then return "dps", "form" end
  if signals.assigned == "TANK" or signals.maintank then
    return "tank", "assigned"
  end
  if signals.assigned == "HEALER" then
    return "healer", "assigned"
  end
  if signals.assigned == "DAMAGER" then
    return "dps", "assigned"
  end
  if signals.formTank or signals.auraTank then
    return "tank", "form"
  end
  if signals.formTank == false and signals.auraTank == false then
    return "dps", "form"
  end
  if signals.cached == "tank" or signals.cached == "healer"
    or signals.cached == "dps" then
    return signals.cached, "cached"
  end
  return "dps", "default"
end

-- Titan/broker bar text: resolved role only (Thaxtin
-- 0.4.29 -- a twelve-window mode list on the bar is a
-- mess; the window list lives in the tooltip).
local ROLE_LABEL = { tank = "Tank", healer = "Healer",
  dps = "DPS" }
function D.RoleLabel(role)
  return ROLE_LABEL[role] or "DPS"
end
-- Feed label is the acronym exactly (SOP 23:
-- label = acronym, text = useful info; Titan/Bazooka
-- hosts render label .. ": " .. text, so a separator
-- baked into the label doubles it live -- "IDATA: :
-- DPS"). The standalone bar replicates that rendered
-- Titan text from the same source: RoleBarText adds
-- the separator bar-side only (peer ITIME Titan.lua
-- label = "ITIME", bar prefix "ITIME: "; IMOB's
-- "IMOB: " is its native Titan buttonTextFunction
-- pair, a different route). Minimap carries no label
-- text (icon only; tooltip header acronym + version).
D.BROKER_LABEL = "IDATA"
function D.BrokerBarText(role)
  return D.RoleLabel(role)
end

-- Tank form ids on Forever: Bear 5, Dire Bear 8, Defensive Stance 18.
-- (BEAR_FORM constant is nil on Forever — shipped trap, use numbers.)
function D.IsTankForm(formID)
  return formID == 5 or formID == 8 or formID == 18
end

local STATUS_WORD = {
  [0] = "below tank", [1] = "above tank",
  [2] = "insecure aggro", [3] = "aggro",
}
local STATUS_FILL = { [0] = 25, [1] = 50, [2] = 75, [3] = 100 }

function D.StatusWord(status) return STATUS_WORD[status] end
function D.StatusFill(status) return STATUS_FILL[status] or 0 end

-- Threat collector rows from pre-guarded entries.
-- entry: { name, class, isPlayer, isTanking, status, rawPct,
--          secret (bool: detailed values were secret) }
-- Numeric entries: tank pinned 100, others raw %, sorted descending.
-- Secret entries: status-word fallback rows (ForeverMeter shape),
-- sorted by status descending after numeric rows. Entries with no
-- status and no numbers are omitted (not on the threat table).
-- Returns rows, anyNumeric. Row: { name, class, isPlayer, pct|nil,
-- word|nil, fill (0-100 bar), warn (bool), status }
function D.BuildThreatRows(entries)
  local numeric, fallback = {}, {}
  for _, e in ipairs(entries or {}) do
    if e.secret then
      if e.status ~= nil then
        fallback[#fallback + 1] = {
          name = e.name, class = e.class, isPlayer = e.isPlayer,
          pct = nil, word = STATUS_WORD[e.status],
          fill = STATUS_FILL[e.status] or 0,
          warn = e.status == 1, status = e.status,
          isPet = e.isPet == true,
        }
      end
    elseif e.status ~= nil and e.rawPct ~= nil then
      local pct = e.isTanking and 100 or e.rawPct
      numeric[#numeric + 1] = {
        name = e.name, class = e.class, isPlayer = e.isPlayer,
        pct = pct, word = nil, fill = math.min(pct, 100),
        warn = e.status == 1, status = e.status,
        isPet = e.isPet == true,
      }
    end
  end
  table.sort(numeric, function(a, b)
    if a.pct ~= b.pct then return a.pct > b.pct end
    return (a.name or "") < (b.name or "")
  end)
  table.sort(fallback, function(a, b)
    if a.status ~= b.status then return a.status > b.status end
    return (a.name or "") < (b.name or "")
  end)
  local rows = {}
  for _, r in ipairs(numeric) do rows[#rows + 1] = r end
  for _, r in ipairs(fallback) do rows[#rows + 1] = r end
  return rows, #numeric > 0
end

-- Meter rows (any Blizzard mode), readable path only (secret path renders blind in
-- Meter.lua, API order kept). sources: { name, class, total,
-- perSecond, isLocalPlayer }; sessionTotal readable number or nil.
-- Returns rows in input order with pct|nil attached.
function D.BuildMeterRows(sources, sessionTotal)
  local rows = {}
  for i, s in ipairs(sources or {}) do
    local pct = nil
    if sessionTotal and sessionTotal > 0 and s.total then
      pct = s.total / sessionTotal * 100
    end
    rows[i] = {
      name = s.name, class = s.class, total = s.total,
      perSecond = s.perSecond, isLocalPlayer = s.isLocalPlayer,
      pct = pct,
    }
  end
  return rows
end

-- Meter modes (0.1.2, Thaxtin: all modes Blizzard offers, plus
-- Threat). Blizzard modes read C_DamageMeter via Enum.DamageMeterType
-- feature-detection in Meter.lua; Threat is our own collector.
-- DPS/HPS are NOT the Dps/Hps enum sessions (0.1.7 peer pipe,
-- Thaxtin live: ours erratic, ForeverMeter steady): peer DPS mode
-- is the DamageDone session showing the amountPerSecond column,
-- HPS likewise HealingDone (research/peer-plumbing.md meter
-- section + 0.1.6 addendum: FM PerSecond, EUI AmountPerSecond).
-- So dps/hps feature-detect on DamageDone/HealingDone; saved
-- mode keys unchanged.
-- kind: "total" | "perSecond" | "count" | "threat" | "loot".
D.MODES = {
  { key = "damage", label = "Damage", enum = "DamageDone",
    kind = "total" },
  { key = "dps", label = "DPS", enum = "DamageDone",
    kind = "perSecond" },
  { key = "threat", label = "Threat", enum = nil, kind = "threat" },
  { key = "healing", label = "Healing", enum = "HealingDone",
    kind = "total" },
  { key = "hps", label = "HPS", enum = "HealingDone",
    kind = "perSecond" },
  { key = "absorbs", label = "Absorbs", enum = "Absorbs",
    kind = "total" },
  { key = "interrupts", label = "Interrupts", enum = "Interrupts",
    kind = "count" },
  { key = "dispels", label = "Dispels", enum = "Dispels",
    kind = "count" },
  { key = "damageTaken", label = "Damage Taken",
    enum = "DamageTaken", kind = "total" },
  { key = "avoidableDamageTaken", label = "Avoidable Damage Taken",
    short = "Avoidable Taken",
    enum = "AvoidableDamageTaken", kind = "total" },
  { key = "deaths", label = "Deaths", enum = "Deaths",
    kind = "count" },
  { key = "enemyDamageTaken", label = "Enemy Damage Taken",
    short = "Enemy Damage",
    enum = "EnemyDamageTaken", kind = "total" },
  -- Loot Rolls (0.4.37, Thaxtin): thirteenth mode/window,
  -- session log from C_LootHistory (peer route), no enum.
  { key = "lootRolls", label = "Loot Rolls", enum = nil,
    kind = "loot" },
}
local MODE_BY_KEY = {}
for _, def in ipairs(D.MODES) do MODE_BY_KEY[def.key] = def end

function D.ModeDef(mode) return MODE_BY_KEY[mode] end
function D.ValidMode(mode) return MODE_BY_KEY[mode] ~= nil end
function D.ModeLabel(mode)
  local def = MODE_BY_KEY[mode]
  return def and def.label or "Damage"
end
function D.IsThreatMode(mode) return mode == "threat" end
function D.IsLootMode(mode) return mode == "lootRolls" end
-- Short label for the meter button; full label in title + menu.
function D.ModeShortLabel(mode)
  local def = MODE_BY_KEY[mode]
  if not def then return "Damage" end
  return def.short or def.label
end

-- Modes actually offered: Threat always; a Blizzard mode only when
-- its Enum.DamageMeterType entry exists (missing enum = absent from
-- the menu, never an error). enumTable nil = nothing feature-detected
-- yet, so every Blizzard mode is assumed present (bench default).
function D.AvailableModes(enumTable)
  local out = {}
  for _, def in ipairs(D.MODES) do
    if def.kind == "threat" or def.kind == "loot"
      or enumTable == nil
      or enumTable[def.enum] ~= nil then
      out[#out + 1] = def
    end
  end
  return out
end

-- Saved-mode migration: old 0.1.1 values ("damage"/"threat") stay
-- valid as-is; unknown values and modes whose enum vanished fall
-- back to Damage (John Proof first-login default).
function D.MigrateMode(saved, enumTable)
  local def = MODE_BY_KEY[saved]
  if not def then return "damage" end
  if def.kind ~= "threat" and def.kind ~= "loot"
    and enumTable ~= nil
    and enumTable[def.enum] == nil then
    return "damage"
  end
  return saved
end

-- Cycle through available modes (menu is primary; kept for slash /
-- future keybind use).
function D.NextMode(mode, enumTable)
  local avail = D.AvailableModes(enumTable)
  for i, def in ipairs(avail) do
    if def.key == mode then
      return avail[i % #avail + 1].key
    end
  end
  return "damage"
end
function D.NextSession(session)
  return session == "overall" and "current" or "overall"
end
function D.ValidSession(s) return s == "current" or s == "overall" end

-- Menu categories (0.4.42, Thaxtin 06:23 EST:
-- "categorize menu with windows, plates, modes with a
-- collapse"): the window Menu is three collapsible
-- sections -- Modes (modes + session), Plates (plate
-- ticks, sounds), then Window (window actions/ticks),
-- so the combat sections stay together (0.4.45,
-- Thaxtin 06:27 EST: "modes plates then window") --
-- under Role (0.4.43: Role on very top, above Modes,
-- Thaxtin 06:24 EST), with Settings last (0.4.47,
-- Thaxtin 06:29 EST: "settings at the bottom"). Open/closed is SAVED
-- (db.menuSections), so the menu reopens the way it was
-- left; fresh defaults Modes open, Window/Plates closed,
-- one click on a header expands either. A nil sections
-- table (bench/legacy callers) reads all-open so no
-- entry is ever silently hidden by missing state.
D.MENU_SECTIONS = {
  { key = "modes", label = "Modes", defaultOpen = true },
  { key = "plates", label = "Plates", defaultOpen = false },
  { key = "window", label = "Window", defaultOpen = false },
}
function D.MenuSectionOpen(sections, key)
  if type(sections) ~= "table" then return true end
  if type(sections[key]) == "boolean" then
    return sections[key]
  end
  for _, def in ipairs(D.MENU_SECTIONS) do
    if def.key == key then return def.defaultOpen end
  end
  return true
end
function D.NormalizeMenuSections(db)
  db = type(db) == "table" and db or {}
  if type(db.menuSections) ~= "table" then
    db.menuSections = {}
  end
  for _, def in ipairs(D.MENU_SECTIONS) do
    if type(db.menuSections[def.key]) ~= "boolean" then
      db.menuSections[def.key] = def.defaultOpen
    end
  end
  return db
end
function D.ToggleMenuSection(db, key)
  db = D.NormalizeMenuSections(db)
  for _, def in ipairs(D.MENU_SECTIONS) do
    if def.key == key then
      db.menuSections[key] = not db.menuSections[key]
      return db.menuSections[key]
    end
  end
  return nil
end
-- Distinct Menu markers (0.4.48, Thaxtin 06:31 EST):
-- the selected-entry arrow and collapse arrow read as
-- the same mark. Sections now use bracketed +/- and
-- selected entries a star -- plain ASCII, safe in the
-- client font (the check glyph was dropped in 0.1.5).
function D.MenuSectionMarker(open)
  return open and "[-] " or "[+] "
end
function D.MenuSelectedMarker(selected)
  return selected and "* " or "  "
end

-- Window Menu model (0.2.0, ForeverMeter header shape): mode and
-- session both live in the one Menu, checked entries, no big
-- header button row. Session entries grey out in Threat, which
-- ignores the session toggle. Pure list; Meter.lua renders it.
function D.MenuModel(state, enumTable, windowCount, opts)
  state = type(state) == "table" and state or {}
  opts = type(opts) == "table" and opts or {}
  -- Role on the very top, above Modes (0.4.43,
  -- Thaxtin 06:24 EST): it steers the swords and the
  -- Titan text, so it is not buried in Plates.
  local out = { { kind = "role",
      label = "Role: " .. (opts.roleOverride or "auto"),
      selected = false, enabled = true } }
  local function section(key)
    local open = D.MenuSectionOpen(opts.menuSections, key)
    for _, def in ipairs(D.MENU_SECTIONS) do
      if def.key == key then
        out[#out + 1] = { kind = "section", key = key,
          label = def.label, open = open,
          selected = false, enabled = true }
      end
    end
    return open
  end
  local function add(entry) out[#out + 1] = entry end
  if section("modes") then
    for _, def in ipairs(D.AvailableModes(enumTable)) do
      add({ kind = "mode", key = def.key,
        label = def.label, selected = state.mode == def.key,
        enabled = true })
    end
    add({ kind = "header", label = "Session" })
    local threat = state.mode == "threat"
      or state.mode == "lootRolls"
    for _, sess in ipairs({ "current", "overall" }) do
      add({ kind = "session", key = sess,
        label = sess == "current" and "Current fight"
          or "Overall",
        selected = (state.session or "current") == sess,
        enabled = not threat })
    end
    -- Include Pets last in Modes, indented (0.4.51,
    -- Thaxtin 06:37 EST): it shapes every mode's rows
    -- (Damage, Threat, Healing), so it is a modifier
    -- under Modes, not a Window entry. Default off.
    add({ kind = "includePets",
      label = "    Include Pets",
      selected = opts.includePets == true, enabled = true })
  end
  -- Functional ticks live in the Menu (Thaxtin 0.4.0);
  -- appearance alone stays in Settings.
  if section("plates") then
    add({ kind = "plateEmblem",
      label = "Crossed Swords Emblem",
      selected = opts.plateEmblem ~= false, enabled = true })
    add({ kind = "plateHolder",
      label = "Holder Name",
      selected = opts.plateHolder ~= false, enabled = true })
    add({ kind = "platePct",
      label = "Threat %",
      selected = opts.platePct ~= false, enabled = true })
    -- Warning Sound pickers stay in Settings (0.4.50);
    -- the two enable ticks also live in the shared
    -- minimap/Titan right-click menu (1.0.4, Thaxtin),
    -- never in this window Menu.
  end
  if section("window") then
    add({ kind = "duplicate",
      label = "Duplicate Window", selected = false,
      enabled = (windowCount or 1) < D.MAX_WINDOWS })
    add({ kind = "sizeAll",
      label = "Size All Windows Like This", selected = false,
      enabled = (windowCount or 1) > 1 })
    add({ kind = "defaultSize",
      label = "Default Window Size", selected = false,
      enabled = true })
    add({ kind = "lock",
      label = "Lock Windows",
      selected = opts.locked == true, enabled = true })
    -- Auto-Reset in Instance lives in Settings only
    -- (0.4.44, Thaxtin 06:25 EST): a set-once choice,
    -- not an everyday Menu tick.
    add({ kind = "hideOOC",
      label = "Hide Out of Combat",
      selected = state.hideOOC == true, enabled = true })
    add({ kind = "hideSolo",
      label = "Hide When Solo",
      selected = state.hideSolo == true, enabled = true })
    add({ kind = "classIcons",
      label = "Class Icons",
      selected = opts.classIcons ~= false, enabled = true })
  end
  -- Settings last (0.4.47, Thaxtin 06:29 EST:
  -- "settings at the bottom"): the plainly labelled
  -- way to the panel's Settings tab (0.4.41) sits
  -- below Role and every section, always visible
  -- regardless of folding.
  add({ kind = "settings", label = "Settings",
    selected = false, enabled = true })
  return out
end
-- Which source field a mode's value column shows (0.1.5 fix:
-- DPS/HPS rendered totalAmount with a "/s" suffix, so a 1.6K
-- fight total read as 1.6K per second -- Thaxtin live catch).
-- Per-second modes show amountPerSecond (peer mechanism,
-- research/peer-plumbing.md meter section); if that field is
-- absent, fall back to the plain total with NO "/s" suffix --
-- never label a total as per-second. Total/count modes always
-- show totalAmount plain. Returns field name, suffix.
function D.MeterValueField(kind, hasPerSecond)
  if kind == "perSecond" and hasPerSecond then
    return "amountPerSecond", "/s"
  end
  return "totalAmount", ""
end

-- Readable per-second value, FM PerSecond shape (0.1.7): the
-- API amountPerSecond when it is a positive readable number;
-- when the API gives 0/nil (out of combat), total/duration.
-- READABLE ONLY -- callers pass nil for anything secret, so no
-- comparison ever touches a secret. Returns number or nil.
function D.PerSecondValue(total, perSecond, durationSeconds)
  if type(perSecond) == "number" and perSecond > 0 then
    return perSecond
  end
  if type(total) == "number" and type(durationSeconds) == "number"
    and durationSeconds > 0 then
    return total / durationSeconds
  end
  if type(perSecond) == "number" then return perSecond end
  return nil
end

-- Readable meter value, peer shape (0.1.6 addendum in
-- research/peer-plumbing.md): ForeverMeter FormatValue tiers --
-- >=1M two decimals, >=1000 one decimal k, under 10 keeps one
-- decimal so 0.8/s never reads 0, else floor. READABLE ONLY:
-- never call on a secret (comparisons throw); secret values go
-- through the blind sinks in Meter.lua. AbbreviateNumbers bare
-- is never used on a float: under 1000 it returns raw decimals
-- (peer-confirmed, the 74.22727272727273/s live print).
function D.FormatMeterValue(v)
  if type(v) ~= "number" then return "" end
  if v >= 1000000 then return string.format("%.2fM", v / 1000000) end
  if v >= 1000 then return string.format("%.1fk", v / 1000) end
  if v < 10 and v ~= math.floor(v) then
    return string.format("%.1f", v)
  end
  return tostring(math.floor(v))
end

-- Row column math (peer structure): value column is right-
-- anchored and self-sizing; name RIGHT anchors to value LEFT
-- minus this gap, so the name truncates and can never overlap
-- the value at any width, min included.
D.METER_NAME_VALUE_GAP = 4
function D.MeterNameWidth(windowW, valueW)
  -- row inset 3 each side (peer), name starts 5 into the bar,
  -- value right-anchored 3 from the bar edge
  return (windowW - 6) - 5 - D.METER_NAME_VALUE_GAP - (valueW + 3)
end

-- Percent column format: whole number (100%, not 100.0%).
function D.FormatMeterPct(pct)
  return string.format("%.0f%%", pct)
end

-- Count-mode aggregation (0.2.4, corrected 0.2.5). Peer
-- evidence (research addendum 2026-12-26): EllesmereUI treats
-- Deaths as per-death entries -- value column is death time
-- (blank on Overall), bar max fixed 1, rows shown only with a
-- readable deathRecapID > 0; totalAmount is not a death count.
-- Interrupts/Dispels are its count modes: totalAmount shown
-- as the count (Blizzard-aggregated per player). ForeverMeter
-- renders rows as-is. ThreatClassic2 has no DamageMeter modes.
-- So: Deaths count = entries per player, totalAmount ignored,
-- entries without a readable positive recap ID dropped (the
-- duplicate unkeyed "Griff 0" rows Thaxtin saw live).
-- Interrupts/Dispels keep sum-of-readable-totals when positive
-- (aggregated totals), else entry count. Unkeyed (secret
-- identity) entries cannot be grouped without reading a
-- secret: kept as blind rows after grouped rows; Meter blanks
-- their Deaths value instead of printing a misleading 0.
-- entries: { key, name, class, isLocalPlayer, total, recap,
-- recapKnown, src }. Sorted count desc, name asc ties.
function D.AggregateCountRows(entries, modeKey)
  local groups, order, unkeyed = {}, {}, {}
  for _, e in ipairs(entries or {}) do
    if type(e) == "table" and modeKey == "deaths"
      and not (e.recapKnown and type(e.recap) == "number"
        and e.recap > 0) then
      -- No readable positive recap: not a displayable death
      -- (EllesmereUI IsDisplayableDeath shape).
    elseif type(e) == "table" and e.key ~= nil then
      local g = groups[e.key]
      if not g then
        g = { key = e.key, name = e.name, class = e.class,
          isLocalPlayer = e.isLocalPlayer, src = e.src,
          entries = 0, totalSum = 0 }
        groups[e.key] = g
        order[#order + 1] = g
      end
      g.entries = g.entries + 1
      if type(e.total) == "number" then
        g.totalSum = g.totalSum + e.total
      end
      if e.isLocalPlayer then g.isLocalPlayer = true end
    elseif type(e) == "table" then
      unkeyed[#unkeyed + 1] = { key = nil, name = e.name,
        class = e.class, isLocalPlayer = e.isLocalPlayer,
        src = e.src, entries = 1, count = nil, pct = nil }
    end
  end
  local sum = 0
  for _, g in ipairs(order) do
    if modeKey == "deaths" then
      g.count = g.entries
    else
      g.count = g.totalSum > 0 and g.totalSum or g.entries
    end
    sum = sum + g.count
  end
  table.sort(order, function(a, b)
    if a.count ~= b.count then return a.count > b.count end
    return (a.name or "") < (b.name or "")
  end)
  local rows, maxCount = {}, 0
  for _, g in ipairs(order) do
    g.pct = sum > 0 and g.count / sum * 100 or nil
    if g.count > maxCount then maxCount = g.count end
    rows[#rows + 1] = g
  end
  for _, g in ipairs(unkeyed) do rows[#rows + 1] = g end
  return rows, maxCount
end

-- Death identity cache (0.2.8). Thaxtin live 2026-12-26
-- rejected the peer as-is shape: in combat Deaths was a long
-- list, each death its own line; he wants per-player counts
-- in combat too, without the 0.2.4 spasm. deathRecapID is
-- NeverSecret and unique per death (EllesmereUI evidence,
-- research addendum), so it is the stable join key: whenever
-- an entry's identity is readable, cache[recap] = identity;
-- when identity goes secret mid-fight, the readable recap
-- still resolves to the cached player and the death counts
-- under them. One shape always: aggregated groups (count
-- desc) plus an unkeyed tail only for deaths never yet seen
-- readable (brand-new mid-fight), which join their group
-- once readable -- no whole-shape flip, no spasm. Session
-- only, never SavedVariables; bounded FIFO; cleared on
-- Reset. Secrets are never read or compared: recap enters
-- readable-only (Meter), identity only when readable.
D.DEATH_CACHE_MAX = 512
function D.NewDeathCache()
  return { map = {}, order = {}, seen = {}, seenOrder = {},
    feignRecaps = {}, feignMarks = {} }
end
function D.ClearDeathCache(cache)
  if type(cache) == "table" then
    cache.map, cache.order = {}, {}
    cache.seen, cache.seenOrder = {}, {}
    cache.feignRecaps, cache.feignMarks = {}, {}
  end
  return cache
end

-- Feign Death filtering (0.2.9, Thaxtin ordered). Peer
-- mechanism (EllesmereUI, research addendum 2026-12-26):
-- prospective UNIT_SPELLCAST_SUCCEEDED 5384 watch, caster
-- GUID readable-only, secret spellID bail; marks cleared
-- at combat/encounter start and on readable 0 HP / leaving
-- group. Adapted narrower than EUI's GUID-wide filter: we
-- tag only the specific new recapID first seen during the
-- feign window and exclude only it from counts, so the
-- hunter's real deaths still count and historical entries
-- already seen stay counted (they cannot be unpicked --
-- honest from Reset/load onward). An entry first seen with
-- secret identity stays unresolved: when identity reads
-- plain later, it tags only if first-seen fell inside a
-- matching mark's window. Mark history is session-only
-- (bounded by the death cache cap), cleared on Reset.
-- Feign lasts at most ~6 minutes; stand/0-HP/segment
-- clears end a mark sooner, expiry bounds the rest.
D.FEIGN_SPELL_ID = 5384
D.FEIGN_WINDOW = 360
local function EnsureFeign(cache)
  if not cache then return false end
  cache.seen = cache.seen or {}
  cache.seenOrder = cache.seenOrder or {}
  cache.feignRecaps = cache.feignRecaps or {}
  cache.feignMarks = cache.feignMarks or {}
  return true
end
-- Mark a feign cast. guid/name/unit readable-only (Meter
-- guards); either identity may be nil, not both.
function D.MarkFeign(cache, guid, name, unit, now)
  if not EnsureFeign(cache) then return end
  if guid == nil and name == nil then return end
  if type(now) ~= "number" then return end
  cache.feignMarks[#cache.feignMarks + 1] = {
    guid = guid, name = name, unit = unit,
    start = now, ends = now + D.FEIGN_WINDOW }
  while #cache.feignMarks > D.DEATH_CACHE_MAX do
    table.remove(cache.feignMarks, 1)
  end
end
-- End active marks (stand, 0 HP, segment start, left
-- group): history stays for unresolved entries, but an
-- entry first seen at/after the end counts. matchFn(mark)
-- optional; nil ends every active mark.
function D.EndFeignMarks(cache, now, matchFn)
  if not EnsureFeign(cache) then return end
  if type(now) ~= "number" then return end
  for _, m in ipairs(cache.feignMarks) do
    if m.ends > now and (not matchFn or matchFn(m)) then
      m.ends = now
    end
  end
end
local function FeignMatch(cache, e, firstSeen)
  for _, m in ipairs(cache.feignMarks) do
    if firstSeen >= m.start and firstSeen < m.ends
      and ((m.guid ~= nil and e.key == m.guid)
        or (m.name ~= nil and (e.key == m.name
          or e.name == m.name))) then
      return true
    end
  end
  return false
end
-- Observe Deaths entries (Meter scans both sessions on
-- its tick, so first-seen timing holds even when no
-- Deaths window is showing). Records first-seen per
-- recap, tags feign recaps, resolves identities that
-- have become readable. Entries seen before any mark
-- are historical: never tagged after the fact.
function D.ObserveDeaths(cache, entries, now)
  if not EnsureFeign(cache) then return end
  if type(now) ~= "number" then now = 0 end
  for _, e in ipairs(entries or {}) do
    if type(e) == "table" and e.recapKnown
      and type(e.recap) == "number" and e.recap > 0 then
      local seen = cache.seen[e.recap]
      if not seen then
        seen = { firstSeen = now, resolved = false }
        cache.seen[e.recap] = seen
        cache.seenOrder[#cache.seenOrder + 1] = e.recap
        while #cache.seenOrder > D.DEATH_CACHE_MAX do
          local old = table.remove(cache.seenOrder, 1)
          cache.seen[old] = nil
          cache.feignRecaps[old] = nil
        end
      end
      if not seen.resolved and e.key ~= nil then
        seen.resolved = true
        if FeignMatch(cache, e, seen.firstSeen) then
          cache.feignRecaps[e.recap] = true
        end
      end
    end
  end
end
function D.IsFeignRecap(cache, recap)
  return cache ~= nil and cache.feignRecaps ~= nil
    and recap ~= nil and cache.feignRecaps[recap] == true
end
local function LearnDeath(cache, e)
  if not (cache and e.recapKnown
    and type(e.recap) == "number" and e.recap > 0
    and e.key ~= nil) then return end
  if not cache.map[e.recap] then
    cache.order[#cache.order + 1] = e.recap
    while #cache.order > D.DEATH_CACHE_MAX do
      cache.map[table.remove(cache.order, 1)] = nil
    end
  end
  cache.map[e.recap] = { key = e.key, name = e.name,
    class = type(e.class) == "string" and e.class or nil,
    isLocalPlayer = e.isLocalPlayer }
end

-- Count rows (0.2.8). Deaths: always aggregated via the
-- recap identity cache above, in and out of combat.
-- Interrupts/Dispels have no recapID or other stable
-- per-entry id to cache against, so they keep the 0.2.6
-- stable rule -- API rows as-is in combat or on any secret
-- identity, aggregation only out of combat with the whole
-- set readable -- rather than inventing a join. Returns
-- rows, maxCount, aggregated (bool).
function D.CountRows(entries, modeKey, inCombat, cache, now)
  local kept, allKeyed = {}, true
  for _, e in ipairs(entries or {}) do
    if type(e) == "table" then
      if modeKey == "deaths"
        and not (e.recapKnown and type(e.recap) == "number"
          and e.recap > 0) then
        -- Not a displayable death (0.2.5 filter).
      else
        kept[#kept + 1] = e
        if e.key == nil then allKeyed = false end
      end
    end
  end
  if modeKey == "deaths" then
    -- Feign filtering (0.2.9): observe first (tags new
    -- feign recaps, resolves secret-first-seen entries),
    -- then exclude tagged recaps from counts both shapes.
    D.ObserveDeaths(cache, kept, now)
    local counted = {}
    for _, e in ipairs(kept) do
      if not D.IsFeignRecap(cache, e.recap) then
        counted[#counted + 1] = e
      end
    end
    kept = counted
    for _, e in ipairs(kept) do LearnDeath(cache, e) end
    local resolved = {}
    for i, e in ipairs(kept) do
      local id = e.key == nil and cache
        and cache.map[e.recap] or nil
      if id then
        resolved[i] = { key = id.key, name = id.name,
          class = id.class,
          isLocalPlayer = id.isLocalPlayer,
          total = e.total, recap = e.recap,
          recapKnown = true, src = e.src }
      else
        resolved[i] = e
      end
    end
    local rows, maxCount =
      D.AggregateCountRows(resolved, modeKey)
    return rows, maxCount, true
  end
  if inCombat or not allKeyed then
    local rows = {}
    for _, e in ipairs(kept) do
      rows[#rows + 1] = { key = nil, name = e.name,
        class = e.class, isLocalPlayer = e.isLocalPlayer,
        src = e.src, entries = 1, count = nil, pct = nil }
    end
    return rows, 0, false
  end
  local rows, maxCount = D.AggregateCountRows(kept, modeKey)
  return rows, maxCount, true
end

-- Which row renders at window slot i (0.2.7). Count modes:
-- countRows is the whole list -- aggregated rows can be far
-- fewer than raw sources (19 deaths, 4 players), and slots
-- past #countRows must hide, NEVER fall back to raw
-- sources[idx]: that fallback printed duplicate
-- "Griff Wildheart 0" rows under the real counts (Thaxtin
-- live 2026-12-26). Non-count modes read sources directly.
-- Returns agg (count row or nil), src (source or nil).
function D.MeterRowAt(countRows, sources, i, scroll,
  visibleRows)
  if i > visibleRows then return nil, nil end
  local idx = i + scroll
  if countRows then
    local agg = countRows[idx]
    return agg, agg and agg.src or nil
  end
  return nil, sources and sources[idx] or nil
end

function D.ValidRoleOverride(r)
  return r == "auto" or r == "tank" or r == "healer"
    or r == "dps"
end
function D.NextRoleOverride(r)
  if r == "auto" then return "tank" end
  if r == "tank" then return "healer" end
  if r == "healer" then return "dps" end
  return "auto"
end

-- Meter windows (0.1.3 two windows; 0.3.1 duplicate up to
-- thirteen, Thaxtin: one per mode). Fresh install starts with
-- ONE window; Duplicate Window in the Menu adds more. Each
-- window owns mode,
-- session, position, size and shown/hidden; background opacity is
-- shared. Pure state math here, frames in Meter.lua.
-- Geometry (0.2.0, ForeverMeter compact shape, study addendum):
-- ONE 18px header strip (title left, small Menu + X right, the
-- header itself is the drag surface), bars 16 high by
-- default on a 17 pitch directly under it, inset 3, bottom
-- pad 3. Bar height is an Appearance choice (0.4.21,
-- 12-24): pitch is always height + 1, so the one-pixel gap
-- survives at every size. Defaults are
-- peer width 260; fresh height five rows (party of five;
-- 0.4.18 lock lives in the header, no spare row needed).
-- Min width
-- fits title + Menu (44) + X (16) + gaps; min height header +
-- 3 rows. (0.1.9 was header 52 + pitch 20 + inset 10, default
-- 280x260 -- Thaxtin live: "still ugly... nothing like forever
-- meter", tall empty transparent boxes.)
D.MAX_WINDOWS = 13
D.METER_MIN_W, D.METER_MAX_W = 200, 560
D.METER_MIN_ROWS, D.METER_MAX_ROWS = 3, 25
D.METER_HEADER_H, D.METER_ROW_H = 18, 16
D.METER_ROW_PITCH, D.METER_BOTTOM_PAD = 17, 3
D.BAR_HEIGHT_MIN, D.BAR_HEIGHT_MAX = 12, 24
-- Appearance bar height (0.4.21): integer 12-24, default
-- the peer 16. Junk falls back to 16, never a broken row.
function D.ClampBarHeight(v)
  if type(v) ~= "number" then return D.METER_ROW_H end
  return math.max(D.BAR_HEIGHT_MIN,
    math.min(D.BAR_HEIGHT_MAX, math.floor(v + 0.5)))
end
function D.MeterRowPitch(barHeight)
  return D.ClampBarHeight(barHeight) + 1
end
-- Class icon scales with the bar: 14 in the default 16
-- row, two pixels of breathing room at every height.
function D.MeterIconSize(barHeight)
  return D.ClampBarHeight(barHeight) - 2
end
D.METER_ROW_INSET = 3
D.METER_MENU_W, D.METER_RESET_W = 44, 38
D.METER_CLOSE_W, D.METER_HEADER_BTN_H = 16, 14

-- Meter reset routing (0.2.2, ForeverMeter ResetData shape,
-- study addendum): one global call, feature-guarded.
-- ResetAllCombatSessions takes no arguments and clears
-- current, overall and kept past sessions alike -- there is
-- no per-window/per-mode reset; other meters reading the
-- same Blizzard sessions clear too. No confirm, no combat
-- restriction (peer-true). api is passed in so the bench
-- can route a fake; returns true when the call was made.
function D.ResetMeter(api)
  if type(api) == "table"
    and type(api.ResetAllCombatSessions) == "function" then
    api.ResetAllCombatSessions()
    return true
  end
  return false
end
-- Auto-reset decision (0.4.11): reset only on an observed
-- outside -> inside transition with the tick on. Initial
-- login and reload inside are not entries (wasInInstance
-- simply adopts the current state). Returns doReset, newWas.
function D.AutoResetDecision(enabled, was, isIn,
    isInitial, isReload)
  isIn = isIn and true or false
  if isInitial or isReload or was == nil then
    return false, isIn
  end
  return enabled == true and not was and isIn, isIn
end
D.METER_DEFAULT_W = 260
D.METER_DEFAULT_ROWS = 5
-- Pre-0.2.0 geometry, only for the one-time saved-height
-- conversion in MigrateWindows (row count preserved).
D.METER_OLD_HEADER_H, D.METER_OLD_PITCH, D.METER_OLD_PAD = 52, 20, 8
function D.ConvertOldMeterHeight(h, barHeight)
  if type(h) ~= "number" then return h end
  local rows = math.floor(
    (h - D.METER_OLD_HEADER_H - D.METER_OLD_PAD)
    / D.METER_OLD_PITCH)
  return D.MeterHeightForRows(rows, barHeight)
end

function D.MeterHeightForRows(rows, barHeight)
  rows = math.max(D.METER_MIN_ROWS,
    math.min(D.METER_MAX_ROWS, math.floor(rows or 0)))
  return D.METER_HEADER_H
    + rows * D.MeterRowPitch(barHeight)
    + D.METER_BOTTOM_PAD
end
function D.MeterMinHeight(barHeight)
  return D.MeterHeightForRows(D.METER_MIN_ROWS, barHeight)
end
function D.MeterMaxHeight(barHeight)
  return D.MeterHeightForRows(D.METER_MAX_ROWS, barHeight)
end
function D.MeterDefaultHeight(barHeight)
  return D.MeterHeightForRows(D.METER_DEFAULT_ROWS,
    barHeight)
end
D.METER_MIN_H = D.MeterMinHeight()
D.METER_MAX_H = D.MeterMaxHeight()
D.METER_DEFAULT_H = D.MeterDefaultHeight()

-- Rows that fit a window height at this bar height,
-- clamped to the sane range. The window's physical
-- height is the player's choice; taller bars simply fit
-- fewer rows in it (0.4.21), shorter bars more.
function D.RowsForHeight(h, barHeight)
  if type(h) ~= "number" then return D.METER_DEFAULT_ROWS end
  local rows = math.floor(
    (h - D.METER_HEADER_H - D.METER_BOTTOM_PAD)
    / D.MeterRowPitch(barHeight))
  return math.max(D.METER_MIN_ROWS,
    math.min(D.METER_MAX_ROWS, rows))
end

-- Row scrolling (0.2.3, ForeverMeter scroll shape, study
-- addendum 2026-12-26): wheel moves a per-window row offset
-- 1 row/notch; render clamps it to max(0, total - visible).
-- Scrollbar is house shape (Panel slim bar): shown only when
-- rows overflow the window, hidden otherwise (Thaxtin).
D.METER_SCROLLBAR_W = 4
function D.ScrollMax(total, visible)
  if type(total) ~= "number" or type(visible) ~= "number" then
    return 0
  end
  return math.max(0, math.floor(total) - math.floor(visible))
end
function D.ClampScroll(offset, total, visible)
  if type(offset) ~= "number" then return 0 end
  return math.max(0,
    math.min(D.ScrollMax(total, visible), math.floor(offset)))
end
-- Wheel delta: +1 up (toward rank 1), -1 down (peer sign).
function D.ScrollWheel(offset, delta, total, visible)
  if type(delta) ~= "number" then delta = 0 end
  return D.ClampScroll((type(offset) == "number" and offset or 0)
    - delta, total, visible)
end
-- Scrollbar model: shown only on overflow; thumb height is
-- the visible share of the track (min 12), thumb top offset
-- is the scrolled share of the remaining track.
function D.ScrollbarModel(total, visible, offset, trackH)
  local maxOff = D.ScrollMax(total, visible)
  if maxOff == 0 or type(trackH) ~= "number" or trackH <= 0 then
    return { shown = false, thumbH = 0, thumbY = 0 }
  end
  local thumbH = math.max(12, math.min(trackH,
    trackH * visible / total))
  local off = D.ClampScroll(offset, total, visible)
  local thumbY = (trackH - thumbH) * off / maxOff
  return { shown = true, thumbH = thumbH, thumbY = thumbY }
end

-- Finite saved number (placement sweep 2026-12-30):
-- NaN/inf from a corrupt/hand-edited SavedVariables
-- passed type checks straight into SetPoint/clamps.
function D.FiniteNumber(v)
  return type(v) == "number" and v == v
    and v ~= math.huge and v ~= -math.huge
end

-- Clamp a dragged size; non-numbers fall back to the default.
function D.ClampMeterSize(w, h, barHeight)
  if not D.FiniteNumber(w) then w = D.METER_DEFAULT_W end
  if not D.FiniteNumber(h) then
    h = D.MeterDefaultHeight(barHeight)
  end
  w = math.max(D.METER_MIN_W, math.min(D.METER_MAX_W, w))
  h = math.max(D.MeterMinHeight(barHeight),
    math.min(D.MeterMaxHeight(barHeight), h))
  return w, h
end

-- Background opacity 0..1, transparent (0) by default (0.1.3).
function D.ClampOpacity(v)
  if not D.FiniteNumber(v) then return 0 end
  return math.max(0, math.min(1, v))
end

-- Window chrome (0.1.9, ForeverMeter SkinFrame shape, study
-- addendum 2026-12-25): the opacity setting governs the body
-- fill ONLY. Border alpha is 1 when the Appearance Border
-- tick is on (off by default, Thaxtin 2026-12-27) and the
-- title strip always 0.9, so at 0 opacity the window is
-- still titled and grabbable.
function D.ChromeAlphas(opacity)
  return D.ClampOpacity(opacity), 1, 0.9
end

-- Snap/clamp (0.1.9 ForeverMeter shape, 0.2.1 extension, study
-- addendum 2026-12-25): dropped near the other panel's edge, a
-- meter panel anchors to it with a 2px gap and follows it;
-- dragging the follower detaches it. FM snaps all four sides
-- but needs the cross-axis edges within 15 too, so side-by-side
-- drops effectively never caught (Thaxtin live: "snapping
-- currently is only from top to bottom", "finicky"). Ours keeps
-- the FM mechanism and widens the catch: edge within 24,
-- alignment within 48 on either flush edge, nearest side wins,
-- anchor seats flush. Beyond either bound = no snap, so
-- dragging apart still detaches. Rects are
-- { left, right, top, bottom }.
-- Bar-strip lessons folded back (1.0.6-T): approach centre
-- gates the candidate side (an overlapping drop from the left
-- must not score the far RIGHT seat and land inside the pile),
-- the nearer flush cross edge is the seat alignment (a
-- right/bottom-aligned drop no longer jumps to left/top), and
-- BestSnap rejects a seat another shown panel already occupies.
D.SNAP_THRESHOLD = 24
D.SNAP_ALIGN = 48
D.SNAP_GAP = 2
local SNAP_SIDES = { BOTTOM = true, TOP = true,
  RIGHT = true, LEFT = true }
function D.ValidSnapSide(side) return SNAP_SIDES[side] == true end
-- Canonical seat alignment for a side: TOP/BOTTOM seats align
-- LEFT or RIGHT, LEFT/RIGHT seats align TOP or BOTTOM. Junk
-- or cross-axis values canonicalize to the start edge, so a
-- saved anchor from before alignments existed seats exactly
-- as it always did.
function D.SnapAlign(side, align)
  if side == "TOP" or side == "BOTTOM" then
    return align == "RIGHT" and "RIGHT" or "LEFT"
  elseif side == "LEFT" or side == "RIGHT" then
    return align == "BOTTOM" and "BOTTOM" or "TOP"
  end
  return nil
end

local function ValidRect(rect)
  if type(rect) ~= "table" then return false end
  for i = 1, 4 do
    if type(rect[i]) ~= "number" or rect[i] ~= rect[i] then
      return false
    end
  end
  return rect[2] > rect[1] and rect[3] > rect[4]
end

-- Side of `other` that `rect` was dropped against, the flush
-- cross edge it aligned to, and the score -- or nil. Every
-- approachable side is scored (edge distance + alignment
-- distance) and the nearest wins, so corner drops go to the
-- side the hand was closest to, never to check order.
-- Copied: approach-centre gate from D.BarSnapSide below
-- (bar left-snap fix, Thaxtin live 2026-12-30), widened from
-- LEFT/RIGHT to all four panel sides.
function D.SnapSide(rect, other, threshold, align)
  threshold = threshold or D.SNAP_THRESHOLD
  align = align or D.SNAP_ALIGN
  if not ValidRect(rect) or not ValidRect(other) then
    return nil
  end
  local centreX = (rect[1] + rect[2]) / 2
  local centreY = (rect[3] + rect[4]) / 2
  local otherCentreX = (other[1] + other[2]) / 2
  local otherCentreY = (other[3] + other[4]) / 2
  local leftCross = math.abs(rect[1] - other[1])
  local rightCross = math.abs(rect[2] - other[2])
  local topCross = math.abs(rect[3] - other[3])
  local bottomCross = math.abs(rect[4] - other[4])
  local candidates = {}
  if centreY <= otherCentreY then
    candidates[#candidates + 1] = { side = "BOTTOM",
      edge = math.abs(rect[3] - other[4]),
      cross = math.min(leftCross, rightCross),
      align = rightCross < leftCross and "RIGHT" or "LEFT" }
  end
  if centreY >= otherCentreY then
    candidates[#candidates + 1] = { side = "TOP",
      edge = math.abs(rect[4] - other[3]),
      cross = math.min(leftCross, rightCross),
      align = rightCross < leftCross and "RIGHT" or "LEFT" }
  end
  if centreX >= otherCentreX then
    candidates[#candidates + 1] = { side = "RIGHT",
      edge = math.abs(rect[1] - other[2]),
      cross = math.min(topCross, bottomCross),
      align = bottomCross < topCross and "BOTTOM" or "TOP" }
  end
  if centreX <= otherCentreX then
    candidates[#candidates + 1] = { side = "LEFT",
      edge = math.abs(rect[2] - other[1]),
      cross = math.min(topCross, bottomCross),
      align = bottomCross < topCross and "BOTTOM" or "TOP" }
  end
  local best, bestAlign, bestScore = nil, nil, nil
  for _, c in ipairs(candidates) do
    if c.edge <= threshold and c.cross <= align then
      local score = c.edge + c.cross
      if bestScore == nil or score < bestScore then
        best, bestAlign, bestScore = c.side, c.align, score
      end
    end
  end
  return best, bestAlign, bestScore
end

-- The rect `rect` would occupy seated flush against `other`
-- on `side` with the 2px gap, cross edge per `align`.
function D.SnapSeatRect(rect, other, side, align)
  if not ValidRect(rect) or not ValidRect(other)
      or not D.ValidSnapSide(side) then
    return nil
  end
  align = D.SnapAlign(side, align)
  local w, h = rect[2] - rect[1], rect[3] - rect[4]
  local left, top
  if side == "BOTTOM" then
    left = align == "RIGHT" and other[2] - w or other[1]
    top = other[4] - D.SNAP_GAP
  elseif side == "TOP" then
    left = align == "RIGHT" and other[2] - w or other[1]
    top = other[3] + D.SNAP_GAP + h
  elseif side == "RIGHT" then
    left = other[2] + D.SNAP_GAP
    top = align == "BOTTOM" and other[4] + h or other[3]
  else -- LEFT
    left = other[1] - D.SNAP_GAP - w
    top = align == "BOTTOM" and other[4] + h or other[3]
  end
  return { left, left + w, top, top - h }
end

local function RectsOverlap(a, b)
  return ValidRect(a) and ValidRect(b)
    and a[1] < b[2] and a[2] > b[1]
    and a[3] > b[4] and a[4] < b[3]
end

-- Nearest snap among many panels (0.3.1): others is a list
-- of { index =, rect = } (shown panels, the snap targets);
-- blockers optionally lists every panel whose seat counts
-- as occupied, hidden included (DuplicatePlacement counts
-- hidden panels the same way, so Show All never reveals a
-- pile). Returns index, side, align, score or nil. A
-- candidate whose seat would overlap a third panel is a
-- conflicted claim -- rejected, so the next-nearest free
-- seat wins instead of stacking two panels in one seat
-- (bar canonicalize lesson).
function D.BestSnap(rect, others, blockers, screenW,
    screenH)
  local bestIndex, bestSide, bestAlign, bestScore =
    nil, nil, nil, nil
  for _, other in ipairs(others or {}) do
    local side, align, score = D.SnapSide(rect, other.rect)
    if side then
      local seat = D.SnapSeatRect(rect, other.rect,
        side, align)
      -- Seat fully on screen (DuplicatePlacement
      -- seatFree shape): edge drops snapped the
      -- follower partly/fully off screen and persisted
      -- it (placement sweep 2026-12-30).
      local occupied = false
      if seat and D.FiniteNumber(screenW)
          and D.FiniteNumber(screenH)
          and screenW > 0 and screenH > 0
          and (seat[1] < 0 or seat[2] > screenW
            or seat[4] < 0 or seat[3] > screenH) then
        occupied = true
      end
      for _, blocker in ipairs(blockers or others) do
        if blocker.index ~= other.index
            and RectsOverlap(seat, blocker.rect) then
          occupied = true
          break
        end
      end
      if not occupied and (bestScore == nil
          or score < bestScore) then
        bestIndex, bestSide, bestAlign, bestScore =
          other.index, side, align, score
      end
    end
  end
  return bestIndex, bestSide, bestAlign, bestScore
end

-- Duplicate placement (0.4.22, Thaxtin 03:25 EST live:
-- duplicates landed on top of the others, five windows in
-- one stack, grabbing one made it vanish under the pile;
-- his vote auto-clamped to existing windows over screen
-- centre). Pure seat search: snapped flush against the
-- source window first -- below, right, above, left, the
-- exact seats SnapAnchorPoint persists -- then cascading
-- off every other existing window in index order when the
-- source's sides are occupied or off screen. A seat wins
-- only fully on screen and overlapping NO existing window
-- (hidden ones count: Show All would reveal the pile).
-- No adjacent free seat anywhere: screen centre, clamped,
-- no anchor. others is { { index =, rect = {l,r,t,b} } }.
-- Returns { x =, y =, anchor = { to =, side = } or nil },
-- or nil when geometry is unusable (caller falls back).
local DUP_SIDES = { "BOTTOM", "RIGHT", "TOP", "LEFT" }
function D.DuplicatePlacement(sourceIndex, w, h, others,
    screenW, screenH)
  if type(w) ~= "number" or type(h) ~= "number"
    or type(screenW) ~= "number"
    or type(screenH) ~= "number"
    or screenW <= 0 or screenH <= 0
    or type(others) ~= "table" then
    return nil
  end
  local rects = {}
  for _, other in ipairs(others) do
    local r = other.rect
    if type(other.index) == "number" and type(r) == "table"
      and type(r[1]) == "number" and type(r[2]) == "number"
      and type(r[3]) == "number" and type(r[4]) == "number" then
      rects[#rects + 1] = other
    end
  end
  if #rects == 0 then return nil end
  local function seatFree(left, top)
    if left < 0 or left + w > screenW
      or top > screenH or top - h < 0 then
      return false
    end
    for _, other in ipairs(rects) do
      local r = other.rect
      if left < r[2] and left + w > r[1]
        and top > r[4] and top - h < r[3] then
        return false
      end
    end
    return true
  end
  -- Source first, then the rest in index order (cascade).
  local order = {}
  for _, other in ipairs(rects) do
    if other.index == sourceIndex then
      order[#order + 1] = other
    end
  end
  for _, other in ipairs(rects) do
    if other.index ~= sourceIndex then
      order[#order + 1] = other
    end
  end
  for _, other in ipairs(order) do
    local r = other.rect
    for _, side in ipairs(DUP_SIDES) do
      local left, top
      if side == "BOTTOM" then
        left, top = r[1], r[4] - D.SNAP_GAP
      elseif side == "RIGHT" then
        left, top = r[2] + D.SNAP_GAP, r[3]
      elseif side == "TOP" then
        left, top = r[1], r[3] + D.SNAP_GAP + h
      else -- LEFT
        left, top = r[1] - D.SNAP_GAP - w, r[3]
      end
      if seatFree(left, top) then
        return { x = left, y = top,
          anchor = { to = other.index, side = side,
            align = D.SnapAlign(side) } }
      end
    end
  end
  local cx, cy = D.ClampRectToScreen(
    (screenW - w) / 2, (screenH + h) / 2, w, h,
    screenW, screenH)
  return { x = cx, y = cy, anchor = nil }
end

-- Duplicate a window state (0.3.1): same mode/session/size,
-- shown. Placement (0.4.22) seats it snapped in a free
-- spot beside existing windows with the anchor persisted;
-- without placement geometry it keeps the old +24/-24
-- offset, no anchor. Returns the new state appended to
-- windows, or nil at the cap.
function D.DuplicateWindow(windows, index, placement)
  if type(windows) ~= "table" or #windows >= D.MAX_WINDOWS
    or type(windows[index]) ~= "table" then
    return nil
  end
  local src = windows[index]
  local copy = {
    mode = src.mode, session = src.session,
    w = src.w, h = src.h, shown = true,
    hideOOC = src.hideOOC == true,
    hideSolo = src.hideSolo == true,
    x = D.FiniteNumber(src.x) and src.x + 24 or nil,
    y = D.FiniteNumber(src.y) and src.y - 24 or nil,
  }
  if type(placement) == "table"
    and D.FiniteNumber(placement.x)
    and D.FiniteNumber(placement.y) then
    copy.x, copy.y = placement.x, placement.y
    if type(placement.anchor) == "table" then
      copy.anchor = { to = placement.anchor.to,
        side = placement.anchor.side,
        align = D.SnapAlign(placement.anchor.side,
          placement.anchor.align) }
    end
  end
  windows[#windows + 1] = copy
  return copy
end

-- Remove a window state (0.3.1): never below one. Anchors
-- pointing at the removed window detach; anchors past it
-- shift down with their windows. Returns true if removed.
function D.RemoveWindow(windows, index)
  if type(windows) ~= "table" or #windows <= 1
    or windows[index] == nil then
    return false
  end
  table.remove(windows, index)
  for _, win in ipairs(windows) do
    if win.anchor then
      if win.anchor.to == index then
        win.anchor = nil
      elseif win.anchor.to > index then
        win.anchor.to = win.anchor.to - 1
      end
    end
  end
  return true
end

-- Anchor seat for a snapped side (FM ANCHOR_POINTS shape):
-- follower point, parent point, offsets with the 2px gap.
-- Flush on the cross axis at the edge the drop aligned to:
-- TOP/BOTTOM share the left or right edge, LEFT/RIGHT the
-- top or bottom edge. No align (saved before alignments)
-- seats at the start edge exactly as before.
local SNAP_ANCHORS = {
  BOTTOM = {
    LEFT = { "TOPLEFT", "BOTTOMLEFT", 0, -D.SNAP_GAP },
    RIGHT = { "TOPRIGHT", "BOTTOMRIGHT", 0, -D.SNAP_GAP },
  },
  TOP = {
    LEFT = { "BOTTOMLEFT", "TOPLEFT", 0, D.SNAP_GAP },
    RIGHT = { "BOTTOMRIGHT", "TOPRIGHT", 0, D.SNAP_GAP },
  },
  RIGHT = {
    TOP = { "TOPLEFT", "TOPRIGHT", D.SNAP_GAP, 0 },
    BOTTOM = { "BOTTOMLEFT", "BOTTOMRIGHT", D.SNAP_GAP, 0 },
  },
  LEFT = {
    TOP = { "TOPRIGHT", "TOPLEFT", -D.SNAP_GAP, 0 },
    BOTTOM = { "BOTTOMRIGHT", "BOTTOMLEFT", -D.SNAP_GAP, 0 },
  },
}
function D.SnapAnchorPoint(side, align)
  local seats = SNAP_ANCHORS[side]
  if not seats then return nil end
  return seats[D.SnapAlign(side, align)]
end

-- A saved anchor, normalized: { to = other index, side,
-- align } or nil. Self-anchors and junk sides never survive
-- a reload; a junk alignment canonicalizes to the start
-- edge instead of killing an otherwise good anchor.
function D.NormalizeAnchor(saved, index)
  if type(saved) ~= "table" then return nil end
  local to = saved.to
  if type(to) ~= "number" or to ~= math.floor(to)
    or to < 1 or to > D.MAX_WINDOWS or to == index
    or not D.ValidSnapSide(saved.side) then
    return nil
  end
  return { to = to, side = saved.side,
    align = D.SnapAlign(saved.side, saved.align) }
end

-- Anchor chain valid (no cycle back to the window itself)?
function D.AnchorValid(windows, index)
  local seen, k = {}, index
  while windows[k] and windows[k].anchor do
    local to = windows[k].anchor.to
    if to == index or to == k or not windows[to]
      or seen[to] then
      return false
    end
    seen[to] = true
    k = to
  end
  return windows[index] ~= nil
    and windows[index].anchor ~= nil
end

-- Heal conflicting saved anchor claims into one consistent
-- arrangement (bar BarStripCanonicalize lesson): cycles and
-- dangling targets detach first (index order, so one side of
-- a mutual claim survives), then an exact duplicate seat
-- claim -- same parent, side and alignment -- detaches the
-- later claimant to its saved absolute point instead of
-- stacking two panels in one seat. Branching to different
-- sides/alignments is a real arrangement and is never
-- touched. Returns how many anchors were detached.
-- Copied: none -- new, peer-checked D.BarStripCanonicalize
-- conflict census (duplicate/contradicting/cycling claims)
-- adapted to the panel anchor graph.
function D.CanonicalizeWindowAnchors(windows)
  if type(windows) ~= "table" then return 0 end
  local changed = 0
  for index, win in ipairs(windows) do
    if type(win) == "table" and win.anchor then
      win.anchor = D.NormalizeAnchor(win.anchor, index)
      if win.anchor and (not windows[win.anchor.to]
          or not D.AnchorValid(windows, index)) then
        win.anchor = nil
        changed = changed + 1
      end
    end
  end
  local claimed = {}
  for _, win in ipairs(windows) do
    if type(win) == "table" and win.anchor then
      local key = win.anchor.to .. "|" .. win.anchor.side
        .. "|" .. D.SnapAlign(win.anchor.side,
          win.anchor.align)
      if claimed[key] then
        win.anchor = nil
        changed = changed + 1
      else
        claimed[key] = true
      end
    end
  end
  -- Overlap-aware pass (panel audit 2026-12-30): exact
  -- duplicate keys were not the only pile -- BOTTOM/LEFT
  -- and BOTTOM/RIGHT followers of one parent at equal
  -- width occupy the identical rect, and Size All /
  -- connected resize equalizes widths, manufacturing
  -- that pile from a legal arrangement. Resolve seat
  -- rects from roots; a follower whose seat overlaps
  -- an already-claimed seat detaches to that seat's
  -- point (visual place kept, claim dropped).
  -- Copied: BestSnap blocker-overlap rejection shape.
  local rects = {}
  local function SeatRect(index, depth)
    if rects[index] then return rects[index] end
    local win = windows[index]
    if type(win) ~= "table" or depth > #windows then
      return nil
    end
    local w = D.FiniteNumber(win.w) and win.w
      or D.METER_DEFAULT_W
    local h = D.FiniteNumber(win.h) and win.h
      or D.METER_DEFAULT_H
    local left, top
    if win.anchor and windows[win.anchor.to] then
      local p = SeatRect(win.anchor.to, depth + 1)
      if not p then return nil end
      local pw = p[2] - p[1]
      local ph = p[3] - p[4]
      local side = win.anchor.side
      local align = D.SnapAlign(side, win.anchor.align)
      if side == "BOTTOM" then
        top = p[4] - D.SNAP_GAP
        left = align == "RIGHT" and (p[2] - w) or p[1]
      elseif side == "TOP" then
        top = p[3] + D.SNAP_GAP + h
        left = align == "RIGHT" and (p[2] - w) or p[1]
      elseif side == "RIGHT" then
        left = p[2] + D.SNAP_GAP
        top = align == "BOTTOM" and (p[4] + h) or p[3]
      elseif side == "LEFT" then
        left = p[1] - D.SNAP_GAP - w
        top = align == "BOTTOM" and (p[4] + h) or p[3]
      end
      local _ = pw + ph
    elseif D.FiniteNumber(win.x)
        and D.FiniteNumber(win.y) then
      left, top = win.x, win.y
    end
    if not left or not top then return nil end
    rects[index] = { left, left + w, top, top - h }
    return rects[index]
  end
  local seats = {}
  for index, win in ipairs(windows) do
    local rect = SeatRect(index, 0)
    if rect then
      local pile = false
      if type(win) == "table" and win.anchor then
        for _, other in ipairs(seats) do
          if rect[1] < other[2] - 0.5
              and other[1] < rect[2] - 0.5
              and rect[4] < other[3] - 0.5
              and other[4] < rect[3] - 0.5 then
            pile = true
            break
          end
        end
      end
      if pile then
        win.anchor = nil
        win.x, win.y = rect[1], rect[3]
        changed = changed + 1
      end
      seats[#seats + 1] = rect
    end
  end
  return changed
end

-- Header drag detach state: dragging a snapped follower
-- detaches it at DROP (placement sweep 2026-12-30:
-- clearing at drag-start lost the seat when the drag
-- was interrupted; Meter.lua keeps the saved anchor
-- until drag-stop snap-or-clear, re-seating only the
-- frame absolute before StartMoving). Pure helper kept
-- for the drop-side clear shape.
function D.DragDetach(state)
  if type(state) == "table" and state.anchor ~= nil then
    state.anchor = nil
    return true
  end
  return false
end

-- Screen clamp for a dragged window: left/top (top edge, from
-- screen bottom) pulled back so the whole window is on screen.
-- A window bigger than the screen pins to the top-left.
function D.ClampRectToScreen(left, top, w, h, screenW, screenH)
  if type(left) ~= "number" then left = 0 end
  if type(top) ~= "number" then top = screenH or h or 0 end
  if type(screenW) == "number" and screenW > 0 then
    left = math.max(0, math.min(left, screenW - (w or 0)))
  end
  if type(screenH) == "number" and screenH > 0 then
    top = math.max(math.min(h or 0, screenH),
      math.min(top, screenH))
  end
  return left, top
end

-- Main panel seat (1.0.6-T, bar arrangement lesson): the
-- panel's saved point is one canonical TOPLEFT point,
-- junk-proofed on load; a drop within the snap catch of a
-- screen edge seats flush to that edge, everything else
-- clamps on screen. No saved point = SOP centre, as before.
function D.NormalizePanelPoint(db)
  db = type(db) == "table" and db or {}
  local x, y = db.panelX, db.panelY
  if not D.FiniteNumber(x) or not D.FiniteNumber(y) then
    db.panelX, db.panelY = nil, nil
  end
  return db
end
-- Minimap angle, junk-proofed: a non-number/NaN saved
-- angle errored math.rad / seated the button nowhere;
-- wrap to [0, 360) so the saved value is canonical
-- across reload (default 200 stands as written).
function D.NormalizeMinimapAngle(db)
  db = type(db) == "table" and db or {}
  local a = db.minimapAngle
  if type(a) ~= "number" or a ~= a
      or a == math.huge or a == -math.huge then
    a = 200
  end
  db.minimapAngle = a % 360
  -- Show tick boolean too (copied IOPEN/IGROW type
  -- guards): junk saved value showed the button with
  -- the tick checked, self-healing only on flip.
  if type(db.minimapShow) ~= "boolean" then
    db.minimapShow = true
  end
  return db
end
-- Panel scale-to-fit (panel audit 2026-12-30): the
-- settings panel is 560x900; on a UIParent shorter
-- than 900 the centre seat overflowed and the footer
-- sat off screen with no drag able to reveal it.
-- Copied: ITIME clampPanelHeight screenH-40 cap +
-- IGROW UI.PanelScale shape, as a pure scale.
function D.PanelFitScale(screenW, screenH, w, h)
  local scale = 1
  if D.FiniteNumber(screenW) and screenW > 40
      and D.FiniteNumber(w) and w > 0 then
    scale = math.min(scale, (screenW - 40) / w)
  end
  if D.FiniteNumber(screenH) and screenH > 40
      and D.FiniteNumber(h) and h > 0 then
    scale = math.min(scale, (screenH - 40) / h)
  end
  if scale <= 0 then return 1 end
  return scale
end
function D.PanelDropPoint(left, top, w, h, screenW, screenH)
  left, top = D.ClampRectToScreen(left, top, w, h,
    screenW, screenH)
  if type(screenW) == "number" and screenW > 0
      and type(w) == "number" and w > 0 then
    if w >= screenW or left <= D.SNAP_THRESHOLD then
      left = 0
    elseif screenW - (left + w) <= D.SNAP_THRESHOLD then
      left = screenW - w
    end
  end
  if type(screenH) == "number" and screenH > 0
      and type(h) == "number" and h > 0 then
    if h >= screenH or screenH - top <= D.SNAP_THRESHOLD then
      top = screenH
    elseif top - h <= D.SNAP_THRESHOLD then
      top = h
    end
  end
  return left, top
end

-- Menu placement (0.4.13, Thaxtin 03:00 EST: "auto up
-- the rt click on meter when it goes off screen"): peer
-- dropdown shape -- opens downward from the anchor when
-- the whole menu fits below, flips upward when it would
-- run off the screen bottom, and clamps to the left and
-- right screen edges either way. Coordinates are WoW
-- screen space (origin bottom-left); top is the menu's
-- top edge measured from the screen bottom, matching
-- ClampRectToScreen. anchorRight/anchorBottom/anchorTop
-- are the anchor button's edges; the menu right-aligns
-- to the anchor as before. Returns left, top, opensUp.
-- A menu taller than both spaces opens toward the roomier
-- side and clamps its top on screen.
-- Menu columns (0.4.40, Thaxtin 06:21 EST: sound
-- settings not visible in the window Menu -- the menu
-- outgrew the screen, Plates entries below the bottom
-- edge unreachable; single-column rule 0.4.46, Thaxtin
-- 06:28 EST screenshot "split still???" -- with the
-- collapsible categories the folded menu is ~21 entries
-- and fits, yet the old 20-row cap still split it in
-- two). Single column whenever the entries fit the
-- screen height; split down columns only on genuine
-- overflow (all sections open on a short screen).
-- MenuPlacement flip/clamp then keeps the whole menu on
-- screen at any window position. Column width is the
-- old menu width.
D.MENU_COL_W = 224
D.MENU_ROW_H = 18
function D.MenuColumns(count, screenW, screenH)
  count = type(count) == "number" and count > 0
    and math.floor(count) or 1
  -- Rows the screen can actually hold: menu padding
  -- (8) plus a small screen-edge margin (8). No
  -- artificial row cap -- if count fits, one column.
  -- Unknown screen height never splits.
  local maxRows = count
  if type(screenH) == "number" and screenH > 0 then
    maxRows = math.min(count, math.max(1,
      math.floor((screenH - 16) / D.MENU_ROW_H)))
  end
  local cols = math.ceil(count / maxRows)
  if type(screenW) == "number" and screenW > 0 then
    cols = math.min(cols,
      math.max(1, math.floor(screenW / D.MENU_COL_W)))
  end
  local rows = math.ceil(count / cols)
  return cols, rows, cols * D.MENU_COL_W,
    8 + rows * D.MENU_ROW_H
end

function D.MenuPlacement(anchorRight, anchorBottom,
    anchorTop, menuW, menuH, screenW, screenH, gap)
  gap = type(gap) == "number" and gap or 2
  menuW = type(menuW) == "number" and menuW or 0
  menuH = type(menuH) == "number" and menuH or 0
  anchorRight = type(anchorRight) == "number"
    and anchorRight or menuW
  anchorBottom = type(anchorBottom) == "number"
    and anchorBottom or menuH + gap
  anchorTop = type(anchorTop) == "number"
    and anchorTop or anchorBottom
  local left = anchorRight - menuW
  if type(screenW) == "number" and screenW > 0 then
    left = math.max(0, math.min(left, screenW - menuW))
  else
    left = math.max(0, left)
  end
  local downTop = anchorBottom - gap
  local upTop = anchorTop + gap + menuH
  local opensUp
  if downTop - menuH >= 0 then
    opensUp = false
  elseif type(screenH) ~= "number" or screenH <= 0
      or upTop <= screenH then
    opensUp = true
  else
    -- Neither side fits whole: roomier side wins.
    opensUp = (screenH - anchorTop - gap)
      > (anchorBottom - gap)
  end
  local top = opensUp and upTop or downTop
  if type(screenH) == "number" and screenH > 0 then
    top = math.max(math.min(menuH, screenH),
      math.min(top, screenH))
  end
  return left, top, opensUp
end

-- Manual resize size from the cursor (0.1.9, ForeverMeter
-- FollowCursor shape: StartSizing fires no OnMouseUp on this
-- client, so the grip follows the cursor itself). Top-left
-- corner pinned; size clamped to meter bounds AND to the
-- screen edges, so the grip can never pull a window off-screen.
function D.ResizeSize(left, top, cursorX, cursorY,
    screenW, screenH, barHeight)
  local w = (cursorX or left) - left
  local h = top - (cursorY or top)
  if type(screenW) == "number" and screenW > 0 then
    w = math.min(w, screenW - left)
  end
  if type(screenH) == "number" and screenH > 0 then
    h = math.min(h, top)
  end
  return D.ClampMeterSize(w, h, barHeight)
end

-- One window's saved state, normalized. defaults supplies the
-- John Proof first-login values for this window index.
function D.NormalizeWindow(saved, defaults, enumTable,
    index, barHeight)
  saved = type(saved) == "table" and saved or {}
  defaults = defaults or {}
  local w, h = D.ClampMeterSize(
    saved.w or defaults.w, saved.h or defaults.h,
    barHeight)
  local shown = defaults.shown ~= false
  if saved.shown ~= nil then shown = saved.shown ~= false end
  -- Invalid/vanished saved mode falls back to this window's
  -- default (W2 back to Threat, not a second Damage window).
  local mode = D.MigrateMode(defaults.mode, enumTable)
  local savedDef = D.ModeDef(saved.mode)
  if savedDef and (savedDef.kind == "threat"
    or savedDef.kind == "loot" or enumTable == nil
    or enumTable[savedDef.enum] ~= nil) then
    mode = saved.mode
  end
  return {
    mode = mode,
    session = D.ValidSession(saved.session) and saved.session
      or (D.ValidSession(defaults.session) and defaults.session
        or "current"),
    x = D.FiniteNumber(saved.x) and saved.x or defaults.x,
    y = D.FiniteNumber(saved.y) and saved.y or defaults.y,
    w = w, h = h,
    shown = shown,
    hideOOC = saved.hideOOC == true,
    hideSolo = saved.hideSolo == true,
    anchor = D.NormalizeAnchor(saved.anchor, index or 1),
  }
end

-- Whole-DB window migration. Fresh install and pre-0.1.3
-- single-window state start with ONE window (0.3.1);
-- Duplicate Window adds up to thirteen. Existing saved setups
-- (Thaxtin's two, or any N up to the cap) carry over exactly:
-- same count, modes, positions, sizes, shown, anchors.
--
-- Identity is preserved in place (0.1.4 persistence fix):
-- Meter.lua captures db.windows[index] once at BuildWindow
-- and its drag/resize/session handlers write into that
-- captured table. Returning fresh normalized tables here
-- orphaned those captures, so position/size/session writes
-- never reached SavedVariables (Thaxtin live report
-- 2026-12-25). Normalizing into the SAME windows array and
-- the SAME per-window tables keeps every captured reference
-- pointing at the saved state. Core.DB() also migrates
-- once per load; this in-place shape is the belt.
function D.MigrateWindows(db, enumTable)
  db = type(db) == "table" and db or {}
  local saved = type(db.windows) == "table" and db.windows or nil
  local legacy = nil
  if not saved and (db.mode ~= nil or db.meterX ~= nil
    or db.meterY ~= nil) then
    legacy = {
      mode = db.mode, session = db.session,
      x = db.meterX, y = db.meterY, shown = true,
    }
  end
  local windows = saved or {}
  -- Appearance first (0.4.21): each window's saved height
  -- clamps against ITS bar height (per-window override
  -- wins), so a 24px-bar window keeps room for its rows
  -- and a 12px-bar window does not keep a tall empty box.
  D.NormalizeAppearance(db)
  -- Count: saved N (1..cap) kept; fresh/legacy/empty = one.
  local count = saved and #saved or 1
  if count < 1 then count = 1 end
  if count > D.MAX_WINDOWS then count = D.MAX_WINDOWS end
  -- One-time compact-layout conversion (0.2.0): saved heights
  -- from the tall 0.1.9 geometry convert by row count so placed
  -- windows shrink to the peer-compact shape; position, mode,
  -- session and width are untouched. Marker-guarded so it runs
  -- exactly once, never on heights saved by 0.2.0 itself.
  if db.meterLayout ~= 2 then
    if saved then
      for index = 1, count do
        local src = saved[index]
        if type(src) == "table" and type(src.h) == "number" then
          src.h = D.ConvertOldMeterHeight(src.h,
            D.AppearanceFor(db, index).barHeight)
        end
      end
    end
    db.meterLayout = 2
  end
  for index = 1, count do
    local source = saved and saved[index]
      or (index == 1 and legacy or nil)
    local defaults = { mode = index == 2 and "threat"
      or "damage", session = "current" }
    local normalized = D.NormalizeWindow(
      source, defaults, enumTable, index,
      D.AppearanceFor(db, index).barHeight)
    local target = type(source) == "table" and source or {}
    -- Drop stale keys, then write normalized values into the
    -- existing table so captured references stay live.
    for key in pairs(target) do
      if normalized[key] == nil then target[key] = nil end
    end
    for key, value in pairs(normalized) do
      target[key] = value
    end
    windows[index] = target
  end
  for key in pairs(windows) do
    if type(key) ~= "number" or key < 1 or key > count
      or key ~= math.floor(key) then
      windows[key] = nil
    end
  end
  -- Conflicting anchor claims heal: cycles/dangling drop
  -- to the saved absolute point, duplicate seat claims
  -- detach the later claimant (CanonicalizeWindowAnchors).
  -- After the trim, so no claim validates against a stale
  -- past-cap entry that is about to vanish.
  D.CanonicalizeWindowAnchors(windows)
  -- Overrides past the window count resurrect on a
  -- later duplicate; trim with the windows.
  local app = D.NormalizeAppearance(db)
  for i in pairs(app.windows) do
    if type(i) ~= "number" or i < 1 or i > count
        or i ~= math.floor(i) then
      app.windows[i] = nil
    end
  end
  db.windows = windows
  return windows
end

-- Fail-safe factory reset (0.4.24, Thaxtin: "closes all
-- windows all current data is lost"). FreshDB is the exact
-- state a fresh install lands on after Core.DB(): John
-- Proof defaults, one Damage window five rows, appearance
-- defaults, one-time flags already spent so nothing
-- re-forces later. WipeDBToFresh rewrites the live
-- SavedVariables table IN PLACE -- db identity, the
-- windows array and the first window table all survive --
-- because Meter frames captured those references at build
-- time (0.1.4 lesson); swapping in a new table would
-- orphan every capture and force a reload. Extra windows
-- and every junk/legacy key are gone.
function D.FreshDB()
  local db = {
    meterOpacity = 0,
    minimapShow = true, minimapAngle = 200,
    showBar = true, barScale = 1, barSnap = true,
    barLocked = false,
    barShowIcon = true, barShowLabel = true,
    barShowColored = true,
    roleOverride = "auto",
    includePets = false,
    locked = false,
    autoResetInstance = true,
    classIcons = true,
    plateEmblem = true, plateHolder = true,
    platePct = true,
    warningSounds = false,
    warningSoundsGroupedOnly = true,
    warningSoundYellow = "auctionBell",
    warningSoundRed = "alarmBell",
    warningSoundDelay = 5,
    menuSections = { modes = true, plates = false,
      window = false },
    plateDefaults0410 = true,
    autoResetDefault0411 = true,
  }
  D.NormalizeAppearance(db)
  D.NormalizeWarningSounds(db)
  D.NormalizeMenuSections(db)
  D.MigrateWindows(db, nil)
  db.meterOpacity = D.ClampOpacity(db.meterOpacity)
  return db
end
function D.WipeDBToFresh(db)
  db = type(db) == "table" and db or {}
  local windows = type(db.windows) == "table"
    and db.windows or nil
  local first = windows and type(windows[1]) == "table"
    and windows[1] or nil
  for key in pairs(db) do db[key] = nil end
  local fresh = D.FreshDB()
  for key, value in pairs(fresh) do db[key] = value end
  if windows then
    local freshFirst = db.windows[1]
    for key in pairs(windows) do windows[key] = nil end
    if first then
      for key in pairs(first) do first[key] = nil end
      for key, value in pairs(freshFirst) do
        first[key] = value
      end
      windows[1] = first
    else
      windows[1] = freshFirst
    end
    db.windows = windows
  end
  return db
end

-- /idata meter + minimap toggle-all: if any window is up,
-- all go down; if all are down, all come up.
function D.NextBothShown(windows)
  for _, win in ipairs(windows or {}) do
    if win.shown ~= false then return false end
  end
  return true
end


-- 0.4.0 bundle pure logic --------------------------------
-- Size every other window like the source (Thaxtin wording
-- "Size All Windows Like This"); positions/anchors untouched,
-- snapped followers reflow via frame anchors in Meter.lua.
function D.SizeAllWindows(windows, index)
  if type(windows) ~= "table"
    or type(windows[index]) ~= "table" then return 0 end
  local src, changed = windows[index], 0
  for i, win in ipairs(windows) do
    if i ~= index and type(win) == "table" then
      win.w, win.h = src.w, src.h
      changed = changed + 1
    end
  end
  return changed
end

-- Default Window Size (0.4.30, Thaxtin quicky): fresh
-- default 260 wide, five rows tall at the window's own
-- bar height (106 at the usual 16). Position/anchor
-- untouched; snapped followers reflow via frame anchors
-- in Meter.lua. One window from its Menu; every window
-- from the mirror right-click menus.
function D.DefaultWindowSize(db, index)
  local barHeight = D.AppearanceFor(db, index).barHeight
  return D.METER_DEFAULT_W,
    D.MeterDefaultHeight(barHeight)
end
function D.ResetWindowToDefaultSize(db, index)
  if type(db) ~= "table" or type(db.windows) ~= "table"
    or type(db.windows[index]) ~= "table" then
    return false
  end
  local win = db.windows[index]
  win.w, win.h = D.DefaultWindowSize(db, index)
  return true
end
function D.ResetAllWindowsToDefaultSize(db)
  if type(db) ~= "table" or type(db.windows) ~= "table" then
    return 0
  end
  local changed = 0
  for i in ipairs(db.windows) do
    if D.ResetWindowToDefaultSize(db, i) then
      changed = changed + 1
    end
  end
  return changed
end

-- Connected resize (0.4.31, Thaxtin 03:44 EST: "when
-- connect height can be adjust for all connected
-- windows", amended "or width"): dragging one window's
-- resize grip applies BOTH the new width and height to
-- the whole snap-connected chain. The chain is the
-- anchor graph treated undirected -- a follower counts
-- as connected to its parent and onward through every
-- anchor either way -- so resizing any member resizes
-- them all, and snapped followers reflow flush via
-- their frame anchors in Meter.lua. Unconnected windows
-- keep their own size. Locked blocks the grip entirely
-- (Meter.lua), so nothing here runs while locked.
-- Returns sorted member indices, source included.
function D.ConnectedWindows(windows, index)
  if type(windows) ~= "table"
    or type(windows[index]) ~= "table" then
    return {}
  end
  local seen, queue = { [index] = true }, { index }
  local head = 1
  while head <= #queue do
    local cur = queue[head]
    head = head + 1
    for i, win in ipairs(windows) do
      if not seen[i] and type(win) == "table" then
        local mine = windows[cur].anchor
        local theirs = win.anchor
        if (type(mine) == "table" and mine.to == i)
          or (type(theirs) == "table"
            and theirs.to == cur) then
          seen[i] = true
          queue[#queue + 1] = i
        end
      end
    end
  end
  table.sort(queue)
  return queue
end
-- Apply one width/height to every connected window's
-- saved state. Returns how many windows took the size.
function D.ResizeConnectedWindows(windows, index, w, h)
  if type(w) ~= "number" or type(h) ~= "number" then
    return 0
  end
  local members = D.ConnectedWindows(windows, index)
  for _, i in ipairs(members) do
    windows[i].w, windows[i].h = w, h
  end
  return #members
end

-- Per-window visibility (0.4.0): manual shown wins first;
-- then Hide Out of Combat / Hide When Solo independently.
-- Show All Windows override (0.4.14) bypasses only the two
-- auto-hide ticks, temporarily: a manually closed window
-- stays closed, and no saved shown/tick state changes.
function D.WindowVisible(state, inCombat, inGroup,
    showAllOverride)
  if type(state) ~= "table" or state.shown == false then
    return false
  end
  if showAllOverride then return true end
  if state.hideOOC and not inCombat then return false end
  if state.hideSolo and not inGroup then return false end
  return true
end

-- Loot Rolls (0.4.37): combined session log, Thaxtin
-- confirmed one mode (not Need/Greed split), cap 13.
-- C_LootHistory state enum (Forever API): NeedMainSpec 0,
-- NeedOffSpec 1, Transmog 2, Greed 3, NoRoll 4, Pass 5.
-- Sanitized drops only reach here: readable fields plain,
-- secret names carried as blindName/blindItemName untouched
-- for engine sinks, never compared or concatenated.
D.LOOT_LOG_MAX = 50
function D.LootStateLabel(state)
  if state == 0 or state == 1 then return "Need" end
  if state == 2 then return "Transmog" end
  if state == 3 then return "Greed" end
  if state == 5 then return "Pass" end
  return "Waiting"
end
local function LootStateRank(state)
  if state == 0 or state == 1 then return 1 end
  if state == 2 then return 2 end
  if state == 3 then return 3 end
  if state == 4 then return 4 end
  if state == 5 then return 5 end
  return 6
end
local function LootRollValue(r)
  local label = D.LootStateLabel(r.state)
  if type(r.roll) == "number" then
    label = label .. " " .. math.floor(r.roll)
  end
  if r.isWinner then label = label .. " *" end
  return label
end
function D.BuildLootRows(drops)
  local rows = {}
  if type(drops) ~= "table" then return rows end
  local sorted = {}
  for _, d in ipairs(drops) do
    if type(d) == "table" then sorted[#sorted + 1] = d end
  end
  table.sort(sorted, function(a, b)
    return (a.startTime or 0) > (b.startTime or 0)
  end)
  for _, drop in ipairs(sorted) do
    if #rows >= D.LOOT_LOG_MAX then break end
    local header = { header = true, fill = 100,
      name = drop.itemName, blindName = drop.blindItemName }
    local winner = type(drop.winner) == "table"
      and drop.winner or nil
    if winner then
      header.winner = true
      header.own = winner.isSelf == true
      if winner.name then
        header.value = "Won: " .. winner.name .. " "
          .. D.LootStateLabel(winner.state)
        if type(winner.roll) == "number" then
          header.value = header.value .. " "
            .. math.floor(winner.roll)
        end
      else
        header.value = "Won: "
          .. D.LootStateLabel(winner.state)
        if type(winner.roll) == "number" then
          header.value = header.value .. " "
            .. math.floor(winner.roll)
        end
      end
    elseif drop.allPassed then
      header.value = "All passed"
    else
      header.value = "Rolling..."
    end
    rows[#rows + 1] = header
    local rolls = {}
    if type(drop.rollInfos) == "table" then
      for _, r in ipairs(drop.rollInfos) do
        if type(r) == "table" then rolls[#rolls + 1] = r end
      end
    end
    table.sort(rolls, function(a, b)
      local ra, rb = LootStateRank(a.state),
        LootStateRank(b.state)
      if ra ~= rb then return ra < rb end
      local va = type(a.roll) == "number" and a.roll or -1
      local vb = type(b.roll) == "number" and b.roll or -1
      if va ~= vb then return va > vb end
      return (a.name or "") < (b.name or "")
    end)
    for _, r in ipairs(rolls) do
      if #rows >= D.LOOT_LOG_MAX then break end
      rows[#rows + 1] = {
        name = r.name, blindName = r.blindName,
        class = r.class, own = r.isSelf == true,
        winner = r.isWinner == true,
        value = LootRollValue(r),
        fill = type(r.roll) == "number" and r.roll or 0,
      }
    end
  end
  return rows
end

-- Test Display sample rows (0.4.16, Thaxtin: "test
-- display in settings panel for all windows", "one tick
-- box"): pure fake data so appearance can be judged
-- without combat. Clearly sample names, varied classes
-- for icons/colours, own row marked, one pet row.
-- Values shaped per mode kind; never saved, never mixed
-- with real session data (Meter renders these instead).
local TEST_SAMPLE = {
  { name = "Sample Warrior", class = "WARRIOR", w = 100 },
  { name = "Sample Mage", class = "MAGE", w = 86 },
  { name = "You (Sample)", class = "WARLOCK", w = 74,
    own = true },
  { name = "Sample Hunter", class = "HUNTER", w = 63 },
  { name = "Sample Priest", class = "PRIEST", w = 51 },
  { name = "Sample Rogue", class = "ROGUE", w = 42 },
  { name = "Sample Paladin", class = "PALADIN", w = 31 },
  { name = "Sample Pet", class = nil, w = 18, isPet = true },
}
function D.TestDisplayRows(modeKey)
  local def = D.ModeDef(modeKey) or D.ModeDef("damage")
  if def.kind == "loot" then
    return D.BuildLootRows({
      { itemName = "[Sample Blade]", startTime = 2,
        winner = { name = "You (Sample)", state = 0,
          roll = 87, isSelf = true },
        rollInfos = {
          { name = "You (Sample)", class = "WARLOCK",
            state = 0, roll = 87, isSelf = true,
            isWinner = true },
          { name = "Sample Warrior", class = "WARRIOR",
            state = 0, roll = 42 },
          { name = "Sample Priest", class = "PRIEST",
            state = 5 },
        } },
      { itemName = "[Sample Cloak]", startTime = 1,
        allPassed = true,
        rollInfos = {
          { name = "Sample Mage", class = "MAGE",
            state = 5 },
        } },
    })
  end
  local rows, totalW = {}, 0
  for _, e in ipairs(TEST_SAMPLE) do totalW = totalW + e.w end
  for i, e in ipairs(TEST_SAMPLE) do
    local row = {
      name = e.name, class = e.class, own = e.own or false,
      isPet = e.isPet or false, fill = e.w,
      pct = e.w / totalW * 100,
    }
    if def.kind == "threat" then
      row.value = e.w -- threat percent, tank at 100
    elseif def.kind == "count" then
      row.value = math.max(1, math.floor(e.w / 9))
    elseif def.kind == "perSecond" then
      row.value = e.w * 1.7
    else
      row.value = e.w * 137
    end
    rows[i] = row
  end
  return rows
end

-- Appearance catalogues (0.4.0). Client font paths and bar
-- textures proven on Forever in shipped peers (ForeverMeter
-- 1.18.2 / EllesmereUI 10.2.3, Interface 16001): Fonts set,
-- UI-StatusBar, WHITE8X8. Smooth/Gloss are our own shipped
-- Media TGAs (peer shape: own media, never peer files).
D.FONTS = {
  { key = "default", label = "Default",
    path = "Fonts\\FRIZQT__.TTF" },
  { key = "arialn", label = "Arial Narrow",
    path = "Fonts\\ARIALN.TTF" },
  { key = "morpheus", label = "Morpheus",
    path = "Fonts\\MORPHEUS.TTF" },
  { key = "skurri", label = "Skurri",
    path = "Fonts\\SKURRI.TTF" },
}
D.BACKGROUNDS = {
  { key = "transparent", label = "Transparent" },
  { key = "dark", label = "Dark" },
  { key = "solid", label = "Solid" },
}
D.BAR_TEXTURES = {
  { key = "smooth", label = "Smooth",
    path = "Interface\\AddOns\\" .. D.ADDON_FOLDER
      .. "\\Media\\BarSmooth" },
  { key = "blizzard", label = "Blizzard",
    path = "Interface\\TargetingFrame\\UI-StatusBar" },
  { key = "gloss", label = "Gloss",
    path = "Interface\\AddOns\\" .. D.ADDON_FOLDER
      .. "\\Media\\BarGloss" },
  { key = "flat", label = "Flat",
    path = "Interface\\Buttons\\WHITE8X8" },
}
local function CatalogueFind(list, key)
  for _, e in ipairs(list) do
    if e.key == key then return e end
  end
  return list[1]
end
function D.FontDef(key) return CatalogueFind(D.FONTS, key) end
function D.BackgroundDef(key)
  return CatalogueFind(D.BACKGROUNDS, key)
end
function D.BarTextureDef(key)
  return CatalogueFind(D.BAR_TEXTURES, key)
end
function D.NextInCatalogue(list, key)
  for i, e in ipairs(list) do
    if e.key == key then return list[i % #list + 1].key end
  end
  return list[1].key
end
function D.ClampFontSize(v)
  if type(v) ~= "number" then return 10 end
  return math.max(8, math.min(14, math.floor(v + 0.5)))
end
-- Body fill for a background choice at the opacity setting:
-- Transparent follows opacity; Dark floors at 0.75; Solid is
-- opaque black. Border/title chrome alphas unchanged.
function D.BackgroundFill(key, opacity)
  local o = D.ClampOpacity(opacity)
  if key == "solid" then return 0, 0, 0, 1 end
  if key == "dark" then
    return 0.05, 0.05, 0.06, math.max(o, 0.75)
  end
  return 0, 0, 0, o
end

-- Pet-source identification (0.4.0, peer evidence): neither
-- ForeverMeter nor EllesmereUI filters/merges pets in meter
-- sessions -- Blizzard folds pet output into the owner row
-- (peer-consistent reading, not code-proven) and the API
-- has no isPet/owner field at source level. Best available
-- route for a separate pet/creature row if one is emitted:
-- readable classFilename absent/PET, readable creature ID,
-- or readable Pet-/Creature- GUID prefix. Callers pass
-- readable-only fields (nil = secret/absent, never read).
-- EnemyDamageTaken sources ARE creatures: never pet-filter.
function D.IsPetSource(class, creatureID, guid, modeKey)
  if modeKey == "enemyDamageTaken" then return false end
  if type(guid) == "string"
    and (guid:sub(1, 4) == "Pet-"
      or guid:sub(1, 9) == "Creature-") then
    return true
  end
  if class == "PET" then return true end
  if class == nil and creatureID ~= nil then return true end
  return false
end
-- Pets wear neutral grey everywhere (Thaxtin 0.4.0: no
-- paladin-pink voidwalker), bars and holder name alike.
D.PET_COLOUR = { 0.62, 0.62, 0.62 }

-- Appearance scope (Thaxtin 0.4.0): each property settable
-- for All Windows or one window. Per-window override wins;
-- setting All writes the global AND clears per-window
-- overrides for that property, so All truly means all.
D.APPEARANCE_KEYS = { "font", "fontSize", "background",
  "barTexture", "barHeight", "border" }
function D.AppearanceDefaults()
  return { font = "default", fontSize = 10,
    background = "transparent", barTexture = "smooth",
    barHeight = D.METER_ROW_H, border = false }
end
function D.NormalizeAppearance(db)
  db = type(db) == "table" and db or {}
  local app = type(db.appearance) == "table"
    and db.appearance or {}
  app.all = type(app.all) == "table" and app.all or {}
  app.windows = type(app.windows) == "table"
    and app.windows or {}
  local defs = D.AppearanceDefaults()
  for _, k in ipairs(D.APPEARANCE_KEYS) do
    if app.all[k] == nil then
      -- Migrate flat 0.4.0-dev keys if present.
      app.all[k] = db[k] ~= nil and db[k] or defs[k]
    end
  end
  app.all.font = D.FontDef(app.all.font).key
  app.all.fontSize = D.ClampFontSize(app.all.fontSize)
  app.all.background = D.BackgroundDef(app.all.background).key
  app.all.barTexture = D.BarTextureDef(app.all.barTexture).key
  app.all.barHeight = D.ClampBarHeight(app.all.barHeight)
  app.all.border = app.all.border == true
  for i, w in pairs(app.windows) do
    if type(w) ~= "table" then
      app.windows[i] = nil
    else
      if w.font ~= nil then w.font = D.FontDef(w.font).key end
      if w.fontSize ~= nil then
        w.fontSize = D.ClampFontSize(w.fontSize)
      end
      if w.background ~= nil then
        w.background = D.BackgroundDef(w.background).key
      end
      if w.barTexture ~= nil then
        w.barTexture = D.BarTextureDef(w.barTexture).key
      end
      if w.barHeight ~= nil then
        w.barHeight = D.ClampBarHeight(w.barHeight)
      end
      if w.border ~= nil then
        w.border = w.border == true
      end
    end
  end
  db.appearance = app
  return app
end
function D.AppearanceFor(db, index)
  local app = D.NormalizeAppearance(db)
  local out = {}
  local over = app.windows[index] or {}
  for _, k in ipairs(D.APPEARANCE_KEYS) do
    -- Explicit branch: a per-window false (Border off)
    -- must win over an All true; and/or would fall through.
    if over[k] ~= nil then out[k] = over[k]
    else out[k] = app.all[k] end
  end
  return out
end
-- Per-window overrides follow their window (placement
-- sweep 2026-12-30): appearance.windows is index-keyed
-- like anchors, but remove/duplicate never shifted it
-- -- survivors inherited a neighbour's look/bar-height
-- (saved h re-clamped), duplicates got a stale override.
-- Copied: RemoveWindow anchor index-shift shape.
function D.RemoveWindowAppearance(db, index)
  local app = D.NormalizeAppearance(db)
  if app.windows[index] ~= nil then
    table.remove(app.windows, index)
    return true
  end
  -- Sparse overrides past the gap still shift down.
  local moved = false
  for i = index, D.MAX_WINDOWS do
    if app.windows[i + 1] ~= nil then
      app.windows[i] = app.windows[i + 1]
      app.windows[i + 1] = nil
      moved = true
    end
  end
  return moved
end
function D.DuplicateWindowAppearance(db, sourceIndex,
    newIndex)
  local app = D.NormalizeAppearance(db)
  local src = app.windows[sourceIndex]
  if type(src) ~= "table" then
    app.windows[newIndex] = nil
    return false
  end
  local copy = {}
  for k, v in pairs(src) do copy[k] = v end
  app.windows[newIndex] = copy
  return true
end
-- scope: "all" or window index. Returns true if written.
function D.SetAppearance(db, scope, key, value)
  local valid = false
  for _, k in ipairs(D.APPEARANCE_KEYS) do
    if k == key then valid = true end
  end
  if not valid then return false end
  local app = D.NormalizeAppearance(db)
  if scope == "all" then
    app.all[key] = value
    for _, w in pairs(app.windows) do w[key] = nil end
  elseif type(scope) == "number" and scope >= 1 then
    app.windows[scope] = app.windows[scope] or {}
    app.windows[scope][key] = value
  else
    return false
  end
  D.NormalizeAppearance(db)
  return true
end

-- Broker/minimap menu model (SOP section 17 mirror):
-- Show Meters leads (left click opens the panel, so no
-- open entry here -- Thaxtin 2026-12-26), then Show All
-- Windows (0.4.14 auto-hide recovery), then frequent
-- ticks, same order both surfaces.
-- windows: saved states; opts: includePets, locked,
-- warningSounds, warningSoundsGroupedOnly, metersShown
-- (any window shown), showAllOverride. Copied: shared
-- mirror-menu model already feeding minimap + Titan
-- (Broker.lua MenuModel/ToggleBrokerMenu/PrepareTitanMenu).
function D.BrokerMenuModel(windows, opts)
  opts = type(opts) == "table" and opts or {}
  local out = {}
  -- SOP section 28 (Thaxtin 2026-12-30): all three
  -- right-click menus read the same -- minimap, bar
  -- and Titan identical list/order, gold full-name
  -- title first, no Settings/Open Panel entry (left
  -- click opens the panel). Titan route passes
  -- forTitan: Titan's AddTitle/AddControlVars supply
  -- the title and display block there, so the model
  -- omits both to avoid duplicates; Titan-only
  -- center/right-side placement never enters here.
  if not opts.forTitan then
    out[#out + 1] = { kind = "title",
      label = D.FULL_NAME, selected = false,
      enabled = false }
  end
  out[#out + 1] = { kind = "meters",
    label = "Show Meters",
    selected = opts.metersShown == true, enabled = true }
  out[#out + 1] = { kind = "showAll",
    label = "Show All Windows",
    selected = opts.showAllOverride == true,
    enabled = true }
  out[#out + 1] = { kind = "includePets",
    label = "Include Pets",
    selected = opts.includePets == true, enabled = true }
  out[#out + 1] = { kind = "lock", label = "Lock Windows",
    selected = opts.locked == true, enabled = true }
  out[#out + 1] = { kind = "warningSounds",
    label = "Warning Sounds",
    selected = opts.warningSounds == true, enabled = true }
  out[#out + 1] = { kind = "warningSoundsGroupedOnly",
    label = "    Only while grouped",
    selected = opts.warningSoundsGroupedOnly ~= false,
    enabled = true }
  out[#out + 1] = { kind = "defaultSize",
    label = "Default Window Size",
    selected = false, enabled = true }
  for i, win in ipairs(windows or {}) do
    out[#out + 1] = { kind = "window", index = i,
      label = i .. ". " .. D.ModeLabel(win.mode),
      selected = win.shown ~= false, enabled = true }
  end
  -- Base options order (IGROW correct base, HQ
  -- 2026-12-30): own entries first, then Show bar /
  -- Snap to other Ideal bars / Lock bar, then the
  -- display block. Copied: IGROW Minimap.lua
  -- BuildMenuTable + UI.lua BarMenuEntries order
  -- (own ticks, Show bar, Snap, Lock, separator,
  -- face ticks, Hide), restated in this model.
  out[#out + 1] = { kind = "showBar", label = "Show bar",
    selected = opts.showBar ~= false, enabled = true }
  out[#out + 1] = { kind = "barSnap", label = "Snap to other Ideal bars",
    selected = opts.barSnap ~= false, enabled = true }
  -- Lock bar tick (1.0.6, SOP section 28 Option B):
  -- locked bar cannot be dragged or broken loose;
  -- clicks and menus still work. Same mirror menu.
  out[#out + 1] = { kind = "barLock", label = "Lock bar",
    selected = opts.barLocked == true, enabled = true }
  -- Titan standard display block, minimap/bar side
  -- (Copied: IMOB Bar.lua AddBarDisplayEntries, itself
  -- the Titan AddControlVars block minus Titan-only
  -- placement): separator, Show Icon, Show Label Text,
  -- Show Colored Text, Hide. On Titan AddControlVars
  -- appends Titan's own block, so forTitan omits this.
  if not opts.forTitan then
    out[#out + 1] = { kind = "separator", label = "",
      selected = false, enabled = false }
    out[#out + 1] = { kind = "barShowIcon",
      label = "Show Icon",
      selected = opts.barShowIcon ~= false,
      enabled = true }
    out[#out + 1] = { kind = "barShowLabel",
      label = "Show Label Text",
      selected = opts.barShowLabel ~= false,
      enabled = true }
    out[#out + 1] = { kind = "barShowColored",
      label = "Show Colored Text",
      selected = opts.barShowColored ~= false,
      enabled = true }
    out[#out + 1] = { kind = "hideBar", label = "Hide",
      selected = false, enabled = true }
  end
  return out
end

-- Safe LDB registration (0.4.2): colon calls only --
-- a dot call passes the name as self and the library
-- indexes a string's nil proxystorage (live error
-- 2026-12-26). Both calls pcall-guarded (IMAGE peer
-- shape); any failure returns nil, never errors.
function D.RegisterBrokerFeed(ldb, name, attrs)
  if type(ldb) ~= "table" then return nil end
  if type(ldb.GetDataObjectByName) == "function" then
    local ok, existing = pcall(
      ldb.GetDataObjectByName, ldb, name)
    if ok and existing then return existing end
  end
  if type(ldb.NewDataObject) ~= "function" then
    return nil
  end
  local ok, obj = pcall(ldb.NewDataObject, ldb, name, attrs)
  if ok then return obj end
  return nil
end

-- Standalone role bar + snap strip (1.0.6, SOP section 28,
-- Thaxtin 2026-12-30): height 24, width auto-grows, shows
-- the resolved role. Bars snap end to end (LEFT/RIGHT only,
-- flush seam) into one strip via a shared registry; no
-- host addon, subset installs work alone.
-- Copied: snap scoring from D.SnapSide / D.BestSnap above
-- (Logic.lua SnapSide/BestSnap, ForeverMeter mechanism
-- widened after Thaxtin live "finicky": edge within 24,
-- alignment within 48, nearest side scored), restricted
-- to LEFT/RIGHT with a flush seam (no 2px gap).
D.BAR_H = 24
D.BAR_SNAP_EDGE = 24
D.BAR_SNAP_ALIGN = 48
-- Break-loose distance (plain drag, no modifier --
-- Thaxtin simpler ruling 2026-12-30, Alt route
-- dropped): dragging a follower piece this far from
-- its seat breaks it loose to rearrange; under it the
-- strip moves as one / the piece springs back. The
-- head (left end) is the strip handle: plain drag
-- moves the whole strip any distance, never breaks.
-- Tooltip teaches both gestures. Copied: Bazooka
-- bar-vs-plugin drag split (Bar.OnDragStart moves the
-- bar, Plugin.OnDragStart detaches the plugin,
-- Bazooka.lua:457/1449) -- head = bar, follower =
-- plugin, no modifier.
D.BAR_BREAK_DIST = 40
-- Rejoin hysteresis: a broken piece must come back
-- well inside the break distance to rejoin. One shared
-- threshold flickered break/rejoin/break on cursor
-- jitter at the boundary, each flip re-laying the
-- strip and waking every peer watcher (desk simulation
-- 2026-12-30: 6 transitions on a 39/41 jitter path).
D.BAR_REJOIN_DIST = 24
D.BAR_SCALE_MIN = 0.6
D.BAR_SCALE_MAX = 1.6
-- Layering (SOP section 28, Thaxtin 2026-12-30, peer
-- Titan FULLSCREEN plugins): all bars HIGH strata,
-- frame level by strip order (head lowest, follower
-- +1), dragged bar raises above the strip while
-- dragging. Same-strata no-level bars hide under each
-- other on overlap.
D.BAR_BASE_LEVEL = 10
D.BAR_DRAG_RAISE = 100

function D.RoleBarText(role, showLabel)
  -- Show Label Text off drops the label, exactly as
  -- on Titan (IMOB RefreshBarText shape).
  if showLabel == false then return D.RoleLabel(role) end
  return D.BROKER_LABEL .. ": " .. D.RoleLabel(role)
end
-- Width auto-grows to content: icon 16 at x6, text at x27,
-- 8 right padding; never narrower than the house feel.
function D.BarWidth(textWidth, showIcon)
  if type(textWidth) ~= "number" or textWidth ~= textWidth
    or textWidth <= 0 then
    return showIcon == false and 80 or 110
  end
  if showIcon == false then
    return math.max(60, math.ceil(textWidth) + 14)
  end
  return math.max(110, math.ceil(textWidth) + 35)
end
function D.ClampBarScale(v)
  if type(v) ~= "number" or v ~= v then return 1 end
  if v < D.BAR_SCALE_MIN then return D.BAR_SCALE_MIN end
  if v > D.BAR_SCALE_MAX then return D.BAR_SCALE_MAX end
  return v
end
-- Saved bar state, normalized in place: shown default ON,
-- scale clamped, arrangement (prev/next neighbour ids,
-- loose flag, arranged flag) junk-proofed. barArranged
-- false = never placed: first run pre-snaps onto the end
-- of any strip already standing (John Proof discovery).
function D.NormalizeBarState(db)
  db = type(db) == "table" and db or {}
  if type(db.showBar) ~= "boolean" then db.showBar = true end
  -- Snap tick (Thaxtin amendment): default ON; OFF the
  -- bar never snaps or joins the strip.
  if type(db.barSnap) ~= "boolean" then db.barSnap = true end
  -- Lock bar tick (SOP section 28 Option B): default
  -- OFF; junk saved state reads unlocked everywhere
  -- (Copied: IMOB Bar.lua:186 normalize line).
  if type(db.barLocked) ~= "boolean" then
    db.barLocked = false end
  -- Display-block ticks (SOP 28 mirror): default ON.
  if type(db.barShowIcon) ~= "boolean" then
    db.barShowIcon = true end
  if type(db.barShowLabel) ~= "boolean" then
    db.barShowLabel = true end
  if type(db.barShowColored) ~= "boolean" then
    db.barShowColored = true end
  db.barScale = D.ClampBarScale(db.barScale)
  if type(db.barPrev) ~= "string" or db.barPrev == ""
    or db.barPrev == "IDATA" then db.barPrev = nil end
  if type(db.barNext) ~= "string" or db.barNext == ""
    or db.barNext == "IDATA" then db.barNext = nil end
  if db.barPrev and db.barPrev == db.barNext then
    db.barNext = nil
  end
  -- Remembered slot: where the bar sat before Snap was
  -- turned off, so turning it back on slots it home.
  if type(db.barSlotPrev) ~= "string"
    or db.barSlotPrev == "" or db.barSlotPrev == "IDATA" then
    db.barSlotPrev = nil
  end
  if type(db.barSlotNext) ~= "string"
    or db.barSlotNext == "" or db.barSlotNext == "IDATA" then
    db.barSlotNext = nil
  end
  if db.barSlotPrev and db.barSlotPrev == db.barSlotNext then
    db.barSlotNext = nil
  end
  db.barLoose = db.barLoose == true
  db.barArranged = db.barArranged == true
  if db.barLoose then db.barPrev, db.barNext = nil, nil end
  local points = { TOPLEFT = true, TOP = true,
    TOPRIGHT = true, LEFT = true, CENTER = true,
    RIGHT = true, BOTTOMLEFT = true, BOTTOM = true,
    BOTTOMRIGHT = true }
  if not points[db.barPoint] or not points[db.barRelPoint]
    or type(db.barX) ~= "number" or db.barX ~= db.barX
    or type(db.barY) ~= "number" or db.barY ~= db.barY then
    db.barPoint, db.barRelPoint = nil, nil
    db.barX, db.barY = nil, nil
  end
  return db
end

-- Side of `other` a dropped bar rect snapped against,
-- LEFT/RIGHT only (end to end), flush seam. Rects are
-- { left, right, bottom, top } (frame GetRect order).
-- Copied scoring: D.SnapSide above, sides restricted.
function D.BarSnapSide(rect, other, edge, align)
  edge = edge or D.BAR_SNAP_EDGE
  align = align or D.BAR_SNAP_ALIGN
  if type(rect) ~= "table" or type(other) ~= "table" then
    return nil
  end
  for i = 1, 4 do
    if type(rect[i]) ~= "number"
      or type(other[i]) ~= "number" then
      return nil
    end
  end
  local crossV = math.min(math.abs(rect[3] - other[3]),
    math.abs(rect[4] - other[4]))
  if crossV > align then return nil end
  -- Approach side gates the candidate: a piece coming
  -- from the left can only seat LEFT, from the right
  -- only RIGHT. Ungated, a piece overlapping a narrow
  -- bar from the left scores its right edge against
  -- the bar's right edge and seats INSIDE the strip
  -- instead of on its left end -- left snap read hard
  -- live while right snap worked (Thaxtin 2026-12-30).
  local centre = (rect[1] + rect[2]) / 2
  local otherCentre = (other[1] + other[2]) / 2
  local candidates = {}
  if centre >= otherCentre then
    candidates[#candidates + 1] = { side = "RIGHT",
      edge = math.abs(rect[1] - other[2]) }
  end
  if centre <= otherCentre then
    candidates[#candidates + 1] = { side = "LEFT",
      edge = math.abs(rect[2] - other[1]) }
  end
  local best, bestScore = nil, nil
  for _, c in ipairs(candidates) do
    if c.edge <= edge then
      local score = c.edge + crossV
      if bestScore == nil or score < bestScore then
        best, bestScore = c.side, score
      end
    end
  end
  return best
end
-- Nearest bar snap among registry others ({ id =, rect = });
-- returns id, side, score or nil. Copied: D.BestSnap
-- nearest-scored shape, LEFT/RIGHT only.
function D.BestBarSnap(rect, others)
  local bestId, bestSide, bestScore = nil, nil, nil
  for _, other in ipairs(others or {}) do
    local side = D.BarSnapSide(rect, other.rect)
    if side then
      local o = other.rect
      local crossV = math.min(math.abs(rect[3] - o[3]),
        math.abs(rect[4] - o[4]))
      local edge = side == "RIGHT"
        and math.abs(rect[1] - o[2])
        or math.abs(rect[2] - o[1])
      local score = edge + crossV
      if bestScore == nil or score < bestScore then
        bestId, bestSide, bestScore = other.id, side, score
      end
    end
  end
  return bestId, bestSide, bestScore
end

-- Strip chain model (pure): nodes is an array of
-- { id =, shown =, prev = id|nil, next = id|nil } in
-- registry order. A strip is one chain; a loose bar is a
-- chain of one. Hidden pieces keep their slot in the
-- chain: the visible list closes the gap, and reshowing
-- slots the piece back where it was.
local function BarNode(nodes, id)
  for _, n in ipairs(nodes or {}) do
    if n.id == id then return n end
  end
  return nil
end
-- All chains, each an ordered id list (hidden included).
-- Registry order breaks ties; cycles and dangling links
-- can never loop or drop a bar.
function D.BarStripChains(nodes)
  nodes = type(nodes) == "table" and nodes or {}
  local seen, chains = {}, {}
  local function walk(start)
    local chain, node = {}, start
    while node and not seen[node.id] do
      seen[node.id] = true
      chain[#chain + 1] = node.id
      node = node.next and BarNode(nodes, node.next) or nil
    end
    if #chain > 0 then chains[#chains + 1] = chain end
  end
  for _, n in ipairs(nodes) do
    if not n.prev or not BarNode(nodes, n.prev) then
      walk(n)
    end
  end
  for _, n in ipairs(nodes) do
    if not seen[n.id] then walk(n) end
  end
  return chains
end
-- Heal conflicting chain claims into one consistent
-- chain per connected strip. Peer bars seat themselves
-- by writing only their own stripAnchor (IDLE
-- AnchorToStrip shape): two pieces can claim the same
-- prev, a LEFT claim can contradict a prev claim, or
-- claims can cycle. Derived naively, the extra piece
-- orphans into its own chain -- LayoutStrip never
-- anchors it, ChainOf calls it loose/head, and the
-- strip falls apart on drag (Thaxtin live 2026-12-30,
-- despite the head handle). A conflicted component is
-- re-ordered by physical left (node.left, registry
-- order breaking ties) -- the strip the player sees --
-- and relinked prev/next consistently. A consistent
-- chain is never touched, so a normal drag/rearrange
-- cannot be re-ordered under the cursor.
-- Copied: none -- new, peer-checked IDLE AnchorToStrip
-- (own-anchor-only writes), ITIME Surfaces.lua and
-- IMOB/IOPEN Bar.lua Nodes derivation (same conflict
-- hole in every copy).
function D.BarStripCanonicalize(nodes)
  nodes = type(nodes) == "table" and nodes or {}
  local byId = {}
  for i, n in ipairs(nodes) do
    n.index = n.index or i
    byId[n.id] = n
  end
  -- Undirected adjacency from every claim, plus the
  -- conflict census: duplicate prev/next claimants or
  -- a prev/next pair that does not answer each other.
  local adj, conflict = {}, {}
  local function link(a, b)
    if not byId[a] or not byId[b] or a == b then
      return
    end
    adj[a] = adj[a] or {}
    adj[b] = adj[b] or {}
    adj[a][b] = true
    adj[b][a] = true
  end
  local prevClaims, nextClaims = {}, {}
  for _, n in ipairs(nodes) do
    if n.prev and byId[n.prev] then
      link(n.id, n.prev)
      prevClaims[n.prev] = (prevClaims[n.prev] or 0) + 1
      if byId[n.prev].next ~= n.id then
        conflict[n.id] = true
        conflict[n.prev] = true
      end
    end
    if n.next and byId[n.next] then
      link(n.id, n.next)
      nextClaims[n.next] = (nextClaims[n.next] or 0) + 1
      if byId[n.next].prev ~= n.id then
        conflict[n.id] = true
        conflict[n.next] = true
      end
    end
  end
  for id, c in pairs(prevClaims) do
    if c > 1 then conflict[id] = true end
  end
  for id, c in pairs(nextClaims) do
    if c > 1 then conflict[id] = true end
  end
  local seen = {}
  for _, start in ipairs(nodes) do
    if not seen[start.id] and adj[start.id] then
      local comp, stack = {}, { start.id }
      seen[start.id] = true
      local bad = false
      while #stack > 0 do
        local id = table.remove(stack)
        comp[#comp + 1] = byId[id]
        if conflict[id] then bad = true end
        for nb in pairs(adj[id] or {}) do
          if not seen[nb] then
            seen[nb] = true
            stack[#stack + 1] = nb
          end
        end
      end
      -- A claim cycle answers itself pairwise, so no
      -- conflict above fires; it shows as at least as
      -- many undirected edges as pieces.
      local edges = 0
      for _, n in ipairs(comp) do
        for _ in pairs(adj[n.id] or {}) do
          edges = edges + 1
        end
      end
      if edges / 2 >= #comp then bad = true end
      if bad and #comp > 1 then
        table.sort(comp, function(a, b)
          local la = type(a.left) == "number"
            and a.left or nil
          local lb = type(b.left) == "number"
            and b.left or nil
          if la and lb and la ~= lb then
            return la < lb
          end
          if la and not lb then return true end
          if lb and not la then return false end
          return (a.index or 0) < (b.index or 0)
        end)
        for i, n in ipairs(comp) do
          n.prev = comp[i - 1] and comp[i - 1].id
            or nil
          n.next = comp[i + 1] and comp[i + 1].id
            or nil
        end
      end
    end
  end
  return nodes
end
-- Visible ids of one chain, in order: hiding a middle
-- piece closes the gap in this list.
function D.BarStripVisible(nodes, chain)
  local out = {}
  for _, id in ipairs(chain or {}) do
    local n = BarNode(nodes, id)
    if n and n.shown ~= false then out[#out + 1] = id end
  end
  return out
end
-- Detach a piece: its neighbours link to each other (gap
-- closes), the piece stands loose. Returns true if the
-- piece was in a chain.
function D.BarStripDetach(nodes, id)
  local node = BarNode(nodes, id)
  if not node then return false end
  local was = node.prev ~= nil or node.next ~= nil
  local prev = node.prev and BarNode(nodes, node.prev)
  local nxt = node.next and BarNode(nodes, node.next)
  if prev then prev.next = node.next end
  if nxt then nxt.prev = node.prev end
  node.prev, node.next = nil, nil
  return was
end
-- Insert a piece beside a target: side "RIGHT" seats it
-- on the target's right, "LEFT" on its left, relinking
-- the chain (rearrange / snap-on / slot-back all land
-- here). The piece's old neighbours close their gap.
function D.BarStripInsert(nodes, id, targetId, side)
  if id == targetId then return false end
  local node = BarNode(nodes, id)
  local target = BarNode(nodes, targetId)
  if not node or not target then return false end
  if side ~= "LEFT" and side ~= "RIGHT" then return false end
  D.BarStripDetach(nodes, id)
  if side == "RIGHT" then
    local nxt = target.next and BarNode(nodes, target.next)
    node.prev, node.next = targetId, target.next
    target.next = id
    if nxt then nxt.prev = id end
  else
    local prev = target.prev and BarNode(nodes, target.prev)
    node.next, node.prev = targetId, target.prev
    target.prev = id
    if prev then prev.next = id end
  end
  return true
end
-- Insert a whole chain beside a target (combo attach,
-- Thaxtin live 2026-12-30: IDATA+IGOLD pair would not
-- attach to the main strip -- plain drag of an in-strip
-- piece never evaluated a drop seat, and inserting the
-- grabbed piece alone would tear the pair's order).
-- Side "LEFT" seats the chain before the target,
-- "RIGHT" after it; both chains keep their internal
-- order. The chain must be a whole chain (head prev
-- and tail next nil in the model); a target inside the
-- chain or junk shapes refuse.
-- Copied: BarStripInsert relink shape above, widened
-- from one piece to the chain ends.
function D.BarStripInsertChain(nodes, chain, targetId,
    side)
  if type(chain) ~= "table" or #chain == 0 then
    return false
  end
  if side ~= "LEFT" and side ~= "RIGHT" then
    return false
  end
  local target = BarNode(nodes, targetId)
  if not target then return false end
  local head = BarNode(nodes, chain[1])
  local tail = BarNode(nodes, chain[#chain])
  if not head or not tail then return false end
  for _, id in ipairs(chain) do
    if id == targetId or not BarNode(nodes, id) then
      return false
    end
  end
  if head.prev ~= nil or tail.next ~= nil then
    return false
  end
  if side == "LEFT" then
    local prev = target.prev
      and BarNode(nodes, target.prev)
    head.prev = target.prev
    if prev then prev.next = chain[1] end
    tail.next = targetId
    target.prev = chain[#chain]
  else
    local nxt = target.next
      and BarNode(nodes, target.next)
    tail.next = target.next
    if nxt then nxt.prev = chain[#chain] end
    head.prev = targetId
    target.next = chain[1]
  end
  return true
end
-- Pre-snap: a new bar seats on the end of the strip --
-- right of the last piece of the longest chain standing
-- (registry order alone when every bar is loose). A bar
-- alone in the registry stays loose at its default spot.
function D.BarStripAppendEnd(nodes, id)
  local node = BarNode(nodes, id)
  if not node or #(nodes or {}) < 2 then return false end
  local best = nil
  for _, chain in ipairs(D.BarStripChains(nodes)) do
    local hasSelf = false
    for _, cid in ipairs(chain) do
      if cid == id then hasSelf = true end
    end
    if not hasSelf
      and (not best or #chain > #best) then
      best = chain
    end
  end
  if not best then return false end
  return D.BarStripInsert(nodes, id, best[#best], "RIGHT")
end
-- Drag state machine (no modifier): plain drag on
-- the head (left end) moves the strip as one any
-- distance; plain drag on a follower under the break
-- distance moves the strip, past it breaks the piece
-- loose to rearrange (dragged back under the rejoin
-- distance it rejoins its slot -- springs back); the
-- drop seats it in the slot chosen, or loose. Loose
-- bar moves alone. Thaxtin simpler ruling 2026-12-30
-- replaced the Alt detach route; tooltip names the
-- head handle so the middle-piece break reads as
-- rearrange, not a broken strip drag.
-- Copied: Bazooka Bar.OnDragStart (bar moves whole)
-- vs Plugin.OnDragStart detachPlugin (plugin detaches
-- to rearrange), Bazooka.lua:457/1449/924.
function D.BarDragDecision(distance, broke, inStrip,
    isHead)
  if not inStrip then return "loose" end
  if isHead then return "strip" end
  if type(distance) ~= "number" or distance ~= distance then
    return broke and "break" or "strip"
  end
  if broke then
    return distance <= D.BAR_REJOIN_DIST
      and "rejoin" or "break"
  end
  if distance <= D.BAR_BREAK_DIST then
    return "strip"
  end
  return "break"
end
-- Elected owner (SOP section 28 Option B, Thaxtin
-- 2026-12-30): peer host model without a host addon --
-- Bazooka/Titan have one host frame owning the ordered
-- plugin list and every layout write; here the FIRST
-- bar to register is elected owner and is the sole
-- layout writer, every other bar only registers its
-- entry and requests layout. Election is registry
-- order (load order): deterministic, no negotiation,
-- no heartbeat. Takeover: if the owner entry leaves
-- the registry (addon disabled/removed, frame gone),
-- the next entry in order is owner from that moment;
-- its watcher sees the owner id change and lays out.
-- A hidden owner still owns: management runs on a
-- dedicated frame, never the bar frame itself (a
-- hidden frame's OnUpdate stops). Pure: entries are
-- plain tables, junk in -> nil out.
function D.BarStripOwnerId(entries)
  if type(entries) ~= "table" then return nil end
  local first = entries[1]
  if type(first) ~= "table" then return nil end
  if type(first.id) ~= "string" or first.id == "" then
    return nil
  end
  return first.id
end
function D.BarIsStripOwner(entries, id)
  return id ~= nil and D.BarStripOwnerId(entries) == id
end
-- Drop seat by nearest slot edge (Bazooka Plugin
-- getDropPlace shape, research igrow-full-peer-sweep
-- Bazooka.lua:1665: nearest of each piece's left/right
-- edge-centres to the drop centre decides the slot).
-- Edge-distance scoring alone (BestBarSnap) misses a
-- wide piece dropped overlapping narrow pieces -- both
-- its edges land past the catch -- so rearrange drops
-- read finicky. Gate stays ours: vertical alignment
-- within BAR_SNAP_ALIGN and the rect overlapping or
-- within BAR_SNAP_EDGE horizontally, so a far drop
-- never teleports into the strip.
function D.BarStripDropSeat(rect, others)
  if type(rect) ~= "table" then return nil end
  for i = 1, 4 do
    if type(rect[i]) ~= "number" then return nil end
  end
  local cx = (rect[1] + rect[2]) / 2
  local cy = (rect[3] + rect[4]) / 2
  local bestId, bestSide, bestDist = nil, nil, nil
  for _, other in ipairs(others or {}) do
    local o = other.rect
    if type(o) == "table" and type(o[1]) == "number" then
      local crossV = math.min(math.abs(rect[3] - o[3]),
        math.abs(rect[4] - o[4]))
      local nearX = rect[1] <= o[2] + D.BAR_SNAP_EDGE
        and rect[2] >= o[1] - D.BAR_SNAP_EDGE
      if crossV <= D.BAR_SNAP_ALIGN and nearX then
        local midY = (o[3] + o[4]) / 2
        local ld = (cx - o[1]) ^ 2 + (cy - midY) ^ 2
        local rd = (cx - o[2]) ^ 2 + (cy - midY) ^ 2
        local side, dist = "LEFT", ld
        if rd < ld then side, dist = "RIGHT", rd end
        if bestDist == nil or dist < bestDist then
          bestId, bestSide, bestDist =
            other.id, side, dist
        end
      end
    end
  end
  return bestId, bestSide
end
-- Watcher seat gate: seat ourselves only when the
-- neighbour we remember has newly registered (load
-- order), on first run, or when forced (Snap tick on,
-- init, reset). A deliberate detach -- ours or a
-- peer's -- leaves the neighbour standing and known;
-- reseating then is the strip reforming under the
-- player's hand, and every desk copy doing it is the
-- mechanism war that tore the strip live. Titan/
-- Bazooka never reseat: one host owns the bar and a
-- detached plugin stays detached until dropped back.
function D.BarSeatGate(wantPrev, wantNext, known,
    present, force)
  if force then return true end
  known = type(known) == "table" and known or {}
  present = type(present) == "table" and present or {}
  if wantPrev or wantNext then
    local w = wantPrev or wantNext
    return present[w] == true and not known[w]
  end
  for id in pairs(present) do
    if not known[id] then return true end
  end
  return false
end
-- Pending saved claim: a remembered neighbour that
-- cannot seat yet -- absent from the registry (addon
-- off / not yet registered) or standing with its Snap
-- tick off. A passive save (peer SaveAll on its drop,
-- scale slider, append-end SaveChain) while the claim
-- is pending must preserve it: SaveOwn reading live
-- links alone saw loose, wiped prev/next/slot and
-- saved the stale PlaceOwn spot, so the strip place
-- was lost for good when the neighbour returned
-- (placement audit 2026-12-30, reload orders simulated
-- head/follower/loose x neighbour early/late/absent).
-- Deliberate loose drops clear the claim explicitly in
-- DragStop, so preservation never resurrects a piece
-- the player placed loose on purpose.
-- Copied: none -- new, peer-checked IMOB/IGOLD SaveOwn
-- (follower point fixed there; claim wipe still in
-- every copy: IDATA/ITIME/IOPEN/IGROW/IMOB/IGOLD).
function D.BarPendingClaim(wantPrev, wantNext, present,
    snapOn)
  present = type(present) == "table" and present or {}
  snapOn = type(snapOn) == "table" and snapOn or {}
  local function pending(want)
    if type(want) ~= "string" or want == "" then
      return nil
    end
    if not present[want] or snapOn[want] == false then
      return want
    end
    return nil
  end
  return pending(wantPrev), pending(wantNext)
end
-- Physical point save decision: loose/head saves its
-- UIParent spot; a follower anchored to its prev by
-- layout saves its physical spot too (IMOB Bar.lua
-- SaveOwn / IGOLD identical: arrangement alone reseats
-- only while the neighbour stands -- peer off/late on
-- reload dropped the follower at its stale pre-strip
-- point). A pending claim standing at the stale
-- PlaceOwn spot (UIParent anchor, not yet seated)
-- saves nothing: overwriting the follower's physical
-- point with the stale spot is the placement loss.
function D.BarSavePointDecision(loose, ownPrev,
    relIsPeer, pending)
  if relIsPeer then return true end
  if pending then return false end
  return loose == true or ownPrev == nil
end
-- Watcher gate with snap flips: known ids stay known
-- (deliberate detach never reseats), except a
-- neighbour whose Snap tick flipped off -> on since
-- the last tick -- its return is a new registration
-- for seat purposes, or a pending claim behind a
-- snap-off neighbour never seats when it comes back.
-- Returns a fresh known set; peer seat callbacks read
-- it as the plain known set (protocol-compatible).
function D.BarWatcherGate(known, wasSnap, nowSnap)
  known = type(known) == "table" and known or {}
  wasSnap = type(wasSnap) == "table" and wasSnap or {}
  nowSnap = type(nowSnap) == "table" and nowSnap or {}
  local gate = {}
  for id in pairs(known) do gate[id] = true end
  for id, on in pairs(nowSnap) do
    if on and wasSnap[id] == false then
      gate[id] = nil
    end
  end
  return gate
end
-- Saved head/loose point: only a UIParent-relative
-- anchor may be stored raw. A head anchored to a peer
-- (LEFT to prev RIGHT, 0/0 -- layout inherit or a
-- relinked head) stored raw replays against UIParent
-- on reload and the bar jumps to the screen edge,
-- tearing the strip (desk simulation 2026-12-30).
-- Peer-anchored heads save their physical spot as
-- TOPLEFT against UIParent BOTTOMLEFT instead.
-- Copied: none -- new, peer-checked Bazooka
-- detachPlugin (host owns list + neighbours atomically;
-- our per-addon claims need the same atomic save).
function D.BarSavedPoint(point, relIsUIParent, relPoint,
    x, y, left, top, scale)
  if relIsUIParent and type(point) == "string"
    and type(relPoint) == "string"
    and type(x) == "number" and x == x
    and type(y) == "number" and y == y then
    return point, relPoint, x, y
  end
  if type(left) == "number" and left == left
    and type(top) == "number" and top == top then
    if type(scale) ~= "number" or scale <= 0 then
      scale = 1
    end
    return "TOPLEFT", "BOTTOMLEFT",
      left / scale, top / scale
  end
  return nil
end


D.BuildDamageRows = D.BuildMeterRows -- 0.1.1 name, kept
