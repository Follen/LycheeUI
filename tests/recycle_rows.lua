-- Run in a fresh Lua 5.1 process, optionally against an extracted build.
local S=dofile("tests/stubs.lua");S.Install()
local dir=(arg[1] or ".").."/"
local xml=assert(io.open(dir.."embeds.xml"))
local ns={}
for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do
 assert(loadfile(dir..file))("LibraryTest",ns)
end
xml:close()
local Library=ns.LycheeUI
local checks = 0
local function check(cond, msg)
 checks = checks + 1
 assert(cond, msg)
end
local function near(a, b, msg)
 check(math.abs(a - b) < 1e-6, (msg or "near") .. " (" .. tostring(a) .. " vs " .. tostring(b) .. ")")
end
local function rowY(row)
 local p, a, b, _, y = row:GetPoint()
 check(p == "TOPLEFT", "row anchor must stay TOPLEFT")
 return type(a) == "number" and b or y
end
local function makeKeys(n)
 local keys, labels = {}, {}
 for i = 1, n do
  keys[i] = i
  labels[i] = "Row " .. i
 end
 return keys, labels
end

-- 1. Opt-out baseline vs opt-in recycleRows=true & C.VirtualList on 100 forward + 100 reverse moves.
do
 local ctx = Library:CreateContext({reducedMotion = true})
 local parent = CreateFrame("Frame", nil, UIParent); parent:SetSize(500, 500)
 local keys, labels = makeKeys(1000)

 local function verifyWindow(list, offset, visible, rowHeight, pixelOffset)
  local expectedPixel = pixelOffset or offset * rowHeight
  near(list.pixelOffset, expectedPixel, "pixelOffset")
  check(list.offset == offset, "integer offset")
  near(list.clip:GetVerticalScroll(), expectedPixel - offset * rowHeight, "clip vertical scroll")
  local h = list:GetHeight()
  for i = 1, #list.rows do
   local row = list.rows[i]
   local absIndex = offset + i
   local wantKey = i <= visible and keys[absIndex] or nil
   check(row.key == wantKey, "slot " .. i .. " key mismatch at offset " .. offset)
   near(rowY(row), -(i - 1) * rowHeight, "slot " .. i .. " anchor Y")
   check(row:IsShown() == (wantKey ~= nil), "slot " .. i .. " shown")
   if wantKey ~= nil then
    check(row.title:GetText() == labels[wantKey], "slot " .. i .. " text")
    check(row.alternate:IsShown() == (list.alternateRows ~= false and absIndex % 2 == 0), "slot " .. i .. " alternate parity")
    check(row.selected:IsShown() == (wantKey == list.selectedKey), "slot " .. i .. " selection")
    local top = (absIndex - 1) * rowHeight - expectedPixel
    local body = row:GetHeight()
    local expA = math.min(body, math.max(0, -top))
    local expB = math.min(body - expA, math.max(0, top + body - h))
    local l, r, a, b = row:GetHitRectInsets()
    near(l, 0); near(r, 0); near(a, expA, "hit top inset"); near(b, expB, "hit bottom inset")
    check(row:IsMouseEnabled() == (expA + expB < body), "slot " .. i .. " mouseEnabled")
   else
    check(not row:IsMouseEnabled(), "unused slot mouse disabled")
   end
  end
 end

 -- 1a. Default C.List (unspecified recycleRows) preserves exact 20101 behavior (1100 paints / 100 moves).
 local basePaints = 0
 local base = ctx.C.List(parent, 344, 400, 40)
 check(base.recycleRows == false, "default C.List leaves recycleRows disabled")
 local baseFirstRow = base.rows[1]
 base:SetItems(keys, function(row, k) basePaints = basePaints + 1; ctx:SetText(row.title, labels[k]) end)
 check(basePaints == 11 and #base.rows == 12, "baseline initial render")
 -- Warm lazy row.alternate panels (matching profile-20101 steady-state).
 base:SetPixelOffset(40, false); base:SetPixelOffset(0, false)
 basePaints = 0
 local baseNodes = #S.nodes
 for step = 1, 100 do
  base:SetPixelOffset(step * 40, false)
  verifyWindow(base, step, 11, 40)
 end
 check(basePaints == 1100 and #S.nodes == baseNodes and base.rows[1] == baseFirstRow, "default C.List keeps 1100 paints, 0 warm UI objects, and static rows order")
 base:Release()

 -- 1b. Opt-in C.List(..., {recycleRows=true}): 100 paints forward, 100 paints reverse, physical rotation verified.
 local paints = 0
 local list = ctx.C.List(parent, 344, 400, 40, nil, nil, {recycleRows = true})
 check(list.recycleRows == true, "opt-in sets recycleRows")
 local function paint(row, k) paints = paints + 1; ctx:SetText(row.title, labels[k]) end
 list:SetItems(keys, paint)
 check(paints == 11 and #list.rows == 12, "recycle initial render")
 verifyWindow(list, 0, 11, 40)

 -- Verify physical identity rotation on forward +1 step.
 local snap = {}
 for i = 1, 12 do snap[i] = list.rows[i] end
 paints = 0
 local coldNodes = #S.nodes
 list:SetPixelOffset(40, false)
 check(paints == 1, "single forward row move paints only 1 entering row")
 for i = 1, 10 do check(list.rows[i] == snap[i + 1], "forward overlap kept physical row " .. i) end
 check(list.rows[11] == snap[1], "evicted top row recycled into bottom entering slot")
 check(list.rows[12] == snap[12], "spare row untouched")
 verifyWindow(list, 1, 11, 40)

 -- Complete 100 forward steps total (lazy alternate panels materialize at most once per odd row).
 for step = 2, 100 do
  list:SetPixelOffset(step * 40, false)
  verifyWindow(list, step, 11, 40)
 end
 check(paints == 100 and #S.nodes <= coldNodes + 42, "100 forward moves = 100 paints and bounded lazy panel materialization")

 -- 100 reverse steps back to 0 (warm steady-state: strictly 0 added native UI objects).
 local beforeNodes = #S.nodes
 paints = 0
 local revSnap = {}
 for i = 1, 12 do revSnap[i] = list.rows[i] end
 list:SetPixelOffset(99 * 40, false)
 check(paints == 1, "single reverse row move paints only 1 entering row")
 check(list.rows[1] == revSnap[11], "evicted bottom row recycled into top entering slot")
 for i = 2, 11 do check(list.rows[i] == revSnap[i - 1], "reverse overlap kept physical row " .. i) end
 verifyWindow(list, 99, 11, 40)
 for step = 98, 0, -1 do
  list:SetPixelOffset(step * 40, false)
  verifyWindow(list, step, 11, 40)
 end
 check(paints == 100 and #S.nodes == beforeNodes, "100 reverse moves = 100 paints and 0 warm native allocations")

 -- 100 warm forward steps: strictly 0 added native UI objects.
 paints = 0
 for step = 1, 100 do
  list:SetPixelOffset(step * 40, false)
  verifyWindow(list, step, 11, 40)
 end
 check(paints == 100 and #S.nodes == beforeNodes, "100 warm forward moves = 100 paints and 0 native allocations")
 list:SetPixelOffset(0, false)

 -- 1c. Multi-row overlap moves (+3, -3, +10, -10) and big jumps (+50, -50).
 paints = 0
 list:SetPixelOffset(3 * 40, false)
 check(paints == 3, "+3 overlap move paints 3 entering rows")
 verifyWindow(list, 3, 11, 40)

 paints = 0
 list:SetPixelOffset(0, false)
 check(paints == 3, "-3 overlap move paints 3 entering rows")
 verifyWindow(list, 0, 11, 40)

 local keptLast = list.rows[11]
 paints = 0
 list:SetPixelOffset(10 * 40, false)
 check(paints == 10 and list.rows[1] == keptLast, "+10 max-overlap move keeps 1 row and paints 10")
 verifyWindow(list, 10, 11, 40)

 local keptFirst = list.rows[1]
 paints = 0
 list:SetPixelOffset(0, false)
 check(paints == 10 and list.rows[11] == keptFirst, "-10 max-overlap move keeps 1 row and paints 10")
 verifyWindow(list, 0, 11, 40)

 paints = 0
 list:SetPixelOffset(50 * 40, false)
 check(paints == 11, "big forward jump paints full visible window")
 verifyWindow(list, 50, 11, 40)

 paints = 0
 list:SetPixelOffset(0, false)
 check(paints == 11, "big reverse jump paints full visible window")
 verifyWindow(list, 0, 11, 40)
 list:Release()

 -- 1d. C.VirtualList shorthand defaults recycleRows=true, preserves options without mutating caller table, honors opt-out.
 local callerOpts = {initializeRow = function(row) row._tag = "init" end}
 local vlist = ctx.C.VirtualList(parent, 344, 400, 40, nil, nil, callerOpts)
 check(vlist.recycleRows == true and callerOpts.recycleRows == nil, "VirtualList enables recycleRows without mutating options")
 check(vlist.rows[1]._tag == "init", "VirtualList preserves caller options")
 local vpaints = 0
 vlist:SetItems(keys, function(row, k) vpaints = vpaints + 1; ctx:SetText(row.title, labels[k]) end)
 vpaints = 0
 for step = 1, 20 do vlist:SetPixelOffset(step * 40, false) end
 check(vpaints == 20, "VirtualList recycles rows on scroll")
 vlist:Release()

 local optedOut = ctx.C.VirtualList(parent, 344, 400, 40, nil, nil, {recycleRows = false})
 check(optedOut.recycleRows == false, "VirtualList honors explicit recycleRows=false")
 optedOut:Release()
 ctx:Hide()
end

-- 2. Fractional scroll (within-row, cross-row forward/reverse) and animated scroll.
do
 local ctx = Library:CreateContext({reducedMotion = false})
 local parent = CreateFrame("Frame", nil, UIParent); parent:SetSize(400, 400)
 local keys, labels = makeKeys(30)
 local paints = 0
 local list = ctx.C.List(parent, 240, 100, 40, nil, nil, {recycleRows = true})
 -- height=100, rowHeight=40 => capacity=3, visible=4, pool=5
 list:SetItems(keys, function(row, k) paints = paints + 1; ctx:SetText(row.title, labels[k]) end)
 check(paints == 4, "fractional fixture initial paints")

 -- Within-row fractional scroll: 0 -> 15 -> 39 (0 paints).
 paints = 0
 list:SetPixelOffset(15, false)
 check(paints == 0 and list.offset == 0 and list.clip:GetVerticalScroll() == 15, "fractional within-row 15px = 0 paints")
 local _, _, topA, topB = list.rows[1]:GetHitRectInsets()
 near(topA, 15, "row 1 top clipped 15px"); near(topB, 0)
 local _, _, thirdA, thirdB = list.rows[3]:GetHitRectInsets()
 near(thirdA, 0); near(thirdB, 5, "row 3 bottom clipped 5px")
 check(not list.rows[4]:IsMouseEnabled(), "row 4 completely below viewport disabled")

 list:SetPixelOffset(39, false)
 check(paints == 0 and list.offset == 0, "fractional within-row 39px = 0 paints")
 check(list.rows[1]:IsMouseEnabled() and select(3, list.rows[1]:GetHitRectInsets()) == 39, "1px top sliver clickable")
 check(list.rows[4]:IsMouseEnabled() and select(4, list.rows[4]:GetHitRectInsets()) == 21, "bottom partial row becomes clickable")

 -- Cross-row fractional scroll forward: 39 -> 55 (offset 0 -> 1, remainder 15).
 local kept2 = list.rows[2]
 paints = 0
 list:SetPixelOffset(55, false)
 check(paints == 1 and list.offset == 1 and list.rows[1] == kept2 and list.rows[1].key == 2, "cross-row fractional forward = 1 paint")
 near(list.clip:GetVerticalScroll(), 15, "cross-row remainder 15")
 near(select(3, list.rows[1]:GetHitRectInsets()), 15, "kept top row hit rect updated")
 near(select(4, list.rows[3]:GetHitRectInsets()), 5, "kept bottom partial row hit rect updated")
 check(not list.rows[4]:IsMouseEnabled(), "newly entering overscan row disabled")

 -- Cross-row fractional scroll reverse: 55 -> 39.5 (offset 1 -> 0, remainder 39.5).
 paints = 0
 list:SetPixelOffset(39.5, false)
 check(paints == 1 and list.offset == 0 and list.rows[1].key == 1, "cross-row fractional reverse = 1 paint")
 near(list.clip:GetVerticalScroll(), 39.5, "reverse fractional remainder 39.5")
 near(select(3, list.rows[1]:GetHitRectInsets()), 39.5, "0.5px top sliver hit rect")
 check(list.rows[1]:IsMouseEnabled(), "0.5px top sliver remains mouse-enabled")

 -- Animated scroll across 2 rows (0 -> 80) paints only when crossing row boundaries.
 list:SetPixelOffset(0, false)
 paints = 0
 list:SetPixelOffset(80, true)
 for _ = 1, 20 do ctx.Motion:Tick(0.01) end
 check(paints == 2 and list.offset == 2 and list.rows[1].key == 3, "animated 2-row scroll paints only 2 entering rows")
 list:Release()
 ctx:Hide()
end

-- 3. Partial last page & short lists (forward into bottom, reverse back out, shorter than viewport).
do
 local released = {}
 local ctx = Library:CreateContext({reducedMotion = true, onRowRelease = function(row) released[#released + 1] = row end})
 local parent = CreateFrame("Frame", nil, UIParent); parent:SetSize(400, 500)
 local keys, labels = makeKeys(15)
 local paints = 0
 local list = ctx.C.List(parent, 300, 400, 40, nil, nil, {recycleRows = true})
 list:SetItems(keys, function(row, k) paints = paints + 1; ctx:SetText(row.title, labels[k]) end)
 -- Jump to offset 4 (shows 5..15, full 11 rows).
 list:SetPixelOffset(4 * 40, false)
 check(list.rows[1].key == 5 and list.rows[11].key == 15 and list.rows[11]:IsShown(), "pre-bottom full page")

 -- Scroll forward 1 to exact bottom (offset 5: shows 6..15, slot 11 empty & hidden).
 local evicted = list.rows[1]
 paints = 0; released = {}
 list:SetPixelOffset(5 * 40, false)
 check(paints == 0, "scrolling into partial last page paints 0 rows")
 check(list.rows[1].key == 6 and list.rows[10].key == 15, "last 10 items retained")
 check(list.rows[11] == evicted and list.rows[11].key == nil and not list.rows[11]:IsShown(), "evicted row hidden in empty bottom slot")
 check(#released == 1 and released[1] == evicted, "evicted row fires onRowRelease")

 -- Scroll reverse 1 back to offset 4 (empty slot 11 rotates to slot 1, paints item 5).
 paints = 0
 list:SetPixelOffset(4 * 40, false)
 check(paints == 1 and list.rows[1] == evicted and list.rows[1].key == 5 and list.rows[1]:IsShown(), "scrolling back from partial last page paints only re-entering row 5")
 check(list.rows[2].key == 6 and list.rows[11].key == 15, "existing 10 rows retained on reverse")

 -- Short list (5 items, visible=4, delta=+2 and -2).
 local short = ctx.C.List(parent, 200, 100, 40, nil, nil, {recycleRows = true})
 local spaints = 0
 short:SetItems({1, 2, 3, 4, 5}, function(row, k) spaints = spaints + 1; ctx:SetText(row.title, tostring(k)) end)
 spaints = 0
 short:SetPixelOffset(80, false) -- offset 2: shows 3,4,5 and hides slot 4
 check(spaints == 1 and short.rows[1].key == 3 and short.rows[3].key == 5 and short.rows[4].key == nil and not short.rows[4]:IsShown(), "short list +2 move paints only item 5")
 spaints = 0
 short:SetPixelOffset(0, false) -- offset 0: shows 1,2,3,4
 check(spaints == 2 and short.rows[1].key == 1 and short.rows[2].key == 2 and short.rows[3].key == 3 and short.rows[4].key == 4, "short list -2 move paints only 1 and 2")

 -- Fitting list (shorter than viewport): scroll is no-op.
 short:SetItems({1, 2}, function(row, k) spaints = spaints + 1; ctx:SetText(row.title, tostring(k)) end)
 spaints = 0
 short:SetPixelOffset(100, false)
 check(spaints == 0 and short.pixelOffset == 0 and short.rows[1].key == 1 and short.rows[2].key == 2 and not short.rows[3]:IsShown(), "fitting list ignores scroll")
 list:Release(); short:Release()
 ctx:Hide()
end

-- 4. Duplicate IDs and reordered IDs.
do
 local released = 0
 local ctx = Library:CreateContext({reducedMotion = true, onRowRelease = function() released = released + 1 end})
 local parent = CreateFrame("Frame", nil, UIParent); parent:SetSize(400, 400)
 local dupes = {}
 for i = 1, 40 do dupes[i] = "DUP" end
 local paints = 0
 local list = ctx.C.List(parent, 240, 120, 40, nil, nil, {recycleRows = true})
 -- height=120, rowHeight=40 => capacity=3, visible=4
 list:SetItems(dupes, function(row, k) paints = paints + 1; ctx:SetText(row.title, k) end)
 check(paints == 4, "duplicate initial render")
 check(not list.rows[1].alternate:IsShown() and list.rows[2].alternate:IsShown() and not list.rows[3].alternate:IsShown() and list.rows[4].alternate:IsShown(), "duplicate initial parity")

 -- Press row 1 (index 1, key "DUP"), then scroll forward 1: row 1 rotates to slot 4 (index 5, key "DUP").
 -- Even though key is still "DUP", index changed (1 -> 5), so it MUST release, cancel press, and repaint!
 local oldFirst = list.rows[1]
 local keptSecond = list.rows[2]
 list.clip.mouseOver = true
 oldFirst:Fire("OnMouseDown", "LeftButton")
 paints = 0; released = 0
 list:SetPixelOffset(40, false)
 check(paints == 1, "duplicate forward 1-row move paints ONLY entering row")
 check(list.rows[1] == keptSecond and list.rows[4] == oldFirst, "duplicate rows rotated")
 check(released == 1, "evicted duplicate row still fires onRowRelease")
 check(oldFirst.pressCancelled == true, "evicted duplicate row cancels stale press")
 check(list.rows[1].alternate:IsShown() and not list.rows[2].alternate:IsShown() and list.rows[3].alternate:IsShown() and not list.rows[4].alternate:IsShown(), "duplicate parity preserved across scroll")

 -- Big jump on all-duplicate list MUST release and repaint every visible row!
 paints = 0; released = 0
 list:SetPixelOffset(20 * 40, false)
 check(paints == 4 and released == 4, "big jump on duplicate keys releases and repaints all visible rows")

 -- Reordered IDs via SetItems and changedKeys after rotation.
 local ids = {1, 2, 3, 4, 5, 6, 7, 8}
 local labels = {}
 for i = 1, 8 do labels[i] = "L" .. i end
 local function paintLabeled(row, k) paints = paints + 1; ctx:SetText(row.title, labels[k]) end
 list:SetPixelOffset(0, false)
 list:SetItems(ids, paintLabeled)
 list:SetPixelOffset(40, false) -- offset 1: shows 2,3,4,5
 paints = 0
 labels[3] = "L3-updated"
 list:SetItems(ids, paintLabeled, {[3] = true})
 check(paints == 1 and list.rows[2].key == 3 and list.rows[2].title:GetText() == "L3-updated", "changedKeys works after rotation")

 -- Reorder items via SetItems with empty changedKeys must rebind changed slots.
 paints = 0
 list:SetItems({1, 3, 2, 4, 5, 6, 7, 8}, paintLabeled, {})
 check(paints == 2 and list.rows[1].key == 3 and list.rows[2].key == 2 and list.rows[3].key == 4, "reordered SetItems rebinds only swapped slots")

 -- In-place mutation of ids table before scroll detects changed key on overlapped slot.
 local mutable = {10, 20, 30, 40, 50, 60}
 local mlabels = {[10] = "10", [20] = "20", [30] = "30", [40] = "40", [50] = "50", [60] = "60", [99] = "99"}
 list:SetPixelOffset(0, false)
 list:SetItems(mutable, function(row, k) paints = paints + 1; ctx:SetText(row.title, mlabels[k]) end)
 mutable[2] = 99
 paints = 0
 list:SetPixelOffset(40, false)
 check(paints == 2 and list.rows[1].key == 99 and list.rows[1].title:GetText() == "99" and list.rows[4].key == 50, "in-place ids mutation repaints mutated overlapped slot too")
 list:Release()
 ctx:Hide()
end

-- 5. Real callbacks, stale press cancellation, hover/tooltip release, and menu closure.
do
 local leaveCount, releaseCount = 0, 0
 local leftRows, releasedRows = {}, {}
 local selectedLog, hoveredLog = {}, {}
 local ctx
 ctx = Library:CreateContext({
  reducedMotion = true,
  onRowLeave = function(row) leaveCount = leaveCount + 1; leftRows[#leftRows + 1] = row end,
  onRowRelease = function(row) releaseCount = releaseCount + 1; releasedRows[#releasedRows + 1] = row end,
 })
 local parent = CreateFrame("Frame", nil, UIParent); parent:SetSize(500, 500)
 local tip = ctx.C.Tooltip(parent, 180)
 ctx.options.onRowLeave = function(row) leaveCount = leaveCount + 1; leftRows[#leftRows + 1] = row; tip:LeaveOwner(row) end
 ctx.options.onRowRelease = function(row) releaseCount = releaseCount + 1; releasedRows[#releasedRows + 1] = row; tip:LeaveOwner(row) end

 local list = ctx.C.List(parent, 300, 160, 40, function(key, button, row)
  selectedLog[#selectedLog + 1] = {key = key, button = button, row = row}
 end, function(row, key)
  hoveredLog[#hoveredLog + 1] = {row = row, key = key}
  tip:SetOwner(row, "ANCHOR_TOP"); tip:AddLine("Tip " .. tostring(key)); tip:Show()
 end, {recycleRows = true})
 list.clip.mouseOver = true
 local keys = makeKeys(40)
 list:SetItems(keys, function(row, k) ctx:SetText(row.title, "Item " .. k) end)

 -- 5a. Real click before scroll, after forward scroll, and after reverse scroll.
 list.rows[2]:Fire("OnMouseDown", "LeftButton")
 list.rows[2]:Fire("OnMouseUp", "LeftButton")
 list.rows[2]:Fire("OnClick", "LeftButton")
 check(#selectedLog == 1 and selectedLog[1].key == 2 and selectedLog[1].row == list.rows[2] and list.selectedKey == 2, "real onSelect before scroll")

 list:SetPixelOffset(40, false) -- offset 1: rows[2] is key 3
 list.rows[2]:Fire("OnMouseDown", "RightButton")
 list.rows[2]:Fire("OnMouseUp", "RightButton")
 list.rows[2]:Fire("OnClick", "RightButton")
 check(#selectedLog == 2 and selectedLog[2].key == 3 and selectedLog[2].button == "RightButton" and list.selectedKey == 3, "real onSelect after forward scroll")

 list:SetPixelOffset(0, false) -- offset 0: rows[1] is key 1
 list.rows[1]:Fire("OnMouseDown", "LeftButton")
 list.rows[1]:Fire("OnMouseUp", "LeftButton")
 list.rows[1]:Fire("OnClick", "LeftButton")
 check(#selectedLog == 3 and selectedLog[3].key == 1 and list.selectedKey == 1, "real onSelect after reverse scroll")

 -- 5b. Stale press on EVICTED row is cancelled.
 local evicted = list.rows[1]
 evicted:Fire("OnMouseDown", "LeftButton")
 list:SetPixelOffset(40, false)
 evicted:Fire("OnMouseUp", "LeftButton")
 evicted:Fire("OnClick", "LeftButton")
 check(#selectedLog == 3 and list.selectedKey == 1, "evicted row stale press cancelled")

 -- 5c. Stale press on KEPT row (moved beneath cursor) is cancelled; fresh click after scroll succeeds.
 local kept = list.rows[2] -- currently key 3
 kept:Fire("OnMouseDown", "LeftButton")
 list:SetPixelOffset(80, false) -- kept rotates to rows[1], still key 3
 check(list.rows[1] == kept and kept.key == 3, "kept row rotated to slot 1")
 kept:Fire("OnMouseUp", "LeftButton")
 kept:Fire("OnClick", "LeftButton")
 check(#selectedLog == 3 and list.selectedKey == 1, "kept row stale press cancelled on row move")
 kept:Fire("OnMouseDown", "LeftButton")
 kept:Fire("OnMouseUp", "LeftButton")
 kept:Fire("OnClick", "LeftButton")
 check(#selectedLog == 4 and selectedLog[4].key == 3 and list.selectedKey == 3, "fresh click on kept row works after cancellation")

 -- 5d. Stale press on FRACTIONAL scroll (delta==0) is cancelled.
 local fracRow = list.rows[2] -- key 4
 fracRow:Fire("OnMouseDown", "LeftButton")
 list:SetPixelOffset(95, false) -- offset still 2, pixelOffset moved 80 -> 95
 fracRow:Fire("OnMouseUp", "LeftButton")
 fracRow:Fire("OnClick", "LeftButton")
 check(#selectedLog == 4 and list.selectedKey == 3, "fractional scroll cancels stale press")

 -- 5e. Hover & tooltip release on KEPT row moving beneath cursor (even if stub keeps mouseOver=true).
 list:SetPixelOffset(0, false)
 local hoverKept = list.rows[2] -- key 2
 hoverKept.mouseOver = true
 hoverKept:Fire("OnEnter")
 check(hoverKept._inside and hoverKept.hover:IsShown() and tip:IsOwned(hoverKept), "tooltip active on hovered row")
 leaveCount = 0
 list:SetPixelOffset(40, false) -- hoverKept rotates to rows[1]
 check(list.rows[1] == hoverKept and not hoverKept._inside and not hoverKept.hover:IsShown() and not tip:IsShown() and leaveCount == 1, "kept row releases hover and tooltip when moved beneath cursor")
 hoverKept.mouseOver = false

 -- 5f. Hover & tooltip release on EVICTED row.
 local hoverEvict = list.rows[1] -- key 2
 hoverEvict.mouseOver = true
 hoverEvict:Fire("OnEnter")
 check(hoverEvict._inside and tip:IsOwned(hoverEvict), "tooltip active on row about to be evicted")
 releaseCount = 0
 list:SetPixelOffset(80, false) -- hoverEvict evicted to bottom slot
 check(not hoverEvict._inside and not hoverEvict.hover:IsShown() and not tip:IsShown() and releaseCount == 1, "evicted row releases hover and tooltip")
 hoverEvict.mouseOver = false

 -- 5g. Menu closure on kept row, evicted row, list anchor, fractional scroll; unrelated menu stays open.
 local entries = {{value = 1, label = "One"}, {value = 2, label = "Two"}}
 local keptMenuRow = list.rows[2]
 ctx:OpenMenu(keptMenuRow, entries)
 check(ctx:IsMenuOpen(keptMenuRow), "menu opened on kept row")
 list:SetPixelOffset(120, false)
 check(not ctx:IsMenuOpen(), "menu anchored to kept row closes on row move")

 local fracMenuRow = list.rows[2]
 ctx:OpenMenu(fracMenuRow, entries)
 check(ctx:IsMenuOpen(fracMenuRow), "menu opened for fractional scroll")
 list:SetPixelOffset(132, false)
 check(not ctx:IsMenuOpen(), "menu anchored to kept row closes on fractional scroll")

 local evictMenuRow = list.rows[1]
 ctx:OpenMenu(evictMenuRow, entries)
 list:SetPixelOffset(160, false)
 check(not ctx:IsMenuOpen(), "menu anchored to evicted row closes on row move")

 ctx:OpenMenu(list, entries)
 list:SetPixelOffset(200, false)
 check(not ctx:IsMenuOpen(), "menu anchored to list closes on scroll")

 local unrelatedTrigger = ctx.C.Button(parent, "Trigger", 100)
 ctx:OpenMenu(unrelatedTrigger, entries)
 list:SetPixelOffset(240, false)
 check(ctx:IsMenuOpen(unrelatedTrigger), "unrelated open menu stays open when list scrolls")
 ctx:CloseMenu()
 list:Release()
 ctx:Hide()
end

-- 6. Selection, selectionMotion indicator, row.symbol, and keyboard/direct offset navigation.
do
 local ctx = Library:CreateContext({reducedMotion = true})
 local parent = CreateFrame("Frame", nil, UIParent); parent:SetSize(400, 400)
 local keys, labels = makeKeys(40)
 local paints = 0
 local list = ctx.C.List(parent, 260, 120, 40, nil, nil, {recycleRows = true})
 list:SetRowInitializer(function(row) row.symbol = ctx.C.Glyph(row, "book", 20) end)
 list:SetItems(keys, function(row, k) paints = paints + 1; ctx:SetText(row.title, labels[k]) end)

 -- Select(2, false) then scroll so key 2 stays kept: selection & symbol stay intact with 1 paint.
 list:Select(2, false)
 check(list.rows[2].selected:IsShown() and not list.rows[2].symbol.texture:IsDesaturated(), "selected row active")
 paints = 0
 list:SetPixelOffset(40, false)
 check(paints == 1 and list.rows[1].key == 2 and list.rows[1].selected:IsShown() and not list.rows[1].symbol.texture:IsDesaturated(), "kept selected row keeps selection & symbol")

 -- Select(4, true) causes small scroll (+2 rows): kept row 2 deselects, kept row 4 selects, only 2 entering rows paint!
 paints = 0
 list:Select(4, true)
 check(paints == 2 and list.offset == 3 and list.rows[1].key == 4, "Select(locate) small scroll paints only entering rows")
 check(list.rows[1].selected:IsShown() and not list.rows[1].symbol.texture:IsDesaturated(), "newly selected kept row updates presentation")
 for i = 2, 4 do check(not list.rows[i].selected:IsShown() and list.rows[i].symbol.texture:IsDesaturated(), "other rows remain unselected") end

 -- Direct keyboard/page offset navigation (`list.offset = ...; list:Refresh(true)`).
 paints = 0
 list.offset = 4
 list:Refresh(true)
 check(paints == 1 and list.offset == 4 and list.pixelOffset == 160 and list.rows[1].key == 5, "direct offset + Refresh(true) recycles rows")

 -- selectionMotion floating indicator follows kept row, hides when offscreen, returns when back onscreen.
 list:SetStyle({selectionMotion = true})
 list:SetPixelOffset(0, false)
 list:Select(3, false)
 check(list.indicator:IsShown(), "indicator starts shown on row 3")
 near(rowY(list.indicator), -80, "indicator starts on row 3 (y=-80)")
 paints = 0
 list:SetPixelOffset(40, false) -- row 3 moves to slot 2 (y=-40)
 check(paints == 1 and list.indicator:IsShown(), "indicator stays shown on forward scroll")
 near(rowY(list.indicator), -40, "indicator follows kept row on forward scroll")
 list:SetPixelOffset(120, false) -- offset 3: rows are 4..7, key 3 offscreen
 check(not list.indicator:IsShown(), "indicator clears when selected row scrolls offscreen")
 paints = 0
 list:SetPixelOffset(80, false) -- offset 2: key 3 re-enters at slot 1 (y=0)
 check(paints == 1 and list.indicator:IsShown(), "indicator restores when selected row scrolls back onscreen")
 near(rowY(list.indicator), 0, "indicator restores at slot 1 (y=0)")
 list:Release()
 ctx:Hide()
end

-- 7. Viewport changes, SetRowHeight, PatchContent, RefreshKeys, Clear & Release memory safety.
do
 local ctx = Library:CreateContext({reducedMotion = true})
 local parent = CreateFrame("Frame", nil, UIParent); parent:SetSize(400, 500)
 local keys, labels = makeKeys(50)
 local paints, inits = 0, 0
 local list = ctx.C.List(parent, 260, 120, 40, nil, nil, {recycleRows = true})
 list:SetRowInitializer(function(row) inits = inits + 1; row.badge = ctx.C.Text(row, "") end)
 local function paint(row, k) paints = paints + 1; ctx:SetText(row.title, labels[k]); ctx:SetText(row.badge, "#" .. k) end
 list:SetItems(keys, paint)
 list:SetPixelOffset(3 * 40, false) -- offset 3, visible 4
 check(list.rows[1].key == 4 and list.rows[4].key == 7, "pre-resize scroll")

 -- Grow viewport 120 -> 200 (capacity 5, visible 6).
 list:SetViewport(200)
 check(#list.rows == 7 and inits == 7 and list.rows[1].key == 4 and list.rows[6].key == 9, "grown viewport binds 6 visible rows")
 paints = 0
 list:SetPixelOffset(4 * 40, false)
 check(paints == 1 and list.rows[1].key == 5 and list.rows[6].key == 10 and list.rows[6].badge:GetText() == "#10", "recycling works after viewport grow")

 -- Shrink viewport 200 -> 80 (capacity 2, visible 3).
 list:SetViewport(80)
 check(#list.rows == 7 and list.rows[3].key == 7 and list.rows[4].key == nil and not list.rows[4]:IsShown(), "shrunk viewport hides surplus slots")
 paints = 0
 list:SetPixelOffset(5 * 40, false)
 check(paints == 1 and #list.rows == 7 and inits == 7 and list.rows[1].key == 6 and list.rows[3].key == 8 and not list.rows[4]:IsShown(), "recycling works after viewport shrink")

 -- Grow back 80 -> 200 and cycle again (zero new row or native allocations once warm).
 list:SetViewport(200)
 check(#list.rows == 7 and inits == 7 and list.rows[1].key == 6 and list.rows[6].key == 11, "re-growing viewport reuses high-water pool")
 local nodesAfterGrow = #S.nodes
 list:SetViewport(80); list:SetPixelOffset(6 * 40, false); list:SetViewport(200)
 check(#S.nodes <= nodesAfterGrow + 14 and #list.rows == 7 and inits == 7, "repeated viewport shrink/grow allocates no extra rows")
 local warmResizeNodes = #S.nodes
 list:SetViewport(80); list:SetViewport(200)
 check(#S.nodes == warmResizeNodes, "warm shrink/grow allocates 0 native objects")
 for i = 1, #list.rows do near(rowY(list.rows[i]), -(i - 1) * 40, "anchors valid after resize cycle") end

 -- SetRowHeight stride change & subsequent scroll.
 list:SetRowHeight(50, 46)
 for i = 1, #list.rows do near(rowY(list.rows[i]), -(i - 1) * 50, "anchors match new stride") end
 local curOffset = list.offset
 paints = 0
 list:SetPixelOffset((curOffset + 1) * 50, false)
 check(paints == 1 and list.offset == curOffset + 1, "recycling resumes cleanly after SetRowHeight")

 -- PatchContent and RefreshKeys work on rotated rows.
 local visibleKey = list.rows[2].key
 labels[visibleKey] = "Patched!"
 paints = 0
 local patched = list:PatchContent({[visibleKey] = true, [999] = true}, paint)
 check(patched == 1 and paints == 1 and list.rows[2].title:GetText() == "Patched!", "PatchContent updates rotated row")
 labels[visibleKey] = "Refreshed!"
 paints = 0
 list:RefreshKeys({visibleKey}, function(a, b) return a == b end)
 check(paints == 1 and list.rows[2].title:GetText() == "Refreshed!", "RefreshKeys updates rotated row")

 -- Clear drops ids/render references and list remains reusable with recycling.
 local weak = setmetatable({}, {__mode = "v"})
 do
  local tempIds = {{id = 1}, {id = 2}, {id = 3}, {id = 4}, {id = 5}, {id = 6}, {id = 7}, {id = 8}}
  weak[1] = tempIds; weak[2] = tempIds[1]
  local tempRender = function(row, k) ctx:SetText(row.title, tostring(k.id)) end
  weak[3] = tempRender
  list:SetItems(tempIds, tempRender)
  list:SetPixelOffset(50, false)
  list:Clear()
 end
 collectgarbage("collect"); collectgarbage("collect")
 check(next(weak) == nil, "Clear releases recycle ids and render references")

 -- Reuse after Clear still recycles.
 list:SetPixelOffset(0, false)
 paints = 0
 list:SetItems(keys, paint)
 paints = 0
 list:SetPixelOffset(50, false)
 check(paints == 1 and list.rows[1].key == 2, "recycling works after Clear + SetItems")

 -- Release drops all references.
 list:Release()
 check(list.released and list._recycleIds == nil and list._recycleRender == nil, "Release clears recycle state")
 ctx:Hide()
end

-- 8. Variable-height, flowText, and elementTemplate/rowElementKey behavior on recycleRows=true list.
do
 local ui = Library:CreateContext({
  reducedMotion = true,
  elementDefaults = {
   fixedRow = {template = true, slotKinds = {root = "box", label = "text"}},
   tallRow = {template = true, slotKinds = {root = "box", label = "text"}},
  },
  elements = {
   fixedRow = {base = {label = {color = "text"}}},
   tallRow = {base = {root = {height = 50}}},
  },
 })
 local parent = CreateFrame("Frame", nil, UIParent); parent:SetSize(400, 400)
 local keys = makeKeys(30)

 -- 8a. Fixed elementTemplate + rowElementKey keeps recycling and exact index/element key.
 local epaints = 0
 local elemList = ui.C.List(parent, 240, 120, 40, nil, nil, {recycleRows = true})
 ui.C.Element(elemList, "rec.fixed", {rowTemplate = "fixedRow", rowElementKey = function(k, idx) return tostring(k) .. "@" .. tostring(idx) end})
 elemList:SetItems(keys, function(row, k) epaints = epaints + 1; ui:SetText(row.title, "E" .. k) end)
 epaints = 0
 elemList:SetPixelOffset(40, false)
 check(epaints == 1 and elemList.rows[1].key == 2 and elemList.rows[1]._lycheeListIndex == 2 and ui.elements[elemList.rows[1]].key == "2@2", "fixed elementTemplate recycles and preserves element key")
 check(elemList.rows[4].key == 5 and elemList.rows[4]._lycheeListIndex == 5 and ui.elements[elemList.rows[4]].key == "5@5", "entering elementTemplate row binds new element key")
 elemList:Release()

 -- 8b. Variable elementHeights falls back cleanly without rotation corruption.
 local tallList = ui.C.List(parent, 240, 120, 40, nil, nil, {recycleRows = true})
 ui.C.Element(tallList, "rec.tall", {rowTemplate = "tallRow"})
 tallList:SetItems(keys, function(row, k) ui:SetText(row.title, "T" .. k) end)
 tallList:SetPixelOffset(50, false)
 check(tallList.elementHeights and tallList.rows[1].key == 2 and tallList.rows[1]:GetHeight() == 50, "elementHeights variable list falls back cleanly")
 tallList:Release()

 -- 8c. SetRowHeightResolver falls back cleanly and restoring nil re-enables fixed recycling.
 local varList = ui.C.List(parent, 240, 120, 40, nil, nil, {recycleRows = true})
 local vpaints = 0
 varList:SetItems(keys, function(row, k) vpaints = vpaints + 1; ui:SetText(row.title, "V" .. k) end)
 varList:SetRowHeightResolver(function(k) return k % 2 == 0 and 60 or 30 end)
 varList:SetPixelOffset(30, false)
 check(varList.rows[1].key == 2 and varList.rows[1]:GetHeight() == 60, "rowHeightResolver variable list works on recycleRows list")
 varList:SetRowHeightResolver(nil)
 varList:SetPixelOffset(0, false)
 vpaints = 0
 varList:SetPixelOffset(40, false)
 check(vpaints == 1 and varList.rows[1].key == 2 and varList.rows[1]:GetHeight() == 40, "clearing rowHeightResolver restores fixed recycling")

 -- 8d. SetRowTextResolver (flow) falls back cleanly and disabling restores fixed recycling.
 varList:SetRowTextResolver(function(k) return "Flow line " .. k end, {batchSize = 16, minHeight = 40})
 while varList.flowText and varList.flowText.dirty do assert(ui:FlushLayouts()) end
 varList:SetPixelOffset(40, false)
 check(varList.rows[1].key == 2, "flowText works on recycleRows list")
 varList:SetRowTextResolver(nil)
 varList:SetPixelOffset(0, false)
 vpaints = 0
 varList:SetPixelOffset(40, false)
 check(vpaints == 1 and varList.rows[1].key == 2, "disabling flowText restores fixed recycling")
 varList:Release()
 ui:Hide()
end

-- 9. Zero transient Lua allocations on normal fixed-row scroll (with normalized stub setters).
do
 local ctx = Library:CreateContext({reducedMotion = true})
 local parent = CreateFrame("Frame", nil, UIParent); parent:SetSize(500, 500)
 local keys, labels = makeKeys(2000)
 local paints = 0
 local list = ctx.C.List(parent, 344, 400, 40, nil, nil, {recycleRows = true})
 list:SetItems(keys, function(row, k) paints = paints + 1; ctx:SetText(row.title, labels[k]) end)
 -- Normalize test-stub table wrappers on SetPoint / SetHitRectInsets so we measure
 -- ListCandidate.lua allocations (same technique as docs/experiments/dispatch.lua).
 for _, row in ipairs(list.rows) do
  local pt = row.points[1]
  function row:SetPoint(a, b, c)
   pt[1], pt[2], pt[3] = a, b, c
  end
  local hr = row.hitRect or {0, 0, 0, 0}
  row.hitRect = hr
  function row:SetHitRectInsets(l, r, t, b)
   hr[1], hr[2], hr[3], hr[4] = l, r, t, b
  end
 end
 local function scroll(rounds)
  for round = 1, rounds do
   for step = 1, 100 do list:SetPixelOffset(step * 40, false) end
   for step = 99, 0, -1 do list:SetPixelOffset(step * 40, false) end
  end
 end
 scroll(1)
 local nodesBefore = #S.nodes
 collectgarbage("collect")
 collectgarbage("stop")
 local cold = collectgarbage("count")
 scroll(1)
 local startup = collectgarbage("count") - cold
 paints = 0
 local memBefore = collectgarbage("count")
 scroll(5)
 local memDelta = collectgarbage("count") - memBefore
 collectgarbage("restart")
 print(string.format("First traversal after full GC: %.3f KiB",startup))
 check(paints == 1000, "1000 single-row scrolls performed exactly 1000 paints")
 check(#S.nodes == nodesBefore, "1000 scrolls allocated 0 native objects")
 check(memDelta == 0, "normal scroll allocated " .. string.format("%.3f", memDelta) .. " KiB transient Lua memory")
 list:Release()
 ctx:Hide()
end

print("LycheeUI recycle_rows: " .. checks .. " checks passed (100 moves: baseline=1100 paints, recycleRows=100 paints, transient=0.000 KiB)")
