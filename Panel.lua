-- Ideal Detailed Analysis & Threat Analyzer (IDATA) panel:
-- Settings / What's New / About tabs, Family Panel SOP dress
-- (family-panel-sop-20261219.md, IRS/IDLE shipped patterns).
-- Every visible control wired. Functional subtitle sits
-- under the panel title in the banner (SOP basics); the
-- settled hook stays separate in About.

local D = IDATA
local panel, pages, tabBtns = nil, {}, {}
local minimapCheck, autoResetCheck, roleBtn
local windowChecks, windowLabels = {}, {}
local opacitySlider, opacityValue = nil, nil
local appearanceScope = "all" -- "all" or window index
local scopeBtn, fontBtn, bgBtn, barBtn, sizeValue,
  barHeightValue
local testCheck
local warnCheck, warnYellowBtn, warnRedBtn, warnDelayValue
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

local WHATS_NEW = {
  { "0.4.56", "The panel title carries its functional "
    .. "subtitle now -- Damage, threat and loot-roll "
    .. "meters, with threat on every nameplate -- so "
    .. "what IDATA does reads at a glance. The hook "
    .. "stays in About." },
  { "0.4.55", "Escalating from yellow to red always "
    .. "rings the red warning bell now, even inside "
    .. "the Sound delay -- that is the warning that "
    .. "matters most. The delay still stops repeat "
    .. "dings and red-yellow-red bounce spam." },
  { "0.4.54", "Warning sounds have a Sound delay in "
    .. "Settings now (5 seconds by default, 0 to 15): "
    .. "one shared quiet period after either bell, so "
    .. "threat bouncing yellow-red-yellow-red dings "
    .. "once instead of spamming. The first rise still "
    .. "sounds at once; repeats wait out the delay." },
  { "0.4.53", "Auction Bell is the yellow warning "
    .. "sound by default now, and Alarm Bell the red "
    .. "-- the two bells also sit at the top of the "
    .. "sound list in Settings. Still off by default, "
    .. "and a sound you picked yourself stays picked." },
  { "0.4.52", "Boss Warning is out of the warning "
    .. "sound choices -- too useless to warn with. "
    .. "Alarm Bell takes its place in Settings under "
    .. "Warning Sounds, loud and distinct. If you had "
    .. "picked Boss Warning, that colour now plays "
    .. "Alarm Bell." },
  { "0.4.51", "Include Pets sits at the bottom of "
    .. "the Menu Modes section now, indented under "
    .. "Session -- it shapes every mode's rows, so it "
    .. "belongs with the modes, not Window. Still off "
    .. "by default." },
  { "0.4.50", "Warning sounds live in Settings only "
    .. "now: the enable tick and the Yellow and Red "
    .. "sound pickers are together under Warning Sounds "
    .. "in the Settings tab, with Preview buttons. It "
    .. "is a one-and-done set, so the window Menu "
    .. "Plates section no longer carries them. Still "
    .. "off by default, and your saved choices carry "
    .. "over exactly." },
  { "0.4.49", "Details! We don't need no stinking "
    .. "details! The hook is settled and sits in "
    .. "About under the title -- poking at the heavy "
    .. "meters is half the fun." },
  { "0.4.48", "Menu marks are distinct now: sections "
    .. "fold with [+] and [-], and the chosen entry "
    .. "carries a star -- no more matching arrows for "
    .. "selected and collapsed." },
  { "0.4.47", "Settings sits at the bottom of every "
    .. "window's Menu now, below Role and the Modes, "
    .. "Plates and Window sections. Role stays at the "
    .. "very top above Modes, and clicking Settings "
    .. "still opens the panel straight on the Settings "
    .. "tab." },
  { "0.4.46", "The window Menu stays in one column "
    .. "now whenever it fits your screen -- with the "
    .. "collapsible Modes, Plates and Window sections "
    .. "it fits, so no more split menu. It only spreads "
    .. "into columns if every section is open and the "
    .. "entries genuinely run taller than the screen." },
  { "0.4.45", "The window Menu sections run Modes, "
    .. "Plates, then Window now -- the combat choices "
    .. "stay together, and the window housekeeping "
    .. "sits below them. Settings and Role still sit "
    .. "at the top, Modes still starts open, and the "
    .. "Menu still remembers how you left it." },
  { "0.4.44", "Auto-Reset in Instance moves out of "
    .. "the window Menu into Settings, under General -- "
    .. "it is a set-once choice, on by default, and "
    .. "your saved choice carries over exactly. Role "
    .. "stays at the top of the Menu, where it can "
    .. "change with your run." },
  { "0.4.43", "Role sits at the very top of the "
    .. "window Menu now, under Settings and above "
    .. "Modes -- it steers the crossed swords, so it "
    .. "is no longer buried down in Plates." },
  { "0.4.42", "The window Menu is categorized now: "
    .. "Modes, Window and Plates, each a heading you "
    .. "can click to collapse or expand. Modes starts "
    .. "open, Window and Plates closed, and the Menu "
    .. "remembers how you left it. Settings still sits "
    .. "at the top, and every entry is still there -- "
    .. "just folded away until you want it." },
  { "0.4.41", "Settings now sits at the top of every "
    .. "window's Menu. Click it and the panel opens "
    .. "straight on the Settings tab -- appearance, "
    .. "warning sounds and the rest, no hunting for "
    .. "the minimap button." },
  { "0.4.40", "Bells and whistles, literally: the "
    .. "too-quiet Soft Click, Scroll Tick and Menu Open "
    .. "warning sounds are gone, replaced by Auction "
    .. "Bell, Queue Horn and Boss Warning -- loud and "
    .. "distinct, so a warning actually warns. Light "
    .. "Ping stays the yellow default, Raid Warning the "
    .. "red, and Alarm Clock and Level Up stay too. If "
    .. "you had picked one of the quiet ones, that colour "
    .. "is back on its default. The window Menu also "
    .. "splits into columns now so every entry fits on "
    .. "screen wherever the window sits -- the Plates "
    .. "and sound settings were falling off the bottom." },
  { "0.4.39", "Pick the warning sounds right in a "
    .. "window's Menu now: Yellow Sound and Red Sound "
    .. "sit under the Warning Sounds tick in Plates. "
    .. "Click one to step to the next sound and hear "
    .. "it straight away. The Settings dropdowns still "
    .. "work and always show the same choice." },
  { "0.4.38", "Warning sounds for the crossed swords: "
    .. "a light ping when they go yellow, a raid warning "
    .. "when they go red -- off by default. Tick Warning "
    .. "Sounds in a window's Menu to enable, and pick each "
    .. "sound in Settings under Warning Sounds, with a "
    .. "Preview button to hear your choice. One sound per "
    .. "rise for the whole pull, never a spam chorus." },
  { "0.4.37", "Loot Rolls joins the Menu as a "
    .. "thirteenth window mode, and Duplicate Window "
    .. "now goes to thirteen. Pick Loot Rolls and the "
    .. "window logs this session's group loot newest "
    .. "first: the item, who picked Need, Greed or "
    .. "Pass and what they rolled, and who won -- your "
    .. "rows in gold, the winner marked. Scroll for "
    .. "older drops. Reset clears the log with the "
    .. "meters." },
  { "0.4.36", "One way into a meter window's menu "
    .. "now: the Menu button in its header. The "
    .. "right-click duplicate on the window itself is "
    .. "gone -- drag the header to move, Menu for "
    .. "everything else. Right-clicking the minimap "
    .. "or Titan button still opens Options, "
    .. "unchanged." },
  { "0.4.35", "The crossed swords now sit clear "
    .. "above the debuff dots over enemy nameplates "
    .. "instead of inside them, so the yellow and red "
    .. "warning and your dots both read at a glance in "
    .. "a busy pull. Same size, same colours, same "
    .. "meaning." },
  { "0.4.34", "The crossed swords over enemy "
    .. "nameplates are bigger -- half again their old "
    .. "size, still top centre of the plate, so the "
    .. "yellow and red warning reads at a glance in a "
    .. "busy pull. Same colours, same meaning: yellow "
    .. "closing on the tank, red once the mob is on "
    .. "you, nothing while you are safe." },
  { "0.4.33", "Long names stay on one line in the "
    .. "meter windows now. A name too long for its bar "
    .. "truncates with an ellipsis instead of wrapping "
    .. "onto a second line over the rows below, and the "
    .. "value column stays clear in every mode." },
  { "0.4.32", "Dungeon nameplates fixed: the holder "
    .. "name beside the threat % shows again in "
    .. "instances (grey there, as the game seals it), "
    .. "and the crossed swords keep telling the truth "
    .. "when the game hides your exact threat band -- "
    .. "nothing while you are safe, yellow when you "
    .. "are closing on the tank, red once the mob is "
    .. "on you. One plate hiccup can no longer blank "
    .. "the name and the swords together." },
  { "0.4.31", "Connected windows resize together: "
    .. "drag one snapped window's resize grip and the "
    .. "whole connected chain takes the same width and "
    .. "height, reflowed flush. Windows standing alone "
    .. "keep their own size, and Lock Windows still "
    .. "blocks resizing entirely." },
  { "0.4.30", "Default Window Size joins the menus: "
    .. "pick it in a window's Menu to put that window "
    .. "back to the fresh-install size -- five rows "
    .. "tall at your bar height -- or in the minimap / "
    .. "Titan right-click menu to reset every window at "
    .. "once. Positions stay put; snapped windows "
    .. "reflow flush." },
  { "0.4.29", "Right-clicking the Titan Panel or "
    .. "minimap button puts the hover tooltip away "
    .. "first now, so the options menu opens in front "
    .. "of it instead of behind it." },
  { "0.4.28", "The Titan Panel text shows your role "
    .. "now -- IDATA: DPS, Tank or Healer, with Auto "
    .. "resolved for you -- instead of listing every "
    .. "window's mode, which turned messy at thirteen "
    .. "windows. The window list still lives in the "
    .. "tooltip, one hover away." },
  { "0.4.27", "The crossed swords in the RESET "
    .. "popup's banner stand a little bigger now, "
    .. "proud of the plate like IMOB's spyglass. "
    .. "Same warning underneath, unchanged." },
  { "0.4.26", "The crossed swords stand in the "
    .. "RESET popup's banner now, centrepiece of the "
    .. "plate the way IMOB's spyglass stands in its "
    .. "own. Same warning underneath, unchanged." },
  { "0.4.25", "The RESET confirm popup wears the "
    .. "family dress now -- house dark frame, banner "
    .. "and buttons, red RESET beside Cancel -- instead "
    .. "of the plain game popup. Same warning, same "
    .. "cost spelled out before anything wipes." },
  { "0.4.24", "Fail-safe RESET in Settings, top "
    .. "right: one button back to fresh-install "
    .. "defaults when windows or settings end up in a "
    .. "state you cannot untangle. It asks first, "
    .. "spelling out the cost: all windows close except "
    .. "one Damage window, every IDATA setting is lost, "
    .. "and all current meter data clears. No reload "
    .. "needed. This is not the meter Reset button -- "
    .. "that one only clears the numbers." },
  { "0.4.23", "Show All Windows brings auto-hidden "
    .. "windows back every time you click it -- it is "
    .. "never a toggle-off. It survives zoning, flights "
    .. "and roster noise; only toggling Show Meters or "
    .. "a real combat/group change ends it, and shown "
    .. "windows are clamped back on screen. Grabbing a "
    .. "locked window's heading no longer moves or hides "
    .. "anything." },
  { "0.4.22", "Duplicate Window seats the new window "
    .. "snapped beside your existing windows in a free "
    .. "spot -- below first, then right, above, left, "
    .. "cascading along the row when a side is taken -- "
    .. "instead of landing on top of the pile. It stays "
    .. "snapped to its neighbour, so dragging that one "
    .. "carries it. Screen centre only when no side is "
    .. "free. Windows already stacked stay where they "
    .. "are; drag them apart once." },
  { "0.4.21", "Bar height joins Appearance in Settings: "
    .. "step it from 12 to 24 (16 is the usual), for all "
    .. "windows or one window at a time like font size. "
    .. "Taller bars give big text breathing room and fit "
    .. "fewer rows in the same window -- drag it taller "
    .. "for more -- and class icons scale with the bars. "
    .. "Tick Test Display and judge it on sample rows." },
  { "0.4.20", "Meter window titles read \"1. DPS "
    .. "(Current)\" now -- window number, mode and "
    .. "session caption, dot form. Threat and Test "
    .. "titles match. " },
  { "0.4.19", "Meter window titles are trimmed: "
    .. "just the window number, mode and session -- "
    .. "\"1 \226\128\148 DPS (Current)\" -- no IDATA prefix "
    .. "taking up heading room. Panel, minimap and "
    .. "Titan names unchanged." },
  { "0.4.18", "The gold lock lives in the title heading "
    .. "now, just left of the Menu button -- same padlock, "
    .. "clear of your bars and numbers. Unlock and it "
    .. "goes away, resize grip back in the corner." },
  { "0.4.17", "The locked-window lock is the "
    .. "familiar gold padlock now, with nothing behind "
    .. "it -- just the lock in the corner, no dark "
    .. "square. Same size, easier on the eyes." },
  { "0.4.16", "The locked-window lock is big now -- "
    .. "no magnifying glass needed. It sits in the "
    .. "bottom-right corner at full size whenever "
    .. "windows are locked; unlock and the resize grip "
    .. "comes back." },
  { "0.4.15", "Test Display tick in Settings, under "
    .. "Appearance: one tick fills every window with "
    .. "sample rows -- names, class icons, values -- so "
    .. "font, background and bars can be judged without "
    .. "a fight. Auto-hidden windows show too. Untick it "
    .. "or close the panel and live data returns; "
    .. "nothing sample is ever saved." },
  { "0.4.14", "Auto-hidden windows can come back now: "
    .. "right click the minimap or Titan button and pick "
    .. "Show All Windows (or use the button in Settings). "
    .. "It brings back windows hidden by Hide When Solo "
    .. "or Hide Out of Combat without changing those "
    .. "ticks; the ticks take over again when combat or "
    .. "your group changes, or when you toggle Show "
    .. "Meters. A window you closed yourself stays closed." },
  { "0.4.13", "The window Menu minds the screen edges "
    .. "now: park a meter low and the menu opens upward "
    .. "instead of running off the bottom, and it stays "
    .. "inside the left and right edges too." },
  { "0.4.12", "Locked windows wear a little lock in "
    .. "the bottom-right corner where the resize grip "
    .. "sits, so locked reads at a glance. Unlock and "
    .. "the grip comes back." },
  { "0.4.11", "New Menu tick: Auto-Reset in Instance, "
    .. "on by default. The meters reset themselves once "
    .. "when you enter a dungeon or raid, same as the "
    .. "Reset button. Untick it and your choice sticks; "
    .. "a reload inside never wipes your run." },
  { "0.4.10", "The plate "
    .. "features (crossed swords, holder name, threat %) "
    .. "and class icons are switched back on once, the "
    .. "way they were always meant to start; untick any "
    .. "of them and your choice sticks." },
  { "0.4.9", "Healer is a role now. Auto detects a "
    .. "healer from your group role, and the Role button "
    .. "and Menu cycle Auto, Tank, Healer, DPS. For a "
    .. "healer aggro is bad, same as DPS: yellow swords "
    .. "mean insecure, red means it is on you." },
  { "0.4.8", "Right click leads with Show Meters now. "
    .. "Open the panel is gone from the minimap and Titan "
    .. "menus -- left click already opens the panel." },
  { "0.4.7", "Panel spacing fixed: the note under "
    .. "Appearance no longer overlaps the footer at the "
    .. "bottom of the Settings tab." },
  { "0.4.6", "Button clicks follow the family standard: "
    .. "left click on the minimap or Titan button opens "
    .. "the panel, right click opens Options with Show "
    .. "Meters and the frequent ticks. The panel title "
    .. "also fits inside the panel now, version and all." },
  { "0.4.5", "Fixed a crash clicking Crossed Swords "
    .. "Emblem (and the other plate ticks) in the Menu, "
    .. "which left the menu stuck open. The menu also "
    .. "closes on an outside click or Esc now. Crossed "
    .. "Swords Emblem is the warning swords over an "
    .. "enemy nameplate: untick to hide them." },
  { "0.4.4", "The crossed-swords button icon is "
    .. "smaller and centred, with the whole swords -- "
    .. "tips, hilts and grips -- inside the rim." },
  { "0.4.3", "The crossed-swords button icon is "
    .. "re-cut again so the whole swords -- blade tips, "
    .. "hilts and grips -- sit centred inside the round "
    .. "button with an even margin." },
  { "0.4.2", "Fixed a load error in the Titan button "
    .. "registration. The feed now registers safely and "
    .. "stays silent if no broker bar is present. The "
    .. "crossed-swords button icon is re-cut larger and "
    .. "round so it fills the minimap button centred." },
  { "0.4.1", "The minimap and Titan buttons wear our "
    .. "own crossed swords now -- silver blades, gold "
    .. "hilts on crimson, matching the plate emblem -- "
    .. "instead of a borrowed game shield." },
  { "0.4.0", "A big bundle. Size All Windows Like This "
    .. "joins Duplicate Window in the Menu, and a fresh "
    .. "window opens sized for a party of five. Include "
    .. "Pets is a Menu tick, off by default: pet rows leave "
    .. "Threat and any separate pet row leaves the meter -- "
    .. "note the game folds pet damage into the owner's row, "
    .. "and that part cannot be separated. Functional ticks "
    .. "live in the Menu now: Lock Windows, plate emblem, "
    .. "holder name and threat % switches, class icons, "
    .. "role, and per-window Hide Out of Combat and Hide "
    .. "When Solo. The warning emblem is crossed swords at "
    .. "the top centre of the plate, and pets wear neutral "
    .. "grey instead of a borrowed class colour. Appearance "
    .. "lives in Settings: font, size, background and bar "
    .. "texture, for all windows or one window at a time. "
    .. "Titan Panel and minimap buttons mirror each other "
    .. "with the same menu." },
  { "0.3.1", "One meter window to start now, and as many "
    .. "as you want: pick Duplicate Window in any window's "
    .. "Menu and a copy appears beside it, same mode and "
    .. "size -- set it to whatever you like, up to thirteen "
    .. "windows, one per mode. The X removes a window; the "
    .. "last window's X just hides it, and Settings ticks "
    .. "bring any window back. Windows you already placed "
    .. "stay exactly as they were." },
  { "0.3.0", "Renamed to Ideal Detailed Analysis & Threat "
    .. "Analyzer (IDATA) -- the old name already belonged to "
    .. "another addon. Same meter, plate read and warning "
    .. "icon underneath, and your window positions, modes "
    .. "and settings carry over. The command is /idata now." },
  { "0.2.9", "Feign Death no longer counts as a death. "
    .. "When a hunter in your group feigns, that entry is "
    .. "left out of the Deaths count; a real death still "
    .. "counts. Deaths already on the list from before "
    .. "cannot be unpicked -- from a Reset onward, the "
    .. "hunter's number is honest." },
  { "0.2.8", "Deaths counts per player in combat too now "
    .. "-- one row each with their count, most deaths on "
    .. "top, instead of a long list with every death on "
    .. "its own line. A brand-new death mid-fight may sit "
    .. "at the bottom for a moment, then joins its player." },
  { "0.2.7", "Deaths duplicate rows fixed for real: the "
    .. "stray zero rows under the real counts were leftover "
    .. "raw entries showing through, and they are gone. "
    .. "One row per player, counts as before." },
  { "0.2.6", "Deaths sits still in combat now. Mid-fight "
    .. "the game hides who is who, so the rows hold their "
    .. "order instead of jumping around; the per-player "
    .. "counts come back the moment combat ends. Interrupts "
    .. "and Dispels hold steady the same way." },
  { "0.2.5", "Deaths tidied: the stray duplicate zero rows "
    .. "under the real counts are gone, and each player's "
    .. "count is their number of deaths, counted straight. "
    .. "A hunter's Feign Death can still land in the game's "
    .. "death list, so a hunter may read high." },
  { "0.2.4", "Deaths counts deaths per player now -- one "
    .. "row each with their death count, most deaths on top "
    .. "-- instead of listing a name once for every death. "
    .. "Interrupts and Dispels get the same per-player "
    .. "counting." },
  { "0.2.3", "When a meter has more rows than the window "
    .. "is tall -- a full group plus pets -- roll the mouse "
    .. "wheel over the window to scroll them. A slim "
    .. "scrollbar shows at the right edge only while rows "
    .. "are hidden below; when everything fits, it stays "
    .. "out of sight." },
  { "0.2.2", "Each meter window has a Reset button in its "
    .. "title strip now, beside Menu. One click clears all "
    .. "the meter data -- current fight and overall, both "
    .. "windows -- ready for the next pull. Threat keeps "
    .. "reading live, same as before." },
  { "0.2.1", "Snapping is less finicky and works from all "
    .. "four sides now -- left and right as well as top and "
    .. "bottom. Drop a window near the other one and it "
    .. "catches and lines up flush; drag it well away and it "
    .. "detaches, same as before." },
  { "0.2.0", "The meter windows wear the peer shape now: one "
    .. "compact title strip with a small Menu button -- mode and "
    .. "session live in that menu, ticked -- and the bars sit "
    .. "right under it, no big button row and no tall empty box. "
    .. "Drag the title strip to move a window; drag it against "
    .. "the other window and they snap together, drag the "
    .. "snapped one away to detach. Your placed windows shrink "
    .. "to the compact size, everything else stays where it was." },
  { "0.1.9", "The meter windows dress like the peer meters "
    .. "now: the border, title and resize grip stay visible "
    .. "even with a fully transparent background -- the opacity "
    .. "slider only fades the body. Drag the bottom-right grip "
    .. "to resize. Drag one window against the other and they "
    .. "snap together and move as a pair; drag the snapped one "
    .. "away to detach. Windows clamp to the screen and land "
    .. "as you left them after a reload." },
  { "0.1.8", "Fixed: the threat % and holder name beside each "
    .. "nameplate clear the level box now instead of hiding "
    .. "under it, with outlined text. The Threat window title "
    .. "names your target, like the peer meters." },
  { "0.1.7", "Fixed: DPS and HPS are steady now, like the "
    .. "peer meters. They read the Damage and Healing "
    .. "sessions and show the per-second column, instead of "
    .. "the erratic per-second session Blizzard offers." },
  { "0.1.6", "Meter rows rebuilt on the peer structure: "
    .. "rank and name on the left, value in its own right "
    .. "column, outlined text. Numbers are short and rounded "
    .. "now -- 74/s, not a string of decimals." },
  { "0.1.5", "Fixed: DPS and HPS now show true per-second "
    .. "values instead of the fight total, and the meter text "
    .. "is bigger and readable -- your own row wears your class "
    .. "colour with a gold name and edge instead of a gold bar "
    .. "under gold text." },
  { "0.1.4", "Fixed: the meter windows now remember their "
    .. "position, size and settings between logins." },
  { "0.1.3", "Two meter windows now, side by side: Damage in "
    .. "one, Threat in the other, each with its own Mode menu, "
    .. "session, position and size. Drag the bottom-right corner "
    .. "to resize; taller windows show more rows. The meter "
    .. "background is transparent by default — bring it back with "
    .. "the Meter background opacity slider in Settings. Close "
    .. "either window with its X and tick it back on in Settings; "
    .. "/idata meter and the minimap shield toggle both." },
  { "0.1.2", "The meter grew options. Pick from the Mode menu "
    .. "on the meter window: Damage, DPS, Threat, Healing, HPS, "
    .. "Absorbs, Interrupts, Dispels, Damage Taken, Avoidable "
    .. "Damage Taken, Deaths and Enemy Damage Taken. Current "
    .. "and Overall still switch the fight session. Your mode "
    .. "is remembered between logins." },
  { "0.1.1", "Family panel dress added. Same proof of "
    .. "concept underneath: meter, plate read, warning icon." },
  { "0.1.0", "Proof of concept. One meter window with Damage and "
    .. "Threat modes, threat % and who the mob is attacking beside "
    .. "every enemy nameplate, and a warning icon above the mob. "
    .. "Defaults just work: everything on, role detected for you. "
    .. "100% on a plate means aggro switches; while you tank, your "
    .. "own plate reads 100%. Holder names show grey in dungeons — "
    .. "the game hides their class colour there." },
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
    f:SetScript("OnDragStart",
      function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",
      function(self) self:StopMovingOrSizing() end)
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
  if roleBtn then
    roleBtn:SetText("Role: " .. D.DB().roleOverride)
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
  panel:SetSize(560, 794)
  panel:SetPoint("CENTER")
  panel:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
  })
  panel:SetMovable(true)
  panel:EnableMouse(true)
  panel:RegisterForDrag("LeftButton")
  panel:SetClampedToScreen(true)
  panel:SetScript("OnDragStart", function(self) self:StartMoving() end)
  panel:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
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
  local okFont = title:SetFont("Interface\\AddOns\\"
    .. D.ADDON_FOLDER .. "\\CinzelBold.ttf", size, "")
  if not okFont then
    title:SetFontObject("GameFontNormalLarge")
  else
    while size > 12 and title:GetStringWidth() > 500 do
      size = size - 1
      title:SetFont("Interface\\AddOns\\" .. D.ADDON_FOLDER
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

  SectionHead(settings, "GENERAL", -6)
  minimapCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  minimapCheck:SetPoint("TOPLEFT", settings, "TOPLEFT", 24, -30)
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
    24, -54)
  local arLabel = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  arLabel:SetPoint("LEFT", autoResetCheck, "RIGHT", 4, 0)
  arLabel:SetText("Auto-Reset in Instance")
  arLabel:SetTextColor(0.92, 0.90, 0.84)
  autoResetCheck:SetScript("OnClick", function(self)
    D.SetAutoResetInstance(
      self:GetChecked() and true or false)
  end)
  -- Fail-safe RESET (0.4.24, Thaxtin): top right, clear
  -- of every routine control, red label so it never
  -- reads as one. Confirm popup before anything wipes.
  local resetBtn = HouseButton(settings, "RESET", 144, 24)
  resetBtn:SetPoint("TOPLEFT", settings, "TOPLEFT",
    384, -30)
  resetBtn.label:SetTextColor(1, 0.38, 0.32)
  resetBtn:SetScript("OnClick", ConfirmFactoryReset)
  local resetHelp = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormalSmall")
  resetHelp:SetPoint("TOPLEFT", settings, "TOPLEFT",
    384, -58)
  resetHelp:SetWidth(144)
  resetHelp:SetJustifyH("CENTER")
  resetHelp:SetTextColor(0.70, 0.64, 0.55)
  resetHelp:SetText("Fail-safe factory reset")

  SectionHead(settings, "ROLE", -84)
  roleBtn = HouseButton(settings, "", 160, 24)
  roleBtn:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -108)
  roleBtn:SetScript("OnClick", function()
    D.DB().roleOverride =
      D.NextRoleOverride(D.DB().roleOverride)
    D.RefreshPanel()
    if D.RefreshPlates then D.RefreshPlates() end
    if D.RefreshBroker then D.RefreshBroker() end
  end)
  local roleHelp = settings:CreateFontString(nil, "OVERLAY",
    "GameFontNormal")
  roleHelp:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -140)
  roleHelp:SetWidth(484)
  roleHelp:SetJustifyH("LEFT")
  roleHelp:SetTextColor(0.92, 0.90, 0.84)
  roleHelp:SetText("Auto detects tank, healer or damage dealer "
    .. "from your group role, stance and form. Pick Tank, "
    .. "Healer or DPS to force it. Healers warn like DPS: "
    .. "aggro is bad.")

  SectionHead(settings, "METER", -178)
  -- One tick per window, up to thirteen in four columns: the
  -- John Proof way back for a hidden window. Mode named so
  -- the ticks read true; unused ticks hide (RefreshPanel).
  for i = 1, D.MAX_WINDOWS do
    local col = (i - 1) % 4
    local row = math.floor((i - 1) / 4)
    local check = CreateFrame("CheckButton", nil, settings,
      "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", settings, "TOPLEFT",
      24 + col * 126, -196 - row * 20)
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
  opacityLabel:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -272)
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
  opacitySlider:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -292)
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
    384, -284)
  showAllBtn:SetScript("OnClick", function()
    if D.ShowAllWindows then D.ShowAllWindows() end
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
  opacityHelp:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -312)
  opacityHelp:SetWidth(484)
  opacityHelp:SetJustifyH("LEFT")
  opacityHelp:SetTextColor(0.70, 0.64, 0.55)
  opacityHelp:SetText("0% is fully transparent. Functional "
    .. "ticks live in each window's Menu; appearance below.")
  SectionHead(settings, "APPEARANCE", -340)
  scopeBtn = HouseButton(settings, "", 280, 24)
  scopeBtn:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -364)
  scopeBtn:SetScript("OnClick", function(self)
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
        info.text = label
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
    336, -360)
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
  fontBtn = CycleBtn(-396, nil, D.FONTS, "font")
  bgBtn = CycleBtn(-426, nil, D.BACKGROUNDS, "background")
  barBtn = CycleBtn(-456, nil, D.BAR_TEXTURES, "barTexture")
  local sizeLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  sizeLabel:SetPoint("TOPLEFT", settings, "TOPLEFT",
    268, -396)
  sizeLabel:SetText("Font size")
  sizeLabel:SetTextColor(0.92, 0.90, 0.84)
  local minus = HouseButton(settings, "-", 28, 24)
  minus:SetPoint("TOPLEFT", settings, "TOPLEFT", 268, -416)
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
    268, -444)
  barHeightLabel:SetText("Bar height")
  barHeightLabel:SetTextColor(0.92, 0.90, 0.84)
  local barMinus = HouseButton(settings, "-", 28, 24)
  barMinus:SetPoint("TOPLEFT", settings, "TOPLEFT",
    268, -464)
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
  local appHelp = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormalSmall")
  appHelp:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -496)
  appHelp:SetWidth(484)
  appHelp:SetJustifyH("LEFT")
  appHelp:SetTextColor(0.70, 0.64, 0.55)
  appHelp:SetText("A window's own choice wins over All "
    .. "Windows. Choosing All Windows and changing a "
    .. "setting applies it everywhere and clears the "
    .. "per-window choices for that setting.")
  -- Warning Sounds (0.4.38; Settings only 0.4.50,
  -- Thaxtin 06:34 EST): enable tick and each colour's
  -- dropdown + Preview together here -- a one-and-done
  -- set, out of the window Menu. Choosing or previewing
  -- never enables by itself; the tick does.
  SectionHead(settings, "WARNING SOUNDS", -540)
  warnCheck = CreateFrame("CheckButton", nil, settings,
    "UICheckButtonTemplate")
  warnCheck:SetPoint("TOPLEFT", settings, "TOPLEFT",
    360, -534)
  local warnLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  warnLabel:SetPoint("LEFT", warnCheck, "RIGHT", 4, 0)
  warnLabel:SetText("Warning Sounds")
  warnLabel:SetTextColor(0.92, 0.90, 0.84)
  warnCheck:SetScript("OnClick", function(self)
    D.DB().warningSounds =
      self:GetChecked() and true or false
  end)
  local function SoundBtn(y, label, field)
    local btn = HouseButton(settings, "", 220, 24)
    btn:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, y)
    btn:SetScript("OnClick", function(self)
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
          info.text = def.label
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
  warnYellowBtn = SoundBtn(-564, "Yellow",
    "warningSoundYellow")
  warnRedBtn = SoundBtn(-594, "Red", "warningSoundRed")
  -- Sound delay stepper (0.4.54, Thaxtin 07:13 EST):
  -- shared quiet period in seconds, default 5, 0-15,
  -- in the clear space right of the Preview buttons so
  -- the section (and panel height) does not grow.
  local warnDelayLabel = settings:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  warnDelayLabel:SetPoint("TOPLEFT", settings, "TOPLEFT",
    366, -564)
  warnDelayLabel:SetText("Sound delay")
  warnDelayLabel:SetTextColor(0.92, 0.90, 0.84)
  local warnDelayMinus = HouseButton(settings, "-", 28, 24)
  warnDelayMinus:SetPoint("TOPLEFT", settings, "TOPLEFT",
    366, -588)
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
  warnHelp:SetPoint("TOPLEFT", settings, "TOPLEFT", 28, -626)
  warnHelp:SetWidth(484)
  warnHelp:SetJustifyH("LEFT")
  warnHelp:SetTextColor(0.70, 0.64, 0.55)
  warnHelp:SetText("Off by default. Tick Warning Sounds "
    .. "above: yellow as you close on the tank, red "
    .. "once a mob is on you (tank: yellow losing it, "
    .. "red lost). Sound delay quiets both bells.")

  -- What's New (SOP section 11): version landmark gold, body
  -- cream, last five. Pre-publish POC: entries ride until the
  -- publish trim (flagged in BUILD-NOTES).
  local wn = TextPage(panel)
  pages.whatsnew = wn
  do
    local parts = {}
    for i, entry in ipairs(WHATS_NEW) do
      if i > 5 then break end
      parts[#parts + 1] = "|cffffd200" .. entry[1] .. "|r  "
        .. entry[2]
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

  -- About (SOP section 9 shape, unpublished form): heading,
  -- settled one-liner directly under the title, author, open
  -- line, licence, family list (published only, canonical
  -- lines from the SOP), What's New pointer. No own
  -- CurseForge pointer (joins at publish).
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
    local function CopyBlock(address)
      local eb = CreateFrame("EditBox", nil, child)
      eb:SetPoint("TOPLEFT", 0, -y)
      eb:SetSize(484, 16)
      eb:SetFontObject("GameFontNormal")
      eb:SetTextColor(1, 0.87, 0.60)
      eb:SetAutoFocus(false)
      eb:SetText(address)
      eb:SetCursorPosition(0)
      eb:SetScript("OnEditFocusGained", function(self)
        self:HighlightText()
      end)
      eb:SetScript("OnEditFocusLost", function(self)
        self:SetText(address)
      end)
      eb:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
      end)
      y = y + 16 + 14
      return eb
    end
    Block("|cffffd200" .. D.FULL_NAME .. " (IDATA) v"
      .. D.VERSION .. "|r", "GameFontNormalLarge")
    Block(D.HOOK)
    Block("Thaxtin, author of the Ideal addons")
    Block("Open with /idata, the minimap swords button, "
      .. "or the Titan Panel readout.")
    Block("Role Auto detects tank, healer or damage dealer. "
      .. "Tank swords invert; healer and DPS swords warn "
      .. "yellow when insecure and red when aggro is yours.")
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
function D.OpenSettings()
  if not panel then BuildPanel() end
  D.RefreshPanel()
  panel:Show()
  ShowPage("settings")
end

function D.TogglePanel()
  if not panel then BuildPanel() end
  if panel:IsShown() then
    panel:Hide()
  else
    D.RefreshPanel()
    panel:Show()
    ShowPage("settings")
  end
end
