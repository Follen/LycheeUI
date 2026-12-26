-- Offline design experiments for the 1.0.2 baseline. Run from the repo root
-- with Lua 5.1. Never load these fixtures into an addon or an actual client.
assert(not _G.CreateFrame, "offline Lua only")
local S = dofile("tests/stubs.lua")
S.Install()
local lib = dofile("docs/experiments/v1.lua")

-- Count the boundary calls in isolated untimed passes. Ignore internal calls
-- such as the stub's recursive IsVisible() implementation.
local methods = getmetatable(UIParent)
local function countCalls(action)
    local old, reads, writes, depth = {}, 0, 0, 0
    local function finish(...)
        depth = depth - 1
        return ...
    end
    local function counted(original, read)
        return function(...)
            if depth == 0 then
                if read then reads = reads + 1 else writes = writes + 1 end
            end
            depth = depth + 1
            return finish(original(...))
        end
    end
    for name, original in pairs(methods) do
        local read = name:match("^Get") or name:match("^Is") or name:match("^Has")
        local write = name:match("^Set") or name:match("^Clear") or name == "Show"
            or name == "Hide" or name == "EnableMouse"
        if type(original) == "function" and (read or write) then
            old[name] = original
            methods[name] = counted(original, read)
        end
    end
    action()
    for name, original in pairs(old) do methods[name] = original end
    assert(depth == 0)
    return reads, writes
end

