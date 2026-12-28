# Ideal Detailed Analysis & Threat Analyzer (IDATA)



**Details! We don't need no stinking details!**

Lightweight, designed specifically for World of Warcraft Forever — not a port of a retail addon, no libraries and no dependencies. It works out of the box on sensible defaults: install it and one meter window is already working, your role is detected for you, and every enemy nameplate carries your threat % and who the mob is attacking. And for dabblers, windows, appearance, plate warnings and warning sounds are all customisable.

## Description

### What it does

IDATA answers the two questions that matter in a pull: how are we doing, and is that mob about to eat me? One light meter window to start — duplicate it for as many as you want — plus threat on every enemy nameplate, not just your target. The heavy meters can keep their details.

### Features

- **Thirteen window modes** — Damage, DPS, Threat, Healing, HPS, Absorbs, Interrupts, Dispels, Damage Taken, Avoidable Damage Taken, Deaths, Enemy Damage Taken, and Loot Rolls. Current fight or Overall, per window.
- **As many windows as modes** — start with one, Duplicate Window in any window's Menu for up to thirteen. Each window keeps its own mode, session, position, size and visibility. Windows snap together on any side, move as a pair, and resize together while connected.
- **Threat on every nameplate** — your threat % beside every enemy plate, with the name of who the mob is attacking under it. 100% means aggro switches; while you tank, your own plate reads 100%.
- **Crossed swords warning** — above the plate, clear of the debuff dots. **Tank colours mean the opposite of DPS/healer colours**, because a tank wants the mob and everyone else does not:

  | Your role | No swords | Green | Yellow | Red | Blue / ? |
  |---|---|---|---|---|---|
  | DPS or healer | Safe, low threat | — | Closing on the tank | The mob is on you | — |
  | Tank | Not on its threat table | You are holding it | You are losing it | You have lost it | Blue: another tank or pet holds it. ?: the game seals the answer on this boss |

  **Role: Auto** checks your assigned group role first. With no assigned role — solo, for example — Defensive Stance, Bear Form and Dire Bear Form read as Tank; Cat Form and other forms/stances read as DPS. So a solo bear at 100% threat correctly gets **green** swords: the mob is exactly where a tank wants it. A solo cat at 100% gets **red**. You can force Tank, Healer or DPS at the top of any window's Menu or in Settings.
- **Warning bells, if you want them** — off by default. Tick Warning Sounds in Settings and yellow rings an Auction Bell, red rings an Alarm Bell, once per rise for the whole pull — never a spam chorus. Both colours can pick from the same 24 live-verified Forever bells, with preview on pick, and the quiet delay between repeats sits in the same place.
- **Deaths counted honestly** — one row per player with their death count, in combat too, most deaths on top. A hunter's Feign Death is not counted as a death.
- **Loot Rolls log** — this session's group loot, newest first: the item, who picked Need, Greed or Pass, what they rolled, and who won. Your rows in gold, the winner marked.
- **Windows that behave** — drag the title strip to move, drag the corner grip to resize, roll the mouse wheel to scroll rows that overflow. Hide a window out of combat or while solo, lock them all in place, size them all alike, or put any window back to the default size from its Menu.
- **Appearance without a project** — font, size, background, bar texture and bar height in Settings, applied to all windows or one window at a time, with a Test Display tick that fills every window with sample rows so you can judge the look without a fight.
- **Reset that means it** — the Reset button on any window clears the meter data; Auto-Reset in Instance (on by default) does it for you once when you enter a dungeon or raid. A separate fail-safe RESET in Settings returns every IDATA setting to fresh-install defaults, after spelling out the cost.
- **Buttons where you expect them** — minimap swords button and, if you run Titan Panel, a Titan readout showing your role. Left click opens the panel, right click opens Options with Show Meters and the frequent ticks. Titan is never required.

### How it works

Everything starts switched on except two things: Include Pets is off (tick it at the bottom of the Menu Modes section, or in Settings, if you want pet rows), and Warning Sounds are off. One window to start, sized for a party of five. Nothing needs configuring before your first pull.

Commands: `/idata` opens the panel; `/idata meter` shows or hides the windows; `/idata pets` toggles Include Pets; `/idata lock` locks or unlocks the windows; `/idata role auto|tank|healer|dps` sets the warning role; `/idata help` lists the commands.

Honest limits, in plain words — these are client rules, not bugs. In dungeons and raids the game seals class colours, so the holder name beside the threat % shows grey there instead of class-coloured; the name and the % still tell the truth, only the colour is sealed. Pet damage and healing the game folds into the owner's meter row cannot be separated back out; Include Pets controls the rows that can be identified as pets. Deaths already counted before a Reset cannot be unpicked — Feign Death filtering is honest from a Reset onward. When the game seals your exact threat band on a boss, the swords still read yellow and red for damage dealers and healers; a tank may see a "?" while the game refuses to say, rather than a guess dressed as a warning. The Loot Rolls log is this session only; Reset clears it with the meters.

Unzip into your WoW Forever `Interface/AddOns/` folder so the `IdealDetailedAnalysisThreatAnalyzer` folder sits in AddOns, and enable Ideal Detailed Analysis & Threat Analyzer on the character screen. If you install with an addon manager, make sure you take the **Forever** file for game version **1.60.1**.

## The Ideal Family

Other Ideal addons by Thaxtin — https://www.curseforge.com/members/IdealThaxtin

- **Ideal Reminder System (IRS)** — Buff, weapon-enchant and item reminders for WoW Forever. Auto class presets, party Soulstone tracking, and click-to-add custom reminders — no IDs to type.
- **Ideal Dungeon Level Explorer (IDLE)** — dungeon timing at a glance: the level you can pick up ALL of a dungeon's quests, and the level you can realistically complete them all. Opens from its minimap button (the Dungeon Finder eye).
- **Ideal Monster Observation Bank (IMOB)** — Quietly learns the truth about WoW Forever mobs — what they cast, what they drop, and whether they run — from real fights, and banks it for your tooltips.
- **Ideal Talent Comparison Helper (ITCH)** — Shows you, in plain English, exactly what a talent or Legacy build does — every effect, with real numbers — and compares two builds side by side so you can see what you would gain and what you would lose.
- **Ideal Gold Overview, Live Display (IGOLD)** — Goblin-grade accounting. Today's net, yesterday, this week and this month, every character's balance and the all-characters total.
- **Ideal One-Click Purveyor, Evaluator & Net (IOPEN)** — Shows whether the profession items in your bags are worth more disenchanted or sold — labelled prices on every bag tooltip, and one click to process them.


## Bug Report Template

Comments are on and read — questions and reports are welcome here. (On Wago there are no comments; please use CurseForge Comments.)

Reporting a problem? Copy this and fill it in — and post it in CurseForge Comments:
Version:
What happened:
What you expected instead:
Screenshot or error text, if you have it:
Class & level:
Window mode and role: (for example DPS window, role auto)
