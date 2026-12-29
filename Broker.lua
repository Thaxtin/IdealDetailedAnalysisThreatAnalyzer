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
  local lines = {
    "|cffffffffIDATA " .. D.VERSION .. "|r",
    "Windows: " .. table.concat(modes, ", "),
    "Role: " .. D.RoleLabel(D.PlayerRole
      and D.PlayerRole() or D.DB().roleOverride)
      .. " (" .. D.DB().roleOverride .. ")" 
      .. "  Pets: " .. (D.DB().includePets and "shown"
        or "hidden"),
  }
  for _, line in ipairs(clickLines or {}) do
    lines[#lines + 1] = "|cff999999" .. line .. "|r"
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

local function MenuModel()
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
      metersShown = anyShown,
      showAllOverride = D.ShowAllOverrideActive
        and D.ShowAllOverrideActive() or false })
end

-- Minimap dropdown: same own entries as Titan, no Titan
-- standard block (the one sanctioned difference, SOP 17).
local dropdown = nil
local function DressMenuBackdrop()
  local list = _G.DropDownList1
  local bg = list and list.MenuBackdrop
  if bg and bg.SetBackdropColor then
    if not D._menuBackdropOrig then
      D._menuBackdropOrig = { bg:GetBackdropColor() }
      list:HookScript("OnHide", function()
        local o = D._menuBackdropOrig
        if o and bg.SetBackdropColor then
          bg:SetBackdropColor(o[1], o[2], o[3], o[4])
        end
      end)
    end
    bg:SetBackdropColor(0.04, 0.04, 0.04, 0.97)
  end
end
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
      info.text = entry.label
      info.checked = entry.selected
      info.notCheckable = entry.kind == "meters"
        or entry.kind == "showAll"
        or entry.kind == "defaultSize"
      info.isNotRadio = true
      info.keepShownOnClick = true
      local e = entry
      info.func = function() MenuAction(e) end
      UIDropDownMenu_AddButton(info, level)
    end
  end, "MENU")
  ToggleDropDownMenu(1, nil, dropdown, anchor, 0, 0)
  DressMenuBackdrop()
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
  for _, entry in ipairs(MenuModel()) do
    local e = entry
    if type(addButton) == "function" then
      pcall(addButton, {
        text = entry.label,
        checked = entry.selected,
        notCheckable = entry.kind == "meters"
          or entry.kind == "showAll"
          or entry.kind == "defaultSize",
        isNotRadio = true,
        keepShownOnClick = true,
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

function D.RefreshBroker()
  if feedObject then
    feedObject.label = "IDATA"
    feedObject.text = BarText()
  end
  FixTitanRegistry()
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
    label = "IDATA",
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
        else
          D.ToggleBrokerMenu(frame)
        end
      elseif button == "LeftButton" and D.TogglePanel then
        D.TogglePanel()
      end
    end,
    OnTooltipShow = function(tooltip)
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
