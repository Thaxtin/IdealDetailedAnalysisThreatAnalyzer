-- Ideal Detailed Analysis & Threat Analyzer (IDATA)
-- standalone role bar (1.0.7, SOP section 28, Thaxtin
-- 2026-12-30): height 24, width auto-grows, shows the
-- resolved role (what the auto-switch decided). Left
-- click panel, right click the same Options menu as
-- minimap/Titan, plain drag moves (snap behaviour).
-- Copied: standalone bar construction from IDLE
-- IdealDungeonLevelExplorer.lua CreateBar/FlipBarShow
-- (house backdrop, icon + readout, highlight/pushed,
-- drag-moved click guard, Show bar tick one write path),
-- adapted: plain drag instead of shift-drag, clicks
-- preserved. Snap construction copied from IDATA
-- Logic.lua SnapSide/BestSnap restricted LEFT/RIGHT,
-- flush seam (see Logic.lua BarSnapSide/BestBarSnap).
--
-- Snap strip registry protocol (shared, no host addon):
-- every Ideal bar signs one entry into the global
-- registry list (IdealBarStrip, aliased
-- IdealBarRegistry):
--   { id = "IDATA", frame = <Button>,
--     shown = fn()->bool, snap = fn()->bool,
--     save = fn(entry), setScale = fn(entry, scale),
--     seat = fn(gate), layout = fn() }
-- ELECTED OWNER (SOP section 28 Option B, Thaxtin
-- 2026-12-30; peer model Bazooka/Titan: one host owns
-- the ordered plugin list and every layout write).
-- No host addon here, so the FIRST bar to register is
-- elected owner and is the SOLE layout writer: only
-- the owner anchors/layers strip frames, seats pending
-- pieces (via each entry's seat callback) and settles
-- scale drift, from a watcher on a dedicated always-
-- shown frame (never the bar frame: a hidden bar's
-- OnUpdate stops, and a hidden owner still owns).
-- Every other bar only registers and REQUESTS layout
-- (RequestLayout -> owner entry.layout); it never
-- anchors a peer frame itself. Arrangement data (chain
-- links) may change by the acting bar -- drop, Snap
-- tick, reset -- and the dragger moves the head/loose
-- piece under the cursor; the owner anchors the rest. TAKEOVER:
-- if the owner entry leaves the registry, the next
-- entry in registration order is owner from that
-- moment; its watcher sees the owner id change, seats
-- pending pieces and lays out. Election is registry
-- order only: deterministic, no negotiation. Legacy
-- entries without seat/layout callbacks (pre-Option-B
-- bars) still snap/move/scale; a legacy owner lays
-- out from its own watcher, a legacy piece seats
-- itself -- transition only, until every desk copies
-- this construction verbatim (change only the id,
-- frame, readout and saved fields).
-- Chain links live ONLY in frame.stripAnchor/stripSide
-- (the shipped IDLE/ITIME peer shape: stripAnchor is
-- the entry this bar sits right of). Never publish
-- prev/next fields on shared entries: IGROW reads a
-- prev field as its own dependent-seat trigger and
-- re-anchored IDATARoleBar to itself (BugGrabber
-- 2026-12-30, UI.lua:4451 anchor loop). Subset installs
-- work alone:
-- entries without callbacks still snap, move and scale
-- (frame driven directly); save/setScale callbacks let
-- each addon persist its own arrangement/scale. Legacy
-- entries carrying only id+frame (IDLE first cut) are
-- adopted: chain links derive from frame.stripAnchor /
-- stripSide, and are written back on every change.
-- Settled behaviour: pre-snapped out of the box (new
-- bar snaps onto the strip end automatically), plain
-- drag on the head (left end) moves the strip as one,
-- plain drag on a follower breaks it loose past a
-- small distance to rearrange (under it springs
-- back; no modifier, tooltip teaches both), hide middle
-- closes the gap and reshow slots back, scale applies
-- to the whole strip (loose bars alone), snap/break/
-- rearrange/move locked in combat, arrangement saved
-- in each addon's SavedVariables across reload.

local D = IDATA
local barFrame, barEntry = nil, nil
local pendingLayout = false
local drag = nil

local function InCombat()
  return InCombatLockdown and InCombatLockdown()
    and true or false
end

-- One registry list under both names, whichever a peer
-- created first; never two lists.
local function Registry()
  local reg = _G.IdealBarStrip or _G.IdealBarRegistry
  if type(reg) ~= "table" then reg = {} end
  _G.IdealBarStrip = reg
  _G.IdealBarRegistry = reg
  -- Peer shape audit (2026-12-30): shipped IDLE/ITIME
  -- entries are { id =, frame = }; a peer entry without
  -- id (name/key only, or bare frame) crashed the watcher
  -- signature concat at Bar.lua:692. Normalize in place:
  -- derive id from name/key/frame name, drop entries with
  -- no frame to drive. Never trust shared-table shape.
  for i = #reg, 1, -1 do
    local e = reg[i]
    if type(e) ~= "table" or not e.frame then
      table.remove(reg, i)
    elseif type(e.id) ~= "string" or e.id == "" then
      local nm = e.name or e.key
        or (e.frame.GetName and e.frame:GetName())
      e.id = (type(nm) == "string" and nm ~= ""
        and nm) or ("BAR" .. i)
    end
  end
  -- One entry per id, newest wins: a peer that
  -- re-registers without removing its stale entry
  -- leaves two frames claiming one slot, and every
  -- chain derivation after that is guesswork.
  local seenId = {}
  for i = #reg, 1, -1 do
    if seenId[reg[i].id] then
      table.remove(reg, i)
    else
      seenId[reg[i].id] = true
    end
  end
  return reg
end
D.BarRegistry = Registry

local function EntryById(reg, id)
  for _, e in ipairs(reg) do
    if e.id == id then return e end
  end
  return nil
end
local function EntryShown(e)
  if type(e.shown) == "function" then
    local ok, v = pcall(e.shown, e)
    if ok then return v ~= false end
  end
  return e.frame and e.frame:IsShown() and true or false
end
-- Snap tick on a peer entry: function on IDATA/IDLE/
-- IMOB/IOPEN entries, BOOLEAN on shipped bars (SOP
-- section 28 registry protocol -- never call it as a
-- function). Guard every shape; unknown means on.
local function EntrySnapOn(e)
  if e.snap == false then return false end
  if type(e.snap) == "function" then
    local ok, v = pcall(e.snap, e)
    if ok then return v ~= false end
  end
  return true
end

-- Derive chain nodes from the peer stripAnchor shape:
-- frame.stripAnchor = entry (or frame) this bar sits
-- right of, stripSide "RIGHT" (LEFT = sits left of it).
-- Copied: IDLE AnchorToStrip stripAnchor/stripSide
-- write shape; ITIME Surfaces.lua dependent scan
-- accepting stripAnchor as entry or frame.
local function AnchorId(reg, e)
  local f = e.frame
  local a = f and f.stripAnchor
  if type(a) ~= "table" or a == e or a == f then
    return nil
  end
  if a.id and a.id ~= e.id and EntryById(reg, a.id) then
    return a.id
  end
  for _, o in ipairs(reg) do
    if o.frame == a and o.id ~= e.id then return o.id end
  end
  return nil
end
local ownPrev, ownNext = nil, nil
local function Nodes(reg)
  local nodes, byId = {}, {}
  for i, e in ipairs(reg) do
    local n = { id = e.id, shown = EntryShown(e),
      index = i }
    -- Physical left, for healing conflicted claims
    -- into the order the player actually sees.
    if e.frame and e.frame.GetLeft then
      local ok, l = pcall(e.frame.GetLeft, e.frame)
      if ok and type(l) == "number" then
        local k = 1
        if e.frame.GetEffectiveScale and UIParent
            and UIParent.GetEffectiveScale then
          local okS, es = pcall(
            e.frame.GetEffectiveScale, e.frame)
          local us = UIParent:GetEffectiveScale()
          if okS and type(es) == "number"
              and type(us) == "number" and us > 0 then
            k = es / us
          end
        end
        n.left = l * k
      end
    end
    nodes[#nodes + 1] = n
    byId[e.id] = n
  end
  for _, e in ipairs(reg) do
    local aid = AnchorId(reg, e)
    if aid and byId[aid] then
      if e.frame.stripSide == "LEFT" then
        byId[e.id].next = aid
        if byId[aid].prev == nil then
          byId[aid].prev = e.id
        end
      else
        byId[e.id].prev = aid
        if byId[aid].next == nil then
          byId[aid].next = e.id
        end
      end
    end
  end
  -- Heal duplicate/contradicting/cycling claims into
  -- one chain in on-screen order; a consistent chain
  -- passes through untouched.
  D.BarStripCanonicalize(nodes)
  -- Snap off = never grabs or is grabbed (SOP section
  -- 28): a snap-off piece still claiming (or claimed
  -- by) a slot leaves the chain model here, its
  -- neighbours linking across it, so no layout or
  -- strip drag can carry it. ApplyNodes then writes
  -- its stripAnchor away for real.
  for _, e in ipairs(reg) do
    if not EntrySnapOn(e) and byId[e.id] then
      D.BarStripDetach(nodes, e.id)
    end
  end
  return nodes
end
-- Write nodes back ONLY as stripAnchor/stripSide and
-- scrub any prev/next a peer (or older IDATA) left on
-- shared entries, so no peer misreads them.
local function ApplyNodes(reg, nodes)
  for _, n in ipairs(nodes) do
    local e = EntryById(reg, n.id)
    if e then
      e.prev, e.next = nil, nil
      if e.frame then
        local prev = n.prev and EntryById(reg, n.prev)
        e.frame.stripAnchor = prev or nil
        e.frame.stripSide = prev and "RIGHT" or nil
      end
      if n.id == "IDATA" then
        ownPrev, ownNext = n.prev, n.next
      end
    end
  end
end
local function RefreshOwnLinks(reg)
  for _, n in ipairs(Nodes(reg)) do
    if n.id == "IDATA" then
      ownPrev, ownNext = n.prev, n.next
    end
  end
  return ownPrev, ownNext
end
local function ChainOf(reg, id)
  local nodes = Nodes(reg)
  for _, chain in ipairs(D.BarStripChains(nodes)) do
    for _, cid in ipairs(chain) do
      if cid == id then return chain, nodes end
    end
  end
  return { id }, nodes
end

local function SaveEntry(e)
  if type(e.save) == "function" then pcall(e.save, e) end
end
local function SaveChain(reg, chain)
  for _, id in ipairs(chain or {}) do
    local e = EntryById(reg, id)
    if e then SaveEntry(e) end
  end
end
-- Atomic arrangement save (Bazooka detachPlugin shape:
-- host removes from its list and relinks neighbours in
-- one call). Our arrangement lives as per-addon saved
-- neighbour claims; saving only the dragged piece left
-- neighbours claiming it, and forced seat at init
-- resurrected the old chain on reload -- strip reforms
-- at the loose piece, or jumps (simulation 2026-12-30).
-- Deliberate player actions only (drop, Snap tick,
-- reset): at init a pending peer's claim must not be
-- cleared before its neighbour registers.
local function SaveAll(reg)
  for _, e in ipairs(reg or {}) do SaveEntry(e) end
  -- Own entry may carry no save callback peer-side;
  -- ours does, but never rely on registry shape.
  if barEntry and EntryById(reg, "IDATA") == nil then
    SaveEntry(barEntry)
  end
end

-- Frame position helpers in UIParent coordinates.
local function FrameLeftTop(f)
  local l, t = f:GetLeft(), f:GetTop()
  if not l or not t then return nil end
  local k = f:GetEffectiveScale()
    / UIParent:GetEffectiveScale()
  return l * k, t * k
end
local function PlaceAt(f, left, top)
  local scale = f:GetScale() or 1
  if scale <= 0 then scale = 1 end
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
    left / scale, top / scale)
end
-- Seat our bar flush against a target's left edge,
-- tops aligned. A RIGHT seat gets this free from
-- LayoutStrip anchoring; a LEFT-of-head seat makes
-- our bar the head, and the head keeps its spot -- so
-- without this the dropped gap (up to the 24 catch)
-- and vertical offset (up to the 48 align) stayed in
-- the strip for good. Left snap read hard/broken
-- live while right snap seated flush (2026-12-30).
local function PlaceFlushLeftOf(targetEntry, tl, tt)
  if not barFrame or not targetEntry
      or not targetEntry.frame then
    return
  end
  if not tl then
    tl, tt = FrameLeftTop(targetEntry.frame)
  end
  if not tl then return end
  local k = barFrame:GetEffectiveScale()
    / UIParent:GetEffectiveScale()
  PlaceAt(barFrame, tl - barFrame:GetWidth() * k, tt)
end
-- Would anchoring to `frame` cycle? Walk actual
-- GetPoint relatives (peer may anchor opposite our
-- registry chain: IGROW dependent on IDATA while chain
-- IGROW->IDATA, Bar.lua:208 live). Copied: ITIME
-- Surfaces.lua ChainsToUs cycle-walk shape.
local function DependsOn(frame, target)
  -- Every anchor point, not just point 1: a cycle
  -- through a second point errors SetPoint exactly
  -- the same and aborts the layout mid-chain.
  local seen, stack = {}, { frame }
  while #stack > 0 do
    local cur = table.remove(stack)
    if cur == target then return true end
    if cur and cur ~= UIParent and not seen[cur] then
      seen[cur] = true
      local n = 1
      if cur.GetNumPoints then
        local ok, v = pcall(cur.GetNumPoints, cur)
        if ok and type(v) == "number" and v > 0 then
          n = v
        end
      end
      for i = 1, n do
        local _, rel = cur:GetPoint(i)
        if rel then stack[#stack + 1] = rel end
      end
    end
  end
  return false
end
local function PinIfCycle(anchorFrame, frame)
  if anchorFrame and frame
      and DependsOn(anchorFrame, frame) then
    local l, t = FrameLeftTop(anchorFrame)
    if l then
      PlaceAt(anchorFrame, l, t)
      return true
    end
  end
  return false
end
-- Pin a chain's first visible piece at its current
-- spot when its physical anchor is stale: anchored to
-- a peer that is no longer its prev (head piece
-- dragged loose / snap off -- the follower kept its LEFT-to-
-- head anchor and followed the head wherever it went,
-- combo could not separate, Thaxtin live 2026-12-30;
-- IGOLD follower-detach worked because the head
-- springs/pins, head-detach had no pin). LayoutStrip
-- never anchors a chain head, so without this pin the
-- stale anchor survives every layout. The hidden-head
-- inherit anchor (first visible LEFT to the hidden
-- head) is live, not stale: strip drag moves the head
-- and the follower must follow. Acting-bar detach
-- paths call this too, so separation holds even when
-- a peer owner copy lacks the pin.
-- Copied: PinIfCycle/PlaceAt pin shape above.
local function PinStaleChainHeads(reg, nodes)
  for _, chain in ipairs(D.BarStripChains(nodes)) do
    local visible = D.BarStripVisible(nodes, chain)
    local first = visible[1]
      and EntryById(reg, visible[1])
    if first and first.frame
        and first.frame.GetPoint then
      local _, rel = first.frame:GetPoint(1)
      local head = EntryById(reg, chain[1])
      local inherit = first.id ~= chain[1] and head
        and rel == head.frame
      if rel and rel ~= UIParent and not inherit then
        local l, t = FrameLeftTop(first.frame)
        if l then PlaceAt(first.frame, l, t) end
      end
    end
  end
end
-- Layering (SOP section 28): HIGH strata on every bar
-- in the registry, frame level by strip order -- head
-- lowest (BAR_BASE_LEVEL), each follower +1, hidden
-- pieces keep their order slot. The dragged bar raises
-- above the whole strip while dragging; layout during
-- the drag re-applies the raise, drop restores order.
-- A peer bar mid-drag (frame.dragging, the IDLE/IMOB
-- shape) keeps its raise through our layout too.
-- Copied: IMOB Bar.lua ApplyBarLayering (family copy
-- of this construction, layering aligned first there).
local function ApplyBarLayering(reg, nodes)
  reg = reg or Registry()
  nodes = nodes or Nodes(reg)
  for _, chain in ipairs(D.BarStripChains(nodes)) do
    for i, id in ipairs(chain) do
      local e = EntryById(reg, id)
      if e and e.frame then
        if e.frame.SetFrameStrata then
          pcall(e.frame.SetFrameStrata, e.frame, "HIGH")
        end
        if e.frame.SetFrameLevel then
          local level = D.BAR_BASE_LEVEL + i - 1
          if (drag and barFrame and e.frame == barFrame)
              or e.frame.dragging then
            level = D.BAR_BASE_LEVEL + D.BAR_DRAG_RAISE
          end
          pcall(e.frame.SetFrameLevel, e.frame, level)
        end
      end
    end
  end
end
D.ApplyBarLayering = ApplyBarLayering

-- Lay every chain out flush: head keeps its spot, each
-- visible follower anchors LEFT to the previous visible
-- bar's RIGHT (flush seam, no gap). Hidden pieces keep
-- their chain slot; the visible list closes the gap.
-- A hidden head's spot is inherited by the first visible
-- piece so the strip does not jump. Combat defers.
-- OWNER ONLY: non-owner copies delegate, never write.
local function LayoutStrip()
  local reg = Registry()
  if not D.BarIsStripOwner(reg, "IDATA") then
    -- Not the elected owner: never write layout here.
    local ownerId = D.BarStripOwnerId(reg)
    local owner = ownerId and EntryById(reg, ownerId)
    if owner and type(owner.layout) == "function" then
      pcall(owner.layout)
    end
    return
  end
  local nodes = Nodes(reg)
  ApplyBarLayering(reg, nodes)
  if InCombat() then pendingLayout = true return end
  pendingLayout = false
  -- Write the healed chain back before laying out, so
  -- every peer reads the same stripAnchor links this
  -- layout anchors by (a conflicted claim left in a
  -- peer frame re-orphans its piece on the next read).
  ApplyNodes(reg, nodes)
  PinStaleChainHeads(reg, nodes)
  -- Two passes at most: pinning a cycle breaks the
  -- pinned frame's own anchor to its prev, and that
  -- prev was already laid out this pass -- without a
  -- second pass the pinned piece stays torn off the
  -- strip (its stripAnchor never changed, so the
  -- watcher signature never re-runs layout).
  for _ = 1, 2 do
    local pinned = false
    for _, chain in ipairs(D.BarStripChains(nodes)) do
      local visible = D.BarStripVisible(nodes, chain)
      local prevVisible = nil
      for _, id in ipairs(visible) do
        local e = EntryById(reg, id)
        if e and e.frame then
          if prevVisible and prevVisible.frame ~= e.frame then
            if PinIfCycle(prevVisible.frame, e.frame) then
              pinned = true
            end
            e.frame:ClearAllPoints()
            e.frame:SetPoint("LEFT", prevVisible.frame,
              "RIGHT", 0, 0)
          elseif id ~= chain[1] then
            local head = EntryById(reg, chain[1])
            if head and head.frame and head.frame ~= e.frame then
              if PinIfCycle(head.frame, e.frame) then
                pinned = true
              end
              e.frame:ClearAllPoints()
              e.frame:SetPoint("LEFT", head.frame, "LEFT", 0, 0)
            end
          end
          prevVisible = e
        end
      end
    end
    if not pinned then break end
  end
end
-- Sole layout writer enforcement (Option B): a layout
-- call from a non-owner copy delegates to the elected
-- owner's entry.layout and writes nothing itself; a
-- legacy owner without a layout callback lays out
-- from its own watcher on the signature change.
local function OwnerEntry(reg)
  reg = reg or Registry()
  local id = D.BarStripOwnerId(reg)
  return id and EntryById(reg, id) or nil
end
local function IsOwner(reg)
  return D.BarIsStripOwner(reg or Registry(), "IDATA")
end
local function RequestLayout()
  local reg = Registry()
  if IsOwner(reg) then
    LayoutStrip()
    return
  end
  local owner = OwnerEntry(reg)
  if owner and type(owner.layout) == "function" then
    pcall(owner.layout)
  end
  -- Legacy owner: its watcher owns layout; defer.
end
D.LayoutBarStrip = RequestLayout
D.BarStripOwner = function()
  local owner = OwnerEntry()
  return owner and owner.id or nil
end

-- Scale the whole strip together (loose bar alone):
-- every chain piece takes the scale, callbacks persist
-- it in each addon's own SavedVariables.
local function ApplyStripScale(entry, scale)
  scale = D.ClampBarScale(scale)
  local reg = Registry()
  local chain = ChainOf(reg, entry.id)
  for _, id in ipairs(chain) do
    local e = EntryById(reg, id)
    if e and e.frame then
      if type(e.setScale) == "function" then
        pcall(e.setScale, e, scale)
      else
        e.frame:SetScale(scale)
      end
    end
  end
  if not InCombat() then RequestLayout() end
  return scale
end

-- Our own persistence: arrangement + position + scale,
-- across reload. Position saves for a follower too,
-- and a pending saved claim (neighbour absent or
-- snap-off, not yet seated) survives a passive save --
-- see Logic.lua BarPendingClaim / BarSavePointDecision
-- (placement audit 2026-12-30: peer SaveAll while
-- IDATA waited on a late/off neighbour wiped the claim
-- and saved the stale spot; follower point copied
-- IMOB Bar.lua SaveOwn, IGOLD identical).
local function SaveOwn()
  if not barEntry then return end
  local reg = Registry()
  RefreshOwnLinks(reg)
  local db = D.DB()
  local present, snapOn = {}, {}
  for _, e in ipairs(reg) do
    present[e.id] = true
    snapOn[e.id] = EntrySnapOn(e)
  end
  local pendPrev, pendNext = D.BarPendingClaim(
    db.barPrev, db.barNext, present, snapOn)
  if ownPrev then pendPrev = nil end
  if ownNext then pendNext = nil end
  db.barPrev = ownPrev or pendPrev
  db.barNext = ownNext or pendNext
  db.barLoose = db.barPrev == nil
    and db.barNext == nil
  if db.barPrev or db.barNext then
    db.barSlotPrev, db.barSlotNext =
      db.barPrev, db.barNext
  elseif db.barSnap ~= false then
    -- Deliberately loose with snap on: no old spot to
    -- return to. Snap off keeps the remembered slot.
    db.barSlotPrev, db.barSlotNext = nil, nil
  end
  db.barArranged = true
  db.barScale = D.ClampBarScale(barFrame:GetScale())
  local point, rel, relPoint, x, y =
    barFrame:GetPoint(1)
  if D.BarSavePointDecision(db.barLoose, ownPrev,
      rel ~= nil and rel ~= UIParent,
      pendPrev ~= nil or pendNext ~= nil) then
    local left, top = FrameLeftTop(barFrame)
    local p, rp, px, py = D.BarSavedPoint(point,
      rel == UIParent, relPoint,
      D.Readable(x) and x or nil,
      D.Readable(y) and y or nil,
      left, top, barFrame:GetScale())
    if p then
      db.barPoint, db.barRelPoint = p, rp
      db.barX, db.barY = px, py
    end
  end
end

local function RefreshBarText()
  if not barFrame then return end
  local db = D.DB()
  local role = D.PlayerRole and D.PlayerRole() or "dps"
  barFrame.readout:SetText(
    D.RoleBarText(role, db.barShowLabel))
  -- Show Icon / Show Colored Text, bar side (Copied:
  -- IMOB Bar.lua RefreshBarText display shape).
  if barFrame.icon then
    if db.barShowIcon == false then
      barFrame.icon:Hide()
    else
      barFrame.icon:Show()
    end
    barFrame.readout:ClearAllPoints()
    if db.barShowIcon == false then
      barFrame.readout:SetPoint("LEFT", barFrame,
        "LEFT", 6, 0)
    else
      barFrame.readout:SetPoint("LEFT", barFrame.icon,
        "RIGHT", 5, 0)
    end
  end
  if db.barShowColored == false then
    barFrame.readout:SetTextColor(1, 1, 1)
  else
    barFrame.readout:SetTextColor(0.92, 0.90, 0.84)
  end
  local w = nil
  local ok, sw = pcall(function()
    return barFrame.readout:GetStringWidth()
  end)
  if ok and type(sw) == "number" then
    w = D.BarWidth(sw, db.barShowIcon)
  end
  if w and math.abs((barFrame:GetWidth() or 0) - w) > 0.5 then
    barFrame:SetWidth(w)
  end
end
function D.RefreshBar()
  RefreshBarText()
end

function D.ApplyBarVisibility()
  if not barFrame then return end
  if D.DB().showBar == false then
    barFrame:Hide()
  else
    barFrame:Show()
    RefreshBarText()
  end
  RequestLayout()
end

local function CursorUI()
  local cx, cy = GetCursorPosition()
  local s = UIParent:GetEffectiveScale()
  return cx / s, cy / s
end
local function FrameRect(f)
  local l, b, w, h = f:GetRect()
  if not l then return nil end
  local k = f:GetEffectiveScale()
    / UIParent:GetEffectiveScale()
  return { l * k, (l + w) * k, b * k, (b + h) * k }
end

-- Drag: plain left drag, no modifier (Thaxtin
-- simpler ruling 2026-12-30, Alt route dropped),
-- clicks preserved by the drag-moved guard (IDLE
-- shape). The head (left end) is the strip handle:
-- plain drag moves the strip as one any distance.
-- Plain drag on a follower under the break distance
-- moves the strip; past it the piece breaks loose
-- and follows the cursor, the strip springs back to
-- its seat with the gap closed; dragged back under
-- the rejoin distance it rejoins its slot. On drop a
-- loose/broken piece snaps flush into the slot
-- chosen (rearrange) or stays loose where dropped.
-- Tooltip names both gestures so a middle-piece
-- break reads as rearrange, not a broken strip drag.
-- Copied: Bazooka bar-vs-plugin drag split
-- (Bar.OnDragStart moves bar whole, Plugin.OnDragStart
-- detachPlugin rearranges, Bazooka.lua:457/1449/924).
local function DragStart(self)
  if InCombat() then return end
  -- Lock bar tick (SOP section 28 Option B): locked
  -- bar cannot be dragged or broken loose. Clicks and
  -- menus still work (dragMoved never sets); a plain
  -- drag on another piece still carries the whole
  -- strip, lock is per-piece against its own
  -- drag/break only.
  if D.DB().barLocked == true then return end
  -- Clear any stale drag guard at grab (IDLE bar
  -- OnDragStart dragMoved=false shape): a prior drag
  -- released off-frame never fired OnClick to consume
  -- it, and the guard then ate the next genuine
  -- left-click panel toggle (Thaxtin live 2026-12-30).
  self.dragMoved = false
  self.dragMovedAt = nil
  local reg = Registry()
  RefreshOwnLinks(reg)
  local chain = ChainOf(reg, "IDATA")
  local cx, cy = CursorUI()
  local left, top = FrameLeftTop(self)
  local head = EntryById(reg, chain[1])
  local headLeft, headTop = nil, nil
  if head and head.frame then
    headLeft, headTop = FrameLeftTop(head.frame)
  end
  drag = {
    cx = cx, cy = cy, left = left, top = top,
    headLeft = headLeft, headTop = headTop,
    chain = chain, inStrip = #chain > 1
      and D.DB().barSnap ~= false,
    -- Head grab carries the strip whole; follower
    -- grab breaks loose past the break distance.
    isHead = chain[1] == "IDATA",
    prev = ownPrev, next = ownNext,
    broke = false, moved = false,
  }
  self.dragging = true
  -- Dragged bar raises above the strip (SOP section
  -- 28): owner layout applies layering (frame.dragging
  -- raise), requested, never written here if not owner.
  RequestLayout()
end
local function DragUpdate(self)
  if not drag or not self.dragging then return end
  if InCombat() then return end
  local cx, cy = CursorUI()
  local dx, dy = cx - drag.cx, cy - drag.cy
  local dist = math.sqrt(dx * dx + dy * dy)
  if dist > 2 then drag.moved = true end
  local decision = D.BarDragDecision(dist, drag.broke,
    drag.inStrip, drag.isHead)
  local reg = Registry()
  if decision == "strip" then
    local head = EntryById(reg, drag.chain[1])
    if head and head.frame and drag.headLeft then
      PlaceAt(head.frame, drag.headLeft + dx,
        drag.headTop + dy)
      RequestLayout()
    end
  elseif decision == "break" and not drag.broke then
    drag.broke = true
    -- Remaining strip springs back to its pre-drag seat:
    -- restore the head to where the drag started (the
    -- strip had followed the cursor under the break
    -- distance), detach, gap closes in LayoutStrip.
    local nodes = Nodes(reg)
    D.BarStripDetach(nodes, "IDATA")
    ApplyNodes(reg, nodes)
    -- Head-detach pin: remaining piece was anchored to
    -- us; pin it where it stands or it follows us.
    PinStaleChainHeads(reg, nodes)
    local head = EntryById(reg, drag.chain[1])
    if head and head.frame and drag.headLeft
        and drag.chain[1] ~= "IDATA" then
      PlaceAt(head.frame, drag.headLeft, drag.headTop)
    end
    RequestLayout()
    PlaceAt(self, drag.left + dx, drag.top + dy)
  elseif decision == "rejoin" then
    drag.broke = false
    local nodes = Nodes(reg)
    if drag.prev then
      D.BarStripInsert(nodes, "IDATA", drag.prev, "RIGHT")
    elseif drag.next then
      D.BarStripInsert(nodes, "IDATA", drag.next, "LEFT")
    end
    ApplyNodes(reg, nodes)
    local head = EntryById(reg, drag.chain[1])
    if head and head.frame and drag.headLeft then
      PlaceAt(head.frame, drag.headLeft + dx,
        drag.headTop + dy)
    end
    RequestLayout()
  else -- loose / broken piece follows the cursor
    PlaceAt(self, drag.left + dx, drag.top + dy)
  end
end
local function DragStop(self)
  if not drag then return end
  local wasDrag, broke = drag, drag.broke
  drag = nil
  self.dragging = false
  self.dragMoved = wasDrag.moved
  self.dragMovedAt = wasDrag.moved and GetTime
    and GetTime() or nil
  local reg = Registry()
  if InCombat() then
    -- Combat started mid-drag: arrangement/move locked,
    -- restore the seat and chain as they were.
    local nodes = Nodes(reg)
    D.BarStripDetach(nodes, "IDATA")
    if wasDrag.prev then
      D.BarStripInsert(nodes, "IDATA", wasDrag.prev, "RIGHT")
    elseif wasDrag.next then
      D.BarStripInsert(nodes, "IDATA", wasDrag.next, "LEFT")
    end
    ApplyNodes(reg, nodes)
    local head = EntryById(reg, wasDrag.chain[1])
    if head and head.frame and wasDrag.headLeft
      and wasDrag.chain[1] ~= "IDATA" then
      PlaceAt(head.frame, wasDrag.headLeft, wasDrag.headTop)
    elseif wasDrag.left then
      PlaceAt(self, wasDrag.left, wasDrag.top)
    end
    pendingLayout = true
    RequestLayout() -- raise ends with the drag
    return
  end
  if wasDrag.inStrip and not broke then
    -- Combo attach (Thaxtin live 2026-12-30): a plain
    -- drag moves the strip as one, but dropping the
    -- whole combo flush against another strip must
    -- attach it -- this branch used to save and return
    -- without ever evaluating a seat, so a pair could
    -- neither attach to the main strip nor separate
    -- by its head. Seat reads the combo ends: tail
    -- against a target's left, head against a target's
    -- right; the chain inserts whole, order kept.
    -- Head drag only: a follower nudge under the
    -- break distance springs back, never merges.
    if wasDrag.isHead
        and D.DB().barSnap ~= false then
      local chain, nodes0 = ChainOf(reg, "IDATA")
      local inChain = {}
      for _, id in ipairs(chain) do inChain[id] = true end
      local others = {}
      for _, e in ipairs(reg) do
        if not inChain[e.id] and EntryShown(e)
          and e.frame and EntrySnapOn(e) then
          local r = FrameRect(e.frame)
          if r then
            others[#others + 1] = { id = e.id, rect = r }
          end
        end
      end
      local visible = D.BarStripVisible(nodes0, chain)
      local headE = visible[1]
        and EntryById(reg, visible[1])
      local tailE = visible[#visible]
        and EntryById(reg, visible[#visible])
      local targetId, side = nil, nil
      if tailE and tailE.frame then
        local id, s = D.BarStripDropSeat(
          FrameRect(tailE.frame), others)
        if id and s == "LEFT" then
          targetId, side = id, s
        end
      end
      if not targetId and headE and headE.frame then
        local id, s = D.BarStripDropSeat(
          FrameRect(headE.frame), others)
        if id and s == "RIGHT" then
          targetId, side = id, s
        end
      end
      if targetId then
        local targetEntry = EntryById(reg, targetId)
        -- Pre-reads before insert/scale/layout move
        -- the target (ITIME DragStop shape, left-seat
        -- lesson): flush seat and scale adopt both
        -- read the standing strip, not the moved one.
        local targetLeft, targetTop = nil, nil
        if targetEntry and targetEntry.frame then
          targetLeft, targetTop =
            FrameLeftTop(targetEntry.frame)
        end
        local tChain = ChainOf(reg, targetId)
        local tHead = EntryById(reg, tChain[1])
        local targetScale = tHead and tHead.frame
          and tHead.frame:GetScale() or nil
        local nodes = Nodes(reg)
        if D.BarStripInsertChain(nodes, chain,
            targetId, side) then
          ApplyNodes(reg, nodes)
          if targetScale then
            ApplyStripScale(barEntry, targetScale)
          end
          if side == "LEFT" and targetLeft then
            -- Combo becomes the head end: layout keeps
            -- the head's spot, so seat it flush --
            -- target left minus the combo's visible
            -- width at the adopted scale.
            local width = 0
            for _, id in ipairs(visible) do
              local e = EntryById(reg, id)
              if e and e.frame then
                width = width + e.frame:GetWidth()
                  * e.frame:GetEffectiveScale()
                  / UIParent:GetEffectiveScale()
              end
            end
            local chainHead = EntryById(reg, chain[1])
            if chainHead and chainHead.frame then
              PlaceAt(chainHead.frame,
                targetLeft - width, targetTop)
            end
          end
          RequestLayout()
          SaveAll(reg)
          return
        end
      end
    end
    -- Strip moved as one: every piece saves its part.
    RequestLayout()
    SaveAll(reg)
    return
  end
  -- Loose or broken piece dropped: snap flush to the
  -- nearest strip side in catch range, else stay loose.
  local rect = FrameRect(self)
  local others = {}
  for _, e in ipairs(reg) do
    if e.id ~= "IDATA" and EntryShown(e) and e.frame
      and EntrySnapOn(e) then
      local r = FrameRect(e.frame)
      if r then others[#others + 1] = { id = e.id, rect = r } end
    end
  end
  local targetId, side = nil, nil
  if rect and D.DB().barSnap ~= false then
    targetId, side = D.BarStripDropSeat(rect, others)
  end
  local nodes = Nodes(reg)
  local targetEntry = targetId
    and EntryById(reg, targetId) or nil
  -- Joining a strip adopts its scale (whole strip one
  -- scale): read the target's scale BEFORE inserting,
  -- because a LEFT seat makes our bar the head and
  -- head-scale-as-truth would then push our scale
  -- onto the strip instead of adopting theirs.
  local targetScale = targetEntry and targetEntry.frame
    and targetEntry.frame:GetScale() or nil
  -- Same pre-read for the flush seat (ITIME Surfaces.lua
  -- DragStop, desk catch 2026-12-30): ApplyStripScale
  -- below lays the strip out, anchoring the target
  -- flush to our dropped spot; flushing against the
  -- target AFTER that reads its moved edge and puts us
  -- back exactly where we dropped -- gap and vertical
  -- offset intact, strip shifted to the piece instead
  -- of the piece snapping to the strip. A RIGHT seat
  -- never showed it: layout anchors us flush to the
  -- unmoved target. Left attach read broken live
  -- while right attach worked (Thaxtin 2026-12-30).
  local targetLeft, targetTop = nil, nil
  if targetEntry and targetEntry.frame then
    targetLeft, targetTop =
      FrameLeftTop(targetEntry.frame)
  end
  if targetId and D.BarStripInsert(nodes, "IDATA",
      targetId, side) then
    ApplyNodes(reg, nodes)
    local chain = ChainOf(reg, "IDATA")
    if targetScale then
      ApplyStripScale(barEntry, targetScale)
    end
    if side == "LEFT" then
      PlaceFlushLeftOf(targetEntry,
        targetLeft, targetTop)
    end
    RequestLayout()
  else
    D.BarStripDetach(nodes, "IDATA")
    ApplyNodes(reg, nodes)
    PinStaleChainHeads(reg, nodes)
    RequestLayout()
    -- Deliberate loose drop clears any pending saved
    -- claim explicitly (snap on): SaveOwn preserves a
    -- claim whose neighbour is absent/snap-off against
    -- passive saves, and a piece the player just placed
    -- loose must not reseat when that neighbour returns.
    -- Snap off keeps the remembered slot for snap-on.
    if D.DB().barSnap ~= false then
      local db = D.DB()
      db.barPrev, db.barNext = nil, nil
      db.barSlotPrev, db.barSlotNext = nil, nil
    end
  end
  -- Atomic: neighbours' saved claims update with ours,
  -- or reload resurrects the pre-drop chain.
  SaveAll(reg)
end

-- First placement: saved spot, else default top centre
-- below a Titan top bar (IDLE default); arrangement
-- restore / pre-snap then decides the final seat.
local function PlaceOwn()
  local db = D.DB()
  barFrame:ClearAllPoints()
  if db.barPoint and db.barX then
    barFrame:SetPoint(db.barPoint, UIParent,
      db.barRelPoint, db.barX, db.barY)
  else
    barFrame:SetPoint("TOP", UIParent, "TOP", 0, -28)
  end
end

-- Seat ourselves from saved arrangement, or pre-snap
-- onto the strip end on first run. Neighbours not yet
-- registered (load order) are picked up by the watcher.
-- `gate` is true (forced: init, Snap tick on, reset)
-- or the watcher's known-id set: the watcher seats us
-- only when our remembered neighbour newly registers.
-- Ungated, every signature change reseated a piece a
-- peer had just deliberately detached -- the strip
-- reformed under the player's hand within a watcher
-- tick, and seven desk copies doing it tore the strip
-- apart live (mechanism audit 2026-12-30).
local function SeatOwn(gate)
  RefreshOwnLinks(Registry())
  if ownPrev and ownNext then return true end
  local db = D.DB()
  if db.barSnap == false then return true end -- never joins
  local reg = Registry()
  local nodes = Nodes(reg)
  -- One-side seat: a peer may have seated beside us
  -- (or we hold one live link) while the other side's
  -- saved claim was still pending its neighbour.
  -- Returning settled on any live link orphaned that
  -- claim for good (placement audit 2026-12-30).
  local wantPrev = ownPrev == nil
    and (db.barPrev or db.barSlotPrev) or nil
  local wantNext = ownNext == nil
    and (db.barNext or db.barSlotNext) or nil
  if wantPrev and wantPrev == ownNext then
    wantPrev = nil
  end
  if wantNext and wantNext == ownPrev then
    wantNext = nil
  end
  if not wantPrev and not wantNext
      and (ownPrev or ownNext) then
    return true -- seated, no pending side
  end
  if gate ~= true then
    local present = {}
    for _, e in ipairs(reg) do present[e.id] = true end
    if not D.BarSeatGate(wantPrev, wantNext,
        type(gate) == "table" and gate or {}, present,
        false) then
      -- Neighbour standing and known: the detach was
      -- deliberate, stay loose. Neighbour absent: still
      -- pending its registration.
      if (wantPrev and present[wantPrev])
        or (wantNext and present[wantNext])
        or not (wantPrev or wantNext) then
        return true
      end
      return false
    end
  end
  if (db.barArranged and not db.barLoose)
    or wantPrev or wantNext then
    if wantPrev and EntryById(reg, wantPrev)
      and EntrySnapOn(EntryById(reg, wantPrev)) then
      -- Follower restore: layout anchors us flush to
      -- prev; strip scale is the head's, adopt it
      -- instead of pushing our saved scale strip-wide.
      local chain0 = ChainOf(reg, wantPrev)
      local head0 = EntryById(reg, chain0[1])
      local headScale = head0 and head0.frame
        and head0.frame:GetScale() or nil
      D.BarStripInsert(nodes, "IDATA", wantPrev, "RIGHT")
      ApplyNodes(reg, nodes)
      if headScale then
        ApplyStripScale(barEntry, headScale)
      end
      RequestLayout()
      SaveOwn()
      return true
    elseif wantNext and EntryById(reg, wantNext)
      and EntrySnapOn(EntryById(reg, wantNext)) then
      local nextEntry = EntryById(reg, wantNext)
      local nextScale = nextEntry.frame
        and nextEntry.frame:GetScale() or nil
      D.BarStripInsert(nodes, "IDATA", wantNext, "LEFT")
      ApplyNodes(reg, nodes)
      if ownPrev == nil
          and (db.barLoose or not db.barPoint) then
        -- Rejoining a standing strip (Snap back on) or
        -- no saved spot: flush against the neighbour,
        -- never drag the standing strip to our spot.
        PlaceFlushLeftOf(nextEntry)
      end
      -- Reload head restore (barLoose false, saved
      -- point standing): PlaceOwn already put us at
      -- the strip's saved spot -- keep it. Flush-left
      -- here seated us against the follower's stale
      -- pre-seat spot when the follower registered
      -- first, jumping the strip and overwriting the
      -- saved point with the jumped spot (placement
      -- audit 2026-12-30). Layout pulls the follower
      -- flush to us instead.
      if nextScale and db.barLoose then
        ApplyStripScale(barEntry, nextScale)
      end
      RequestLayout()
      SaveOwn()
      return true
    elseif wantPrev or wantNext then
      -- Old spot remembered but neighbour not standing:
      -- watcher seats us when it registers; if a strip
      -- stands without it, the end is the fallback only
      -- on the Snap tick turning back on (SetBarSnap).
      return false
    end
  elseif not db.barArranged then
    if D.BarStripAppendEnd(nodes, "IDATA") then
      ApplyNodes(reg, nodes)
      local chain = ChainOf(reg, "IDATA")
      local head = EntryById(reg, chain[1])
      if head and head.frame then
        ApplyStripScale(barEntry, head.frame:GetScale())
      end
      RequestLayout()
      SaveChain(reg, chain)
      SaveOwn()
      return true
    end
    return false -- alone for now; a later bar joins us,
    -- or the watcher seats us when a strip appears
  end
  return true -- deliberately loose
end

local barInitialized = false
function D.InitBar()
  if barInitialized then
    D.ApplyBarVisibility()
    return
  end
  if barFrame then
    -- Partial init retry (gone-after-reload): frame
    -- stands but seat/visibility/layout never landed;
    -- finish them instead of assuming initialized.
    RefreshBarText()
    D.ApplyBarVisibility()
    SeatOwn(true)
    RequestLayout()
    barInitialized = true
    return
  end
  local db = D.DB()
  barFrame = CreateFrame("Button", "IDATARoleBar",
    UIParent, "BackdropTemplate")
  barFrame:SetSize(110, D.BAR_H)
  barFrame:SetFrameStrata("HIGH")
  barFrame:SetClampedToScreen(true)
  barFrame:SetMovable(true)
  barFrame:EnableMouse(true)
  barFrame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  barFrame:RegisterForDrag("LeftButton")
  barFrame:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
  })
  barFrame:SetBackdropColor(0.23, 0.06, 0.05, 1)
  barFrame:SetBackdropBorderColor(0.85, 0.65, 0.25, 1)

  local icon = barFrame:CreateTexture(nil, "ARTWORK")
  icon:SetSize(16, 16)
  icon:SetPoint("LEFT", 6, 0)
  icon:SetTexture(D.BUTTON_ICON)
  local readout = barFrame:CreateFontString(nil,
    "OVERLAY", "GameFontNormal")
  readout:SetPoint("LEFT", icon, "RIGHT", 5, 0)
  readout:SetJustifyH("LEFT")
  readout:SetTextColor(0.92, 0.90, 0.84)
  barFrame.icon = icon
  barFrame.readout = readout
  local hi = barFrame:CreateTexture()
  hi:SetAllPoints(barFrame)
  hi:SetColorTexture(1, 0.85, 0.4, 0.16)
  barFrame:SetHighlightTexture(hi)
  local pu = barFrame:CreateTexture()
  pu:SetAllPoints(barFrame)
  pu:SetColorTexture(0, 0, 0, 0.28)
  barFrame:SetPushedTexture(pu)

  barFrame:SetScript("OnDragStart", DragStart)
  barFrame:SetScript("OnDragStop", DragStop)
  barFrame:SetScript("OnClick", function(self, button)
    -- Drag guard left-only + expiring (minimap shape,
    -- copied IOPEN/IMOB left-only): it suppresses only
    -- the release click of the drag that just ended.
    -- A drag released off-frame fires no OnClick, so an
    -- unexpiring guard ate the next genuine left-click
    -- (panel never opened, Thaxtin live 2026-12-30)
    -- and every right-click menu besides.
    if button == "LeftButton" and self.dragMoved then
      local at = self.dragMovedAt
      self.dragMoved = false
      self.dragMovedAt = nil
      if type(at) == "number" and GetTime
          and GetTime() - at <= 0.25 then
        return
      end
    end
    if button == "RightButton" then
      if D.ToggleBrokerMenu then
        -- SOP 28: all three menus read the same
        -- (title + same choices incl. Show bar, Snap
        -- and display block; no Titan-only placement).
        D.ToggleBrokerMenu(barFrame)
      end
    elseif D.TogglePanel then
      D.TogglePanel()
    end
  end)
  D.HoverTooltip(barFrame, "ANCHOR_CURSOR",
    function(tooltip)
      -- Bar tooltip hints (Thaxtin screenshot wave
      -- 2026-12-30: IGROW has it right in every way
      -- except right-click menu appearance, which
      -- follows family SOP): the bar teaches the two
      -- exact IGROW five (SOP section 29): toggle /
      -- hold-drag / Options / Drag left end / Drag a
      -- bar away. Copied: IMOB Bar.lua:1948-1960.
      -- Minimap keeps the generic rim-drag line
      -- (SOP 19); Titan carries no drag line.
      local lines = D.BrokerTooltipLines({
        "Left click: toggle panel",
        "Left click and hold: drag",
        "Right click: Options",
        "Drag left end: move strip",
        "Drag a bar away: break loose",
      })
      for _, line in ipairs(lines) do
        tooltip:AddLine(line)
      end
    end)

  -- Sign into the shared registry (replace a stale own
  -- entry if one somehow stands).
  local reg = Registry()
  for i = #reg, 1, -1 do
    if reg[i].id == "IDATA" then table.remove(reg, i) end
  end
  ownPrev, ownNext = nil, nil
  barEntry = {
    id = "IDATA", frame = barFrame,
    shown = function() return D.DB().showBar ~= false end,
    snap = function() return D.DB().barSnap ~= false end,
    save = function() SaveOwn() end,
    setScale = function(_, scale)
      barFrame:SetScale(D.ClampBarScale(scale))
      D.DB().barScale = D.ClampBarScale(scale)
    end,
    -- Option B callbacks: the elected owner seats
    -- pending pieces and is called for every layout.
    seat = function(gate) return SeatOwn(gate) end,
    layout = function() LayoutStrip() end,
  }
  reg[#reg + 1] = barEntry

  barFrame:SetScale(D.ClampBarScale(db.barScale))
  PlaceOwn()
  if db.barSnap == false then
    local nodes = Nodes(reg)
    D.BarStripDetach(nodes, "IDATA")
    ApplyNodes(reg, nodes)
  end
  RefreshBarText()
  D.ApplyBarVisibility()
  SeatOwn(true)
  -- Saved scale applies strip-wide once seated --
  -- head/loose only. A follower's saved scale may be
  -- stale (strip rescaled while we were absent);
  -- pushing it overwrote every peer's saved scale
  -- before the watcher's head-wins settle could run.
  -- Follower adopts the head's scale (SeatOwn does
  -- this on insert; already-seated peers healed us).
  -- Pending follower (saved prev not yet seated) is
  -- not the head either: pushing its stale scale onto
  -- a subchain that seated beside it overwrote peers.
  if ownPrev == nil and not D.DB().barPrev then
    ApplyStripScale(barEntry, D.DB().barScale)
  end
  RequestLayout()

  -- Watcher: role text stays live; registry changes
  -- (a peer bar registering, hiding, reshowing, scale
  -- drift) re-lay the strip -- gap closes, reshow slots
  -- back, pending neighbours seat, one scale strip-wide.
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("PLAYER_ROLES_ASSIGNED")
  ev:RegisterEvent("GROUP_ROSTER_UPDATE")
  ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
  ev:RegisterEvent("PLAYER_REGEN_ENABLED")
  ev:RegisterEvent("PLAYER_LOGOUT")
  ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGOUT" then
      -- Placement final word (copied IMOB Bar.lua
      -- PLAYER_LOGOUT, Thaxtin live 2026-12-30): every
      -- other save rides a deliberate action -- drop,
      -- seat, snap, scale. A strip moved by a peer head
      -- drag (legacy copy saving only itself), a width
      -- change, or a watcher scale heal moves this bar
      -- with no IDATA save, so reload restored the stale
      -- point/scale. Save where we actually stand at
      -- logout/reload, whatever moved us; SaveOwn's
      -- pending guard keeps the claim and old point if
      -- layout never seated us.
      SaveOwn()
    elseif event == "PLAYER_REGEN_ENABLED" then
      if pendingLayout then
        pendingLayout = false
        D.ApplyBarSnap()
        ApplyStripScale(barEntry, D.DB().barScale)
        RequestLayout()
      end
    else
      RefreshBarText()
    end
  end)
  -- Manager watcher (Option B): runs on the dedicated
  -- event frame, never the bar frame -- a hidden bar's
  -- OnUpdate stops, and a hidden owner still owns.
  -- Only the elected owner manages: on a registry
  -- signature change it seats pending pieces (each
  -- entry's seat callback, gate = ids known before the
  -- change), settles scale drift head-wins per chain,
  -- and lays out once. Non-owners only track the
  -- signature/owner so takeover is instant: owner
  -- entry leaves -> next in order manages from that
  -- tick. Watcher never re-seats/re-lays mid-drag --
  -- ours or a peer's (frame.dragging, IDLE/IMOB shape):
  -- a signature change during a drag fights the
  -- cursor; it runs next tick after drop (lastSig and
  -- knownIds untouched while any piece is dragged).
  local acc, lastSig, knownIds = 0, nil, {}
  local lastSnap = {}
  local lastOwner = D.BarStripOwnerId(Registry())
  local function ManageStrip(r, gate)
    for _, e in ipairs(r) do
      if type(e.seat) == "function" then
        pcall(e.seat, gate)
      elseif e.id == "IDATA" then
        SeatOwn(gate)
      end
      -- Legacy entry without seat: seats itself from
      -- its own watcher (transition only).
    end
    -- One scale strip-wide: head scale wins drift.
    local nodes = Nodes(r)
    for _, chain in ipairs(D.BarStripChains(nodes)) do
      if #chain > 1 then
        local head = EntryById(r, chain[1])
        if head and head.frame then
          local hs = head.frame:GetScale()
          for _, id in ipairs(chain) do
            local e = EntryById(r, id)
            if e and e.frame and math.abs(
                e.frame:GetScale() - hs) > 0.001 then
              ApplyStripScale(head, hs)
              break
            end
          end
        end
      end
    end
    LayoutStrip()
  end
  barFrame:SetScript("OnUpdate", function(self)
    if self.dragging then DragUpdate(self) end
  end)
  ev:SetScript("OnUpdate", function(_, elapsed)
    if barFrame.dragging then return end
    acc = acc + (elapsed or 0)
    if acc < 0.25 then return end
    acc = 0
    RefreshBarText()
    local r = Registry()
    for _, e in ipairs(r) do
      if e.frame and e.frame.dragging then return end
    end
    local parts = {}
    for _, e in ipairs(r) do
      parts[#parts + 1] = tostring(e.id)
        .. (EntryShown(e) and ":1" or ":0")
        .. ":" .. tostring(e.frame
          and type(e.frame.stripAnchor) == "table"
          and e.frame.stripAnchor.id or nil)
        .. ":" .. tostring(e.frame
          and e.frame.stripSide or nil)
        .. ":" .. (EntrySnapOn(e) and "1" or "0")
        .. ":" .. string.format("%.3f",
          e.frame and e.frame:GetScale() or 1)
    end
    local sig = table.concat(parts, "|")
    local owner = D.BarStripOwnerId(r)
    if sig ~= lastSig or owner ~= lastOwner then
      -- First tick included (reload race, Thaxtin live
      -- 2026-12-30, IGOLD identical fix): every bar
      -- inits inside the 0.25s watcher window, so a
      -- peer that registered after us is already
      -- standing at our first tick. Skipping that tick
      -- marked it known and the pending saved claim
      -- never seated -- strip position lost on reload.
      -- Gate is the empty known set then, so
      -- BarSeatGate seats pending claims; a deliberate
      -- detach before first tick already cleared its
      -- claim in SaveOwn.
      -- Combat: do not consume the signature/known set
      -- (copied IMOB Bar.lua watcher). A neighbour
      -- registering, flipping Snap on, or owner changing
      -- during combat was swallowed for good -- pending
      -- saved seat never retried after regen, placement
      -- lost. Next tick after combat retries same gate.
      if InCombat() then return end
      local nowSnap = {}
      for _, e in ipairs(r) do
        nowSnap[e.id] = EntrySnapOn(e)
      end
      local gate = D.BarWatcherGate(knownIds, lastSnap,
        nowSnap)
      lastSig, lastOwner = sig, owner
      if owner == "IDATA" then
        ManageStrip(r, gate)
      else
        -- Non-owner: seat only our own pending saved
        -- claim; layout stays the owner's write,
        -- pre-snap stays the owner's call.
        local db = D.DB()
        if db.barPrev or db.barNext
            or db.barSlotPrev or db.barSlotNext then
          SeatOwn(gate)
        end
      end
      knownIds = {}
      for _, e in ipairs(r) do knownIds[e.id] = true end
      lastSnap = nowSnap
    end
  end)
  barInitialized = true
end

-- Snap tick (Thaxtin amendment): OFF detaches the bar
-- (strip closes the gap), it drags loose alone and never
-- snaps; the old slot is remembered. ON re-snaps into
-- the old spot when its neighbour stands, else onto the
-- strip end. Combat defers the rearrangement.
function D.ApplyBarSnap()
  if not barEntry then return end
  if InCombat() then pendingLayout = true return end
  local db = D.DB()
  local reg = Registry()
  if db.barSnap == false then
    RefreshOwnLinks(reg)
    if ownPrev or ownNext then
      db.barSlotPrev, db.barSlotNext =
        ownPrev, ownNext
    end
    local nodes = Nodes(reg)
    D.BarStripDetach(nodes, "IDATA")
    ApplyNodes(reg, nodes)
    PinStaleChainHeads(reg, nodes)
    RequestLayout()
    SaveAll(reg)
  else
    if not SeatOwn(true) then
      -- Old neighbour absent: strip end fallback, only
      -- from loose -- append-end would tear a one-side
      -- seated piece off its standing link.
      RefreshOwnLinks(reg)
      local nodes = Nodes(reg)
      if ownPrev == nil and ownNext == nil
          and D.BarStripAppendEnd(nodes, "IDATA") then
        ApplyNodes(reg, nodes)
        local chain = ChainOf(reg, "IDATA")
        local head = EntryById(reg, chain[1])
        if head and head.frame then
          ApplyStripScale(barEntry, head.frame:GetScale())
        end
        RequestLayout()
      end
    end
    SaveAll(reg)
  end
end

-- Scale entry point (panel slider): whole strip when
-- snapped, alone when loose; combat locked.
function D.SetBarScale(scale)
  scale = D.ClampBarScale(scale)
  D.DB().barScale = scale
  if barEntry and InCombat() then
    pendingLayout = true
  elseif barEntry then
    ApplyStripScale(barEntry, scale)
    local reg = Registry()
    SaveChain(reg, ChainOf(reg, "IDATA"))
    SaveOwn()
  end
  if D.RefreshPanel then D.RefreshPanel() end
end

-- Factory RESET: fresh defaults (shown, scale 1, never
-- arranged) re-seat without a reload.
function D.ResetBarAfterFactoryReset()
  if not barFrame then return end
  local reg = Registry()
  local nodes = Nodes(reg)
  D.BarStripDetach(nodes, "IDATA")
  ApplyNodes(reg, nodes)
  barFrame:SetScale(1)
  PlaceOwn()
  RefreshBarText()
  D.ApplyBarVisibility()
  SeatOwn(true)
  RequestLayout()
  SaveAll(reg)
end
