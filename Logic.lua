-- Ideal Detailed Analysis & Threat Analyzer (IDATA) — pure logic.
-- No WoW API here: callers guard secret values first and pass only
-- readable data (or explicit secret flags) into these functions.
-- That split is what the bench suite tests headless.

IDATA = IDATA or {}
local D = IDATA
D.VERSION = "1.0.5"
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

-- Clamp a dragged size; non-numbers fall back to the default.
function D.ClampMeterSize(w, h, barHeight)
  if type(w) ~= "number" then w = D.METER_DEFAULT_W end
  if type(h) ~= "number" then
    h = D.MeterDefaultHeight(barHeight)
  end
  w = math.max(D.METER_MIN_W, math.min(D.METER_MAX_W, w))
  h = math.max(D.MeterMinHeight(barHeight),
    math.min(D.MeterMaxHeight(barHeight), h))
  return w, h
end

-- Background opacity 0..1, transparent (0) by default (0.1.3).
function D.ClampOpacity(v)
  if type(v) ~= "number" then return 0 end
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
-- addendum 2026-12-25): dropped near the other window's edge, a
-- window anchors to it with a 2px gap and follows it; dragging
-- the follower detaches it. FM snaps all four sides but needs
-- the cross-axis edges within 15 too, so side-by-side drops
-- effectively never caught (Thaxtin live: "snapping currently
-- is only from top to bottom", "finicky"). Ours keeps the FM
-- mechanism and widens the catch: edge within 24, alignment
-- within 48 on either flush edge, nearest side wins, anchor
-- seats flush. Beyond either bound = no snap, so dragging
-- apart still detaches. Rects are { left, right, top, bottom }.
D.SNAP_THRESHOLD = 24
D.SNAP_ALIGN = 48
D.SNAP_GAP = 2
local SNAP_SIDES = { BOTTOM = true, TOP = true,
  RIGHT = true, LEFT = true }
function D.ValidSnapSide(side) return SNAP_SIDES[side] == true end

-- Side of `other` that `rect` was dropped against, or nil.
-- Every side is scored (edge distance + alignment distance)
-- and the nearest wins, so corner drops go to the side the
-- hand was closest to, never to check order.
function D.SnapSide(rect, other, threshold, align)
  threshold = threshold or D.SNAP_THRESHOLD
  align = align or D.SNAP_ALIGN
  for i = 1, 4 do
    if type(rect[i]) ~= "number"
      or type(other[i]) ~= "number" then
      return nil
    end
  end
  local crossH = math.min(math.abs(rect[1] - other[1]),
    math.abs(rect[2] - other[2]))
  local crossV = math.min(math.abs(rect[3] - other[3]),
    math.abs(rect[4] - other[4]))
  local candidates = {
    { side = "BOTTOM", edge = math.abs(rect[3] - other[4]),
      cross = crossH },
    { side = "TOP", edge = math.abs(rect[4] - other[3]),
      cross = crossH },
    { side = "RIGHT", edge = math.abs(rect[1] - other[2]),
      cross = crossV },
    { side = "LEFT", edge = math.abs(rect[2] - other[1]),
      cross = crossV },
  }
  local best, bestScore = nil, nil
  for _, c in ipairs(candidates) do
    if c.edge <= threshold and c.cross <= align then
      local score = c.edge + c.cross
      if bestScore == nil or score < bestScore then
        best, bestScore = c.side, score
      end
    end
  end
  return best
end

-- Nearest snap among many windows (0.3.1): others is a list
-- of { index =, rect = }; returns index, side or nil.
function D.BestSnap(rect, others)
  local bestIndex, bestSide, bestScore = nil, nil, nil
  for _, other in ipairs(others or {}) do
    local side = D.SnapSide(rect, other.rect)
    if side then
      local o = other.rect
      local crossH = math.min(math.abs(rect[1] - o[1]),
        math.abs(rect[2] - o[2]))
      local crossV = math.min(math.abs(rect[3] - o[3]),
        math.abs(rect[4] - o[4]))
      local edge = side == "BOTTOM" and math.abs(rect[3] - o[4])
        or side == "TOP" and math.abs(rect[4] - o[3])
        or side == "RIGHT" and math.abs(rect[1] - o[2])
        or math.abs(rect[2] - o[1])
      local cross = (side == "BOTTOM" or side == "TOP")
        and crossH or crossV
      local score = edge + cross
      if bestScore == nil or score < bestScore then
        bestIndex, bestSide, bestScore = other.index, side, score
      end
    end
  end
  return bestIndex, bestSide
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
          anchor = { to = other.index, side = side } }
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
    x = type(src.x) == "number" and src.x + 24 or nil,
    y = type(src.y) == "number" and src.y - 24 or nil,
  }
  if type(placement) == "table"
    and type(placement.x) == "number"
    and type(placement.y) == "number" then
    copy.x, copy.y = placement.x, placement.y
    if type(placement.anchor) == "table" then
      copy.anchor = { to = placement.anchor.to,
        side = placement.anchor.side }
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
-- Flush on the cross axis: TOP/BOTTOM share the left edge,
-- LEFT/RIGHT share the top edge, wherever the drop landed
-- inside the alignment tolerance.
local SNAP_ANCHORS = {
  BOTTOM = { "TOPLEFT", "BOTTOMLEFT", 0, -D.SNAP_GAP },
  TOP = { "BOTTOMLEFT", "TOPLEFT", 0, D.SNAP_GAP },
  RIGHT = { "TOPLEFT", "TOPRIGHT", D.SNAP_GAP, 0 },
  LEFT = { "TOPRIGHT", "TOPLEFT", -D.SNAP_GAP, 0 },
}
function D.SnapAnchorPoint(side) return SNAP_ANCHORS[side] end

-- A saved anchor, normalized: { to = other index, side } or
-- nil. Self-anchors and junk sides never survive a reload.
function D.NormalizeAnchor(saved, index)
  if type(saved) ~= "table" then return nil end
  local to = saved.to
  if type(to) ~= "number" or to ~= math.floor(to)
    or to < 1 or to > D.MAX_WINDOWS or to == index
    or not D.ValidSnapSide(saved.side) then
    return nil
  end
  return { to = to, side = saved.side }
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

-- Header drag-start state (0.2.0): dragging a snapped follower
-- detaches it (peer behaviour; dragging the parent carries the
-- follower via its frame anchor, untouched here). Returns true
-- when an anchor was cleared. Pure; Meter.lua re-seats the
-- frame at its current point before StartMoving.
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
    x = type(saved.x) == "number" and saved.x or defaults.x,
    y = type(saved.y) == "number" and saved.y or defaults.y,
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
  -- Cyclic anchors drop to the saved absolute point.
  for index = 1, count do
    if windows[index].anchor
      and (windows[index].anchor.to > count
        or not D.AnchorValid(windows, index)) then
      windows[index].anchor = nil
    end
  end
  for key in pairs(windows) do
    if type(key) ~= "number" or key < 1 or key > count
      or key ~= math.floor(key) then
      windows[key] = nil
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

D.BuildDamageRows = D.BuildMeterRows -- 0.1.1 name, kept