local function listFixture()
    local ctx = lib:CreateContext({reducedMotion=true})
    local list = ctx.C.List(UIParent, 344, 400, 40)
    local keys, labels, byKey, renders = {}, {}, {}, 0
    for i=1,10000 do
        keys[i], labels[i] = i, tostring(i)
    end
    local function paint(row, key)
        renders = renders + 1
        ctx:SetText(row.title, labels[key])
    end
    list:SetItems(keys, paint)
    assert(#list.rows == 12 and renders == 11)
    local function reindex()
        for k in pairs(byKey) do byKey[k] = nil end
        for _, row in ipairs(list.rows) do
            if row.key then byKey[row.key] = row end
        end
    end
    reindex()
    local function verify(offset)
        assert(list.pixelOffset == offset * 40 and list.clip:GetVerticalScroll() == 0)
        for i=1,11 do
            local row = list.rows[i]
            assert(row.key == offset+i and row.title:GetText() == labels[offset+i])
            local point, x, y = row:GetPoint()
            assert(point == "TOPLEFT" and x == 0 and y == -(i-1)*40)
            assert(row:IsShown() and row:IsMouseEnabled() == (i <= 10))
            assert(row.selected:IsShown() == (row.key == list.selectedKey))
        end
        assert(not list.rows[12]:IsShown())
    end
    local function run(name, operation, offset)
        renders = 0
        local before = #S.nodes
        local reads, writes = countCalls(operation)
        verify(offset or 0)
        print(string.format("%-24s render=%d read=%d write=%d objects=%d",
                            name, renders, reads, writes, #S.nodes-before))
        return renders, reads, writes
    end
    -- This prototype has an explicit content-only contract. It is invalid
    -- after a structural change to the data, layout, visibility or bindings.
    local function patch(changes)
        for key in pairs(changes) do
            local row = byKey[key]
            if row then paint(row, key) end
        end
    end
    -- Rotate only for this test's fully populated, fixed-height window.
    local function move(offset)
        local rows, delta = list.rows, offset - list.offset
        assert(math.abs(delta)==1 and offset>=0 and offset+11<=#keys)
        local edge = delta > 0 and rows[1] or rows[11]
        byKey[edge.key] = nil
        if delta > 0 then
            for i=1,10 do rows[i] = rows[i+1] end
            rows[11] = edge
        else
            for i=11,2,-1 do rows[i] = rows[i-1] end
            rows[1] = edge
        end
        for i=1,11 do rows[i]:SetPoint("TOPLEFT", 0, -(i-1)*40) end
        list:SetPixelOffset(offset*40, false)
        byKey[edge.key] = edge
    end
    return list, keys, labels, paint, patch, run, move, verify, reindex
end

do
    local list, keys, labels, paint, patch, run = listFixture()
    local clean, dirty = {}, {[6]=true}
    run("SetItems / none", function() list:SetItems(keys, paint, clean) end)
    run("patch / none", function() patch(clean) end)
    labels[6] = "changed"
    run("SetItems / one", function() list:SetItems(keys, paint, dirty) end)
    labels[6] = "6"
    list:SetItems(keys, paint, dirty)
    labels[6] = "changed"
    local onlySix = {6}
    local function equal(k, v) return k == v end
    run("RefreshKeys / one", function() list:RefreshKeys(onlySix,equal) end)
    labels[6] = "6"
    list:SetItems(keys, paint, dirty)
    labels[6] = "changed"
    run("patch / one", function() patch(dirty) end)
end

-- Probe row reuse under 100 single-row scrolls. Rotation keeps the existing
-- refresh pipeline but explicitly reanchors all 11 occupied rows. Count its
-- extra writes too. This fixture excludes external row references and input.
for _, rotate in ipairs({false, true}) do
    local list, _, _, _, _, run, move = listFixture()
    local function scroll()
        for offset=1,100 do
            if rotate then move(offset) else list:SetPixelOffset(offset*40, false) end
        end
    end
    local calls = run(rotate and "scroll / rotate" or "scroll / v1", scroll, 100)
    assert(calls == (rotate and 100 or 1100))
end

-- The checks below stay outside the counted passes. Inspect each viewport
-- in both directions and try a late change for the evicted row.
do
    local list, keys, labels, paint, patch, _, move, verify, reindex = listFixture()
    list:Select(6,false)
    local held = list.rows[1]
    held:Fire("OnMouseDown","LeftButton")
    move(1)
    assert(held.key == 12 and held.pressCancelled)
    held:Fire("OnMouseUp","LeftButton")
    held:Fire("OnClick","LeftButton")
    assert(list.selectedKey == 6)
    labels[1], labels[12] = "off screen", "newly bound"
    patch({[1]=true,[12]=true})
    verify(1)
    for i=2,100 do move(i) verify(i) end
    for i=99,0,-1 do move(i) verify(i) end
    keys[1], keys[2] = keys[2], keys[1]
    list:SetItems(keys,paint)
    reindex()
    labels[2] = "reordered"
    patch({[2]=true})
    assert(list.rows[1].key==2 and list.rows[1].title:GetText()=="reordered")
    assert(list.rows[2].key==1 and list.rows[2].title:GetText()=="off screen")
    print("forward, reverse, rebind, cancelled click, content and reorder passed")
end

-- An isolated owner with one public RGBA transition and no other task types.
-- Reuse the interpolator, sampled start channels and one mutable output. Keep
-- the library's actual job runner and the same quadratic easing.
local function bindColor(ctx, glyph)
    local M, tex = ctx.Motion, glyph.texture
    local fromR, fromG, fromB, fromA, target, elapsed
    local out = {}
    local function step(dt)
        elapsed = math.min(1, elapsed + dt)
        if elapsed == 1 then
            glyph:SetColor(target)
            M.colors[glyph] = nil
            return true
        end
        local t = elapsed * (2 - elapsed)
        out[1] = fromR + (target[1]-fromR) * t
        out[2] = fromG + (target[2]-fromG) * t
        out[3] = fromB + (target[3]-fromB) * t
        out[4] = fromA + (target[4]-fromA) * t
        glyph:SetColor(out)
    end
    return function(nextColor)
        if M.colors[glyph] == nextColor then return end
        fromR, fromG, fromB, fromA = tex:GetVertexColor()
        target, elapsed = nextColor, 0
        M.colors[glyph] = target
        M:Start(glyph, step)
    end
end

local a, b = {.2,.3,.4,1}, {.7,.8,.9,1}
local function colorFixture(reuse)
    local ctx = lib:CreateContext()
    local glyph = ctx.C.Glyph(UIParent, "book", 20)
    local tex, motion = glyph.texture, ctx.Motion
    -- Same normalization as tests/style_feedback_cost.lua.
    tex.vertex = {1,1,1,1}
    function tex:SetVertexColor(r,g,blue,alpha)
        self.vertex[1], self.vertex[2], self.vertex[3], self.vertex[4] = r,g,blue,alpha
        self.alpha = alpha
    end
    local set = reuse and bindColor(ctx,glyph) or function(to) motion:Color(glyph,to,1) end
    local function change(i,dt)
        set(i%2 == 0 and a or b)
        motion:Tick(dt)
    end
    return change, motion, tex
end

local old, om, ot = colorFixture(false)
local new, nm, nt = colorFixture(true)
for i=1,1000 do
    local dt = i%19 == 0 and 1 or (i%16)/16
    old(i,dt)
    new(i,dt)
    for j=1,4 do assert(math.abs(ot.vertex[j]-nt.vertex[j]) < 1e-9) end
    assert(om:Count() == nm:Count())
end
om:StopAll()
nm:StopAll()
for j=1,4 do assert(ot.vertex[j] == a[j] and nt.vertex[j] == a[j]) end

local function allocations(reuse)
    local change, motion, tex = colorFixture(reuse)
    change(0,0.000001)
    for i=1,100 do change(i,0.000001) end
    collectgarbage("collect")
    collectgarbage("stop")
    local before = collectgarbage("count")
    for i=1,10000 do change(i,0.000001) end
    local delta = collectgarbage("count")-before
    collectgarbage("restart")
    motion:StopAll()
    assert(motion:Count()==0 and not motion.driver:GetScript("OnUpdate"))
    for j=1,4 do assert(tex.vertex[j] == a[j]) end
    return delta
end
for i=1,3 do
    local base, proto
    if i%2==1 then base=allocations(false) proto=allocations(true)
    else proto=allocations(true) base=allocations(false) end
    print(string.format("retarget / 10000: v1=%.3f KiB  reuse=%.3f KiB", base, proto))
end

-- Optional coarse elapsed samples. Never compare mock timings with frame
-- budgets. Separate normal-GC timing from both counters and allocation runs.
if arg and arg[1] == "--time" then
    local function compare(name, setup, n, reference)
        local x,y = {},{}
        local function measure(candidate)
            S.Install()
            local run,check = setup(candidate)
            run(100)
            check(100)
            collectgarbage("collect")
            local t = os.clock()
            run(n)
            t = (os.clock() - t) * 1000
            check(n)
            return string.format("%.1f",t)
        end
        for i=1,7 do
            if i%2==1 then x[i]=measure(false) y[i]=measure(true)
            else y[i]=measure(true) x[i]=measure(false) end
        end
        print(name, n, (reference or "v1").."_ms="..table.concat(x,","), "candidate_ms="..table.concat(y,","))
    end
    compare("one changed key", function(candidate)
        local list, keys, labels, paint, patch, _, _, verify = listFixture()
        local changes = {[6]=true}
        return function(n)
            for i=1,n do
                labels[6] = i%2==0 and "a" or "b"
                if candidate then patch(changes) else list:SetItems(keys,paint,changes) end
            end
        end, function() verify(0) end
    end, 10000)
    compare("one key using RefreshKeys", function(candidate)
        local list, _, labels, _, patch, _, _, verify = listFixture()
        local changes, ids = {[6]=true}, {6}
        local function same(k,v) return k == v end
        return function(n)
            for i=1,n do
                labels[6] = i%2==0 and "a" or "b"
                if candidate then patch(changes) else list:RefreshKeys(ids,same) end
            end
        end, function() verify(0) end
    end, 100000, "RefreshKeys")
    compare("step forward and back", function(candidate)
        local list, _, _, _, _, _, move, verify = listFixture()
        return function(n)
            for i=1,n do
                local offset = 50 - math.abs((i%100)-50)
                if candidate then move(offset) else list:SetPixelOffset(offset*40, false) end
            end
        end, function() verify(0) end
    end, 2000)
    compare("color retarget", function(candidate)
        local step, m, tex = colorFixture(candidate)
        return function(n)
            for i=1,n do step(i,0.000001) end
        end, function()
            m:StopAll()
            assert(m:Count()==0 and tex.vertex[1]==a[1])
        end
    end, 50000)
end
