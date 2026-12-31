-- Ideal Detailed Analysis & Threat Analyzer (IDATA) broker
-- surfaces (0.4.0, Family Panel SOP sections 15-17, 19;
-- ITCH shipped mechanism adopted, no code copied):
-- LibDataBroker feed for Titan Panel and other broker bars,
-- one shared tooltip composer and one shared right-click
-- menu model for minimap + Titan. Left click toggles the
-- panel on both (family SOP); right click opens the mirror
-- menu (Show Meters, Show All Windows, frequent ticks
-- incl. Warning Sounds + Only while grouped; no
-- open-panel entry). Minimap hide tick lives in
-- Settings only, never in either menu.

local D = IDATA
local NAME = D.FULL_NAME
local feedObject = nil

-- Shared tooltip lines: header, live facts, click lines.
-- Embedded colours so every host renders identically.
function D.BrokerTooltipLines(clickLines)
  local modes = {}
  for i = 1, D.MeterWindowCount() do
    modes[#modes + 1] = D.ModeLabel(D.MeterWindowMode(i))
  end
  -- Tooltip dress (screenshot wave 2026-12-30, IGROW
  -- correct base): gold acronym+version header, white
  -- info block, blank separator, click lines in family
  -- click grey. Copied: IMOB Bar.lua hover tooltip
  -- (gold header 1,0.82,0, " " separator, TipClick
  -- |cffb3b3b3) / IDLE minimap tooltip same dress.
  local lines = {
    "|cffffd100IDATA " .. D.VERSION .. "|r",
    "Windows: " .. table.concat(modes, ", "),
    "Role: " .. D.RoleLabel(D.PlayerRole
      and D.PlayerRole() or D.DB().roleOverride)
      .. " (" .. D.DB().roleOverride .. ")"
      .. "  Pets: " .. (D.DB().includePets and "shown"
        or "hidden"),
    " ",
  }
  for _, line in ipairs(clickLines or {}) do
    lines[#lines + 1] = "|cffb3b3b3" .. line .. "|r"
  end
  return lines
end

-- Hover-away rule (AGENTS.md, Jason 2026-12-14; IMOB/
-- ITCH/IMAGE/ITIME shipped shape): a right-click closes
-- BOTH hover tooltips the moment it lands, before either
-- menu opens. Titan's hover is TitanPanelTooltip, not
-- GameTooltip -- hiding only the latter (pre-0.4.29)
-- left the menu opening behind the tooltip live.
function D.HideHoverTooltips()
  -- Stay-hover watcher stands down until next OnEnter,
  -- so the menu never opens behind a resurrected tip.
  D._tooltipSuppressed = true
  for _, name in ipairs({ "TitanPanelTooltip",
      "GameTooltip" }) do
    local tip = _G[name]
    if tip and type(tip.Hide) == "function" then
      pcall(tip.Hide, tip)
    end
  end
end

local function MenuAction(entry)
  if entry.kind == "meters" then
    if D.ToggleMeter then D.ToggleMeter() end
  elseif entry.kind == "showAll" then
    if D.ShowAllWindows then D.ShowAllWindows() end
  elseif entry.kind == "includePets" then
    D.SetIncludePets(not D.DB().includePets)
  elseif entry.kind == "lock" then
    D.SetLocked(not D.DB().locked)
  elseif entry.kind == "warningSounds" then
    D.SetWarningSounds(not D.DB().warningSounds)
  elseif entry.kind == "warningSoundsGroupedOnly" then
    D.SetWarningSoundsGroupedOnly(
      D.DB().warningSoundsGroupedOnly == false)
  elseif entry.kind == "showBar" then
    D.FlipBarShow()
  elseif entry.kind == "barSnap" then
    D.SetBarSnap(D.DB().barSnap == false)
  elseif entry.kind == "barLock" then
    D.SetBarLocked(D.DB().barLocked ~= true)
  elseif entry.kind == "barShowIcon"
    or entry.kind == "barShowLabel"
    or entry.kind == "barShowColored" then
    D.SetBarDisplay(entry.kind,
      D.DB()[entry.kind] == false)
  elseif entry.kind == "hideBar" then
    D.SetShowBar(false)
  elseif entry.kind == "defaultSize" then
    if D.DefaultAllMeterWindowSizes then
      D.DefaultAllMeterWindowSizes()
    end
  elseif entry.kind == "window" then
    D.SetMeterWindowShown(entry.index,
      not D.MeterWindowShown(entry.index))
  end
end
D.BrokerMenuAction = MenuAction

local function MenuModel(forTitan)
  local anyShown = false
  for _, win in ipairs(D.DB().windows) do
    if win.shown ~= false then anyShown = true end
  end
  return D.BrokerMenuModel(D.DB().windows,
    { includePets = D.DB().includePets,
      locked = D.DB().locked,
      warningSounds = D.DB().warningSounds,
      warningSoundsGroupedOnly =
        D.DB().warningSoundsGroupedOnly,
      showBar = D.DB().showBar,
      barSnap = D.DB().barSnap,
      barLocked = D.DB().barLocked,
      barShowIcon = D.DB().barShowIcon,
      barShowLabel = D.DB().barShowLabel,
      barShowColored = D.DB().barShowColored,
      metersShown = anyShown,
      showAllOverride = D.ShowAllOverrideActive
        and D.ShowAllOverrideActive() or false,
      forTitan = forTitan == true })
end

-- Minimap + bar dropdown (SOP 28): identical list/
-- order to Titan -- gold full-name title, same
-- entries incl. Show bar + Snap, then the display
-- block; Titan-only center/right placement never
-- appears. One model, so the three cannot drift.
local dropdown = nil
-- Menu timeout (IGROW correct base, HQ 2026-12-30):
-- the menu stays while the mouse is over it or its
-- anchor -- no timeout, no fade -- and closes once
-- the mouse is gone from both. Copied: IGROW UI.lua
-- ShowFamilyMenu OnUpdate mouse-gone close (over
-- menu == false and over anchor == false ->
-- HideFamilyMenu), restated over Blizzard dropdown
-- lists; multi-level watcher + per-list dress copied
-- from IMOB IdealMonsterObservationBank.lua
-- WatchMenu/DressMenuBackdrop (submenu lists count
-- as the menu, re-dressed each tick). Every dropdown
-- route runs this watcher -- minimap/bar via
-- ToggleBrokerMenu, Titan via its toggle route, and
-- the panel scope/sound dropdowns via the exported
-- D.WatchDropDownMenu -- a route without it rides
-- Blizzard's own fade/timeout (the Titan + panel
-- menus timing out live, 2026-12-30).
local menuWatcher, menuAnchor = nil, nil
local DressMenuBackdrop
-- Blizzard counting stop (copied IMOB
-- IdealMonsterObservationBank.lua:3658-3668): stock
-- list OnLeave starts showTimer; watcher alone closes.
local function StopMenuCounting(list)
  if type(_G.UIDropDownMenu_StopCounting) == "function" then
    pcall(_G.UIDropDownMenu_StopCounting, list)
  end
  list.isCounting = nil
  list.showTimer = nil
end
local function MouseOver(frame)
  if not frame or type(frame.IsMouseOver) ~= "function" then
    return nil
  end
  local ok, over = pcall(frame.IsMouseOver, frame)
  if ok and D.Readable(over)
      and type(over) == "boolean" then
    return over
  end
  return nil
end
local function WatchMenu(anchor)
  menuAnchor = anchor
  D._menuOpen = true
  for level = 1, 3 do
    local list = _G["DropDownList" .. level]
    if list and list.IsShown and list:IsShown() then
      StopMenuCounting(list)
    end
  end
  if not menuWatcher then
    menuWatcher = CreateFrame("Frame")
    local acc = 0
    menuWatcher:SetScript("OnUpdate", function(self, elapsed)
      acc = acc + (elapsed or 0)
      if acc < 0.1 then return end
      acc = 0
      local anyShown, anyOver = false, false
      for level = 1, 3 do
        local list = _G["DropDownList" .. level]
        if list and list.IsShown and list:IsShown() then
          anyShown = true
          StopMenuCounting(list)
          -- Unreadable counts as over: fail open, the
          -- menu never times out under the cursor.
          if MouseOver(list) ~= false then
            anyOver = true
          end
          if list.SetAlpha then list:SetAlpha(1) end
        end
      end
      if not anyShown then
        self:Hide()
        D._menuOpen = false
        D._tooltipSuppressed = false
        return
      end
      DressMenuBackdrop()
      if not anyOver
          and MouseOver(menuAnchor) == false then
        self:Hide()
        D._menuOpen = false
        D._tooltipSuppressed = false
        if type(_G.CloseDropDownMenus) == "function" then
          pcall(_G.CloseDropDownMenus)
        elseif type(_G.HideDropDownMenu) == "function" then
          pcall(_G.HideDropDownMenu, 1)
        end
      end
    end)
  end
  menuWatcher:Show()
end
D.WatchDropDownMenu = WatchMenu
DressMenuBackdrop = function()
  for level = 1, 3 do
    local list = _G["DropDownList" .. level]
    local bg = list and list.MenuBackdrop
    if bg and bg.SetBackdropColor then
      if not list._idataBackdropOrig then
        list._idataBackdropOrig = { bg:GetBackdropColor() }
        list:HookScript("OnHide", function(self)
          local o = self._idataBackdropOrig
          if o and bg.SetBackdropColor then
            bg:SetBackdropColor(o[1], o[2], o[3], o[4])
          end
        end)
      end
      bg:SetBackdropColor(0.04, 0.04, 0.04, 0.97)
    end
  end
end
D.DressDropDownMenu = DressMenuBackdrop
function D.ToggleBrokerMenu(anchor)
  D.HideHoverTooltips()
  if not dropdown then
    dropdown = CreateFrame("Frame", "IDATABrokerMenu",
      UIParent, "UIDropDownMenuTemplate")
  end
  UIDropDownMenu_Initialize(dropdown, function(_, level)
    if level ~= 1 then return end
    for _, entry in ipairs(MenuModel()) do
      local info = UIDropDownMenu_CreateInfo()
      -- Family cream entries, gold title (Copied: IECHO
      -- Titan.lua ToggleMenu cream wrap; title stays
      -- plain so isTitle yellows it).
      info.text = (entry.kind == "title"
          or entry.kind == "separator")
        and entry.label
        or "|cffebe6d6" .. entry.label .. "|r"
      info.checked = entry.selected
      -- Title row: disabled, yellow (LibUIDropDownMenu
      -- isTitle shape), mirroring Titan AddTitle.
      info.isTitle = entry.kind == "title" or nil
      info.disabled = entry.kind == "separator"
        or nil
      info.notCheckable = entry.kind == "title"
        or entry.kind == "separator"
        or entry.kind == "hideBar"
        or entry.kind == "meters"
        or entry.kind == "showAll"
        or entry.kind == "defaultSize"
      info.isNotRadio = true -- SOP default tick lines;
      -- boxed rows are IGROW's exception only.
      -- Tick rows stay open (Blizzard flips the check
      -- itself on a keepShown click); action rows close
      -- the menu. keepShown on Show Meters / Hide /
      -- Default Window Size left a stale menu standing
      -- over the effect and read as dead items (menu
      -- audit 2026-12-30; Copied: IMOB AddMenuEntries /
      -- ITIME addMenuEntries action rows carry no
      -- keepShownOnClick).
      info.keepShownOnClick = not info.notCheckable
        or nil
      local e = entry
      info.func = function() MenuAction(e) end
      UIDropDownMenu_AddButton(info, level)
    end
  end, "MENU")
  ToggleDropDownMenu(1, nil, dropdown, anchor, 0, 0)
  DressMenuBackdrop()
  WatchMenu(anchor)
end

-- Titan menu prepare: gold full-name title, own entries,
-- then AddControlVars last so Titan's standard block
-- (Show Icon/Label/Text, right side, Hide) survives.
local function PrepareTitanMenu()
  D.HideHoverTooltips()
  local addTitle = _G.TitanPanelRightClickMenu_AddTitle
  local addButton = _G.TitanPanelRightClickMenu_AddButton
  if type(addTitle) == "function" then
    pcall(addTitle, NAME)
  end
  for _, entry in ipairs(MenuModel(true)) do
    local e = entry
    if type(addButton) == "function" then
      local notCheckable = entry.kind == "meters"
        or entry.kind == "showAll"
        or entry.kind == "defaultSize"
      pcall(addButton, {
        text = "|cffebe6d6" .. entry.label .. "|r",
        checked = entry.selected,
        notCheckable = notCheckable,
        isNotRadio = true,
        -- Same split as the dropdown route: ticks stay
        -- open, actions close (menu audit 2026-12-30).
        keepShownOnClick = not notCheckable or nil,
        func = function() MenuAction(e) end,
      })
    end
  end
  local addControl = _G.TitanPanelRightClickMenu_AddControlVars
  if type(addControl) == "function" then
    pcall(addControl, NAME)
  end
end

local function EnsureIdealCategory()
  local cats = _G.TITAN_PANEL_BUTTONS_PLUGIN_CATEGORY
  if type(cats) == "table" then
    local found = false
    for _, c in ipairs(cats) do
      if c == "Ideal" then found = true end
    end
    if not found then cats[#cats + 1] = "Ideal" end
  end
end

-- Titan registry patch: full name in plugin list, prepare
-- function for the right-click menu (TitanLDB builds the
-- registry without either).
local function FixTitanRegistry()
  local frame = _G["TitanPanel" .. NAME .. "Button"]
  local registry = frame and frame.registry
  if type(registry) == "table" then
    registry.menuText = NAME
    registry.menuText_NC = NAME
    registry.menuTextFunction = PrepareTitanMenu
    -- What-show ticks on every right-click menu (HQ
    -- clear 2026-12-30): TitanLDB registers LDB objects
    -- with ShowColoredText control OFF, so
    -- AddControlVars omitted Show Colored Text from
    -- the Titan menu while minimap/bar carried it --
    -- the three menus did not read the same. Turn the
    -- three what-show controls on; the player's saved
    -- choices themselves are Titan's, untouched.
    -- Copied: ITIME Titan.lua TitanEnteringWorld
    -- controlVariables lines (IGOLD shape).
    if type(registry.controlVariables) ~= "table" then
      registry.controlVariables = {}
    end
    registry.controlVariables.ShowIcon = true
    registry.controlVariables.ShowLabelText = true
    registry.controlVariables.ShowColoredText = true
  end
end

-- Bar text is the resolved role (Auto resolved through
-- the same ladder the emblem uses); the thirteen-window
-- mode list stays in the tooltip where it fits.
local function BarText()
  local role = D.PlayerRole and D.PlayerRole()
    or D.DB().roleOverride
  local s=D.BrokerBarText(role)
  return s
end

-- SOP section 27 red T badge on the Titan button, test
-- builds only. Copied: IdealReminderSystem/Titan.lua:300
-- badge shape, adapted to the TitanLDB frame.
local titanBadgeDone = false
local function TitanTestBadge()
  if titanBadgeDone then return end
  if not (D.IsTestBuild and D.IsTestBuild()) then return end
  local frame = _G["TitanPanel" .. NAME .. "Button"]
  if not frame or not frame.CreateFontString then return end
  local badge = frame:CreateFontString(nil, "OVERLAY",
    "GameFontNormalLarge")
  badge:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, -2)
  badge:SetText("|cffff0000T|r")
  titanBadgeDone = true
end

function D.RefreshBroker()
  if feedObject then
    feedObject.label = D.BROKER_LABEL
    feedObject.text = BarText()
  end
  FixTitanRegistry()
  TitanTestBadge()
  if D.RefreshBar then D.RefreshBar() end
end

function D.InitBroker()
  if feedObject then D.RefreshBroker() return end
  local libStub = _G.LibStub
  if type(libStub) ~= "function"
    and type(libStub) ~= "table" then return end
  local ok, ldb = pcall(libStub, "LibDataBroker-1.1", true)
  if not ok or not ldb then return end
  EnsureIdealCategory()
  feedObject = D.RegisterBrokerFeed(ldb, NAME, {
    type = "data source",
    category = "Ideal",
    tocname = D.ADDON_FOLDER,
    label = D.BROKER_LABEL,
    text = BarText(),
    icon = D.BUTTON_ICON, -- own art; Titan placeholder lesson (IDLE)
    OnClick = function(frame, button)
      if button == "RightButton" then
        FixTitanRegistry()
        D.HideHoverTooltips()
        local toggle = _G.TitanPanelRightClickMenu_Toggle
        if type(toggle) == "function" and frame then
          pcall(toggle, frame)
          DressMenuBackdrop()
          WatchMenu(frame)
        else
          D.ToggleBrokerMenu(frame)
        end
      elseif button == "LeftButton" and D.TogglePanel then
        D.TogglePanel()
      end
    end,
    OnTooltipShow = function(tooltip)
      if D._menuOpen or D._tooltipSuppressed then
        if tooltip.ClearLines then tooltip:ClearLines() end
        if tooltip.Hide then tooltip:Hide() end
        return
      end
      -- Stay-hover: Titan keeps its tooltip up while the
      -- mouse is over the plugin (TitanTemplate OnEnter
      -- note); its TooltipTimeout is a leave delay and a
      -- Titan user setting, not ours to override. Start
      -- fully opaque so no fade carries over.
      if tooltip.SetAlpha then tooltip:SetAlpha(1) end
      -- ClearLines first on every build (SOP 29).
      if type(tooltip.ClearLines) == "function" then
        tooltip:ClearLines()
      end
      local lines = D.BrokerTooltipLines({
        "Left click: toggle panel",
        "Right click: Options",
      })
      for _, line in ipairs(lines) do
        tooltip:AddLine(line)
      end
    end,
  })
  if not feedObject then return end
  D.RefreshBroker()
  -- Titan registers its plugin after login; patch then,
  -- with settle retries (peer shape).
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("PLAYER_ENTERING_WORLD")
  ev:RegisterEvent("PLAYER_ROLES_ASSIGNED")
  ev:RegisterEvent("GROUP_ROSTER_UPDATE")
  ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
  ev:SetScript("OnEvent", function()
    FixTitanRegistry()
    D.RefreshBroker()
    if C_Timer and C_Timer.After then
      C_Timer.After(2, D.RefreshBroker)
      C_Timer.After(10, D.RefreshBroker)
    end
  end)
end
