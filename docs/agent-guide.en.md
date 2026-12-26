# Building with LycheeUI as an agent

[中文](agent-guide.md) · **English**　|　[Developer guide](../README.en.md) · [Visual inventory](emulator.md) · [Compiler](compiler.md) · [Signatures and options](api-index.md)

Use this guide with **LycheeUI 2.0.1, build 20105**. Check older copies against [migration notes](v2.md). The [roadmap](upgrade-plan.md) contains proposals. Verify the implementation in the installed version before calling it.

## From an empty folder to an interactive add-on

Run these commands from the **library source root** or `LycheeUI-SDK/` extracted from `LycheeUI-2.0.1-sdk.zip`. Use Node 24.2+ for scaffolding and Lua 5.1 for checks and builds. Pick a fresh destination. For an existing project keep its entry point. The player only needs the game and add-on files. Compilation is optional.

**Before compiling**, check for `tools/build.mjs` and `tools/compiler.lua`. Use the matching SDK if you only have a runtime or skill archive. Inspect `compiled` for styles and `materials.compiled` for materials. See the [worked examples and output checks](compiler.md).

```powershell
$Starter = "skills/lycheeui-addon/scripts/new-addon.mjs"
node $Starter ../TrailKit --library . --interface 120107
node tools/agent.mts check ../TrailKit --strict
```

Install the generated `TrailKit` under `Interface/AddOns`. Enter `/trailkit`. Click “Mark ready” to change the badge to “Ready”. Switch the theme and the selected button turns green. Close and reopen to confirm persistence. Undo and switch back to restore the original view. Without the toolkit use the [manual layout and complete Main.lua](../README.en.md).

1. **Embedded**. The command creates `TrailKit/TrailKit.toc`, `Main.lua` and `Libs/LycheeUI/{embeds.xml,Runtime,Media,LICENSE}`. Load `Libs\LycheeUI\embeds.xml` before `Main.lua`. Use `ns.LycheeUI`.
2. **Standalone dependency**. In a separate location run `node $Starter ../linked/TrailKit --standalone --interface 120107`. Install the standalone `LycheeUI/LycheeUI.toc` next to the add-on. Put `## Dependencies: LycheeUI` and `Main.lua` in the consumer TOC. Use `_G.LycheeUI2` and pass `media=L.media`. Leave out the embedded import.
3. **Optional builds**. Each command below builds a complete embedded copy. Generated styles load after the engine and before host code. Dynamic expressions remain in Lua. Install one archive and verify a single `TrailKit/` root.

**Distribution**. The [bundle](../README.en.md#downloads) includes the [MIT License](../LICENSE) in the embedded library. Dependency-only starters include `LICENSE-LycheeUI.txt`. Keep the applicable notice alongside the host addon's own license. For the original ZIPs, add the notice manually.

```powershell
node tools/build.mjs ../TrailKit --mode dynamic --strict --out dist/TrailKit-dev.zip
node tools/build.mjs ../TrailKit --mode auto --strict --out dist/TrailKit.zip
node tools/build.mjs ../TrailKit --mode static --strict --out dist/TrailKit-static.zip
node tools/agent.mts materials Button
node tools/agent.mts skin examples/StudioKit
```

**Add-on authors** edit `Main.lua`, TOCs, translations, private art and optional `Materials.lua` or `lycheeui.json`. Preserve host ownership of data and secure actions. **Library maintainers** edit `Runtime/`, `Assets/`, `tools/` and tests. Rebuild `Runtime/Generated/`, packaged `Generated/`, `.lock` and ZIPs with the matching tools. Upgrade the embedded library as a unit. See the [skill](../skills/lycheeui-addon/SKILL.md), [full starter](../skills/lycheeui-addon/assets/Main.lua), [skin demo](../examples/StudioKit/Main.lua) and [interaction test](experiments/starter.mjs).

### Arguments, return values and events

Supply a native `parent` and anchor the result. `options` is optional. Check `component` and `options` first. The [API reference](../API.md) and the factory source define the complete contract.

| Constructor | Defaults and result | Events and mutations |
| --- | --- | --- |
| `C.Button(parent,text,width,action,options)` | Native Button with `buttonWidth` and `buttonHeight` | `action(button,…)`, `:SetActive(bool)` and `:SetAvailable(bool)`. The selection dot is opt-in |
| `C.Check(parent,label,onChange)` | Switch Button, initially off | User toggle calls `onChange(bool)`. `:SetValue(bool,animate)` is silent |
| `C.Edit(parent,width,height,multiline,search,variant)` | Single-line shell with no autofocus | Use `field:SetValue(text)` for silent fills. Native timing varies by client. See [input events](input-events.md) |
| `C.Tag(parent,text,options)` | Same factory as Badge. Text neutral/soft, numbers brand/solid, cap 99 | Display Frame with `:SetText`, `:SetCount` and `:SetTone`. Use ChipGroup for interactive choices |
| `C.VirtualList(parent,width,height,rowHeight,onSelect,onHover,options)` | Recycled rows with default `listRowHeight` | `:SetItems(keys,render)`, fully refresh `render(row,key)` and sync using `:Select(key,true)` |
| `C.ProgressBar(parent,options)` | Frame, default range 0 to 1 | `:SetValue(n)`, `:SetTexture(source)`. Use [TimerBar](timers.md) for time |

**Live updates**. Opt into `liveColors=true` for colors alone. `liveTokens=true` includes colors and supports `ui:SetTokens({buttonRadius=9,controlGap=12})`. Explicit numbers stay fixed. For native geometry use `ui:BindTokens` and `:UnbindTokens`. Enable `materials={}` before creating controls. Set a hover skin with `ui:SetMaterial(button,"surface",source,"hover")`. Pass `nil` in the same slot and state to restore inheritance. Read [eight token groups](tokens.md) and [material coverage](materials.md) for limitations.

**Troubleshooting**. Missing engine → check TOC and namespace. Missing image → verify `media`, FileID, TGA size and case. For `unbound material host` check opt-in and the actual child owning that slot. For styles run `inspect … --target Button --addon ../TrailKit` and verify active states, overrides and library version. For stale geometry check explicit numeric values, external anchors and bindings. Reserve `ui:Hide()` and `:Resume()` for the entire Context. Hiding one panel should leave other pages active. Call `:Release()` only on objects that declare it.

## 1. Establish ownership

1. Read the consumer TOC, its local UI wrapper, `embeds.xml` and [Core](../Runtime/Core/Core.lua). Check the installed version, products, languages and media root. Load the complete library in each consumer. Prefer `ns.LycheeUI`. The standalone development entry is `_G.LycheeUI2`.
2. Reuse the host's context, strings, theme, storage and existing entry point. Library factories take a dot. Context and instance methods take a colon. Look up a factory, slot, token or event contract before inventing an API.
3. Keep business logic, artwork, secure actions and data acquisition in the host. Change shared widgets in the library source tree. Update embedded copies as complete, verified units. Respect [the manifest](../.lock). Keep other products unchanged unless they are in scope.

### Query the toolkit

From this repository, use Node 24.2+ and Lua 5.1. Set `LUA51` to the interpreter path when needed. Pass `--addon` to use private utilities from a consumer.

```sh
node tools/agent.mts components
node tools/agent.mts api ui:Set
node tools/agent.mts component Button
node tools/agent.mts options Badge t
node tools/agent.mts token selectedHover
node tools/agent.mts tokens brand
node tools/agent.mts utilities
node tools/agent.mts states
node tools/agent.mts icons mono-
node tools/agent.mts complete "selected:hover:bg-" --target Button
node tools/agent.mts inspect "bg-card hover:bg-field" --target Button --addon examples/LycheeDemo
node tools/agent.mts check examples/LycheeDemo --strict
node tools/agent.mts snippets --out dist/lycheeui.code-snippets --addon examples/LycheeDemo
```

`catalog` prints the full JSON. `component` lists the signature and source. `options` filters option names. `complete` returns suggestions and available color previews. Import the snippets into VS Code. A declared target schema enables static slot checks. Exercise runtime-only and dynamically registered targets in tests. Check `invalid` diagnostics for bad classes and `hot` for possible construction or parsing in an update loop. Strict mode rejects same-layer `conflict` diagnostics. `dynamic` entries use runtime parsing. An indirect call through an alias may escape detection.

## 2. Pick a reusable primitive

| Need | First choices |
| --- | --- |
| Background, interaction, depth | `C.Fill` for flat color, `C.Panel` for corners, `C.Surface` for interactions, `C.Shadow` for depth. A background does not clip children. |
| Text and images | `C.Text`, `C.SetTextStyle`, `C.Glyph`, `C.Sprite`, `C.Icon`, `C.GameIcon`, `C.Image` and `C.Avatar`. Set game art with `ctx:SetGameTexture` or `ctx:SetGameAtlas`. For library icons use `ctx:GetSpriteInfo(name)` and the [atlas index](../Runtime/Generated/AtlasData.lua). |
| Actions and selection | `C.Button`, `C.IconButton`, `C.Check` for switches, `C.Checkbox` for checks, `C.Segmented` for a few choices, `C.Choice` or `C.Navigation` for larger sets. |
| Labels and counters | [`C.Badge` and `C.Tag`](badges.md) share a factory. Use `C.BadgeGroup` for wrapping labels and `C.ChipGroup` for interactive choices. |
| Fields and settings | `C.Field` provides a shell. `C.Edit` owns text input. `C.Number` sends text. Open a menu with `ctx:OpenMenu`. See [color, gradient, key capture, search and sorting](settings.md). |
| Lists and layout | `C.Row`, `C.Column`, `C.Box`, `C.Container`, `C.List`, `C.VirtualList`, `C.VirtualGrid`, `C.DataTable`, `C.Tree`, `C.LogView`, `C.CommandPalette`. Prefer fixed heights for regular rows. |
| Progress and charts | `C.ProgressBar`, `C.ProgressRing`, `C.Meter`, `C.SegmentedBar`, `C.StackedBar`, `C.Heatmap`, `C.RangePlot`, `C.ColumnChart` or `C.Timeline` for intervals. |
| Time | `ctx:CreateTimerSet()` with `C.TimerBar`, `C.TimerRing`, `C.TimerIcon`, `C.CooldownOverlay`, `C.TimerStack` and `C.EventTimeline`. See [timers](timers.md). |
| Icons and feedback | [`C.IconSlot`, `C.ActionSlot`, `C.IconStrip` and meter layers](layers.md), [`C.Glow`](glow.md), `C.Notice`, `C.StateView`, `C.Tooltip`, `C.Modal` and `C.Popover`. |
| Data entry | `C.SearchBox` uses `:SetValue(text)` for silent fills. Clear sends one change and updates the button automatically. Also see `C.Slider`, `C.NumberStepper`, `C.ValidatedInput` or `C.FormRow`. Use `C.KeyRecorder` for hotkeys. |
| Settings | `C.Tabs`, `C.Disclosure` and `C.Pagination` organize pages. Use `C.ColorPicker`, `C.ColorWheel`, `C.GradientPicker`, `C.SwatchGroup` and `C.ReorderList` for editing. |
| Quick actions | `C.IconToggle` and `C.ToggleButton` hold a choice. `C.ConfirmDialog` handles confirmation. |
| Live data | `C.TableHeader` coordinates widths. `C.EmptyState`, `C.Skeleton` and `C.StatusDot` convey missing, loading and live data. Use `C.Stat` with `C.Delta` for a value and change. |
| Composition | Apply `C.Classes` at construction. Keep the original objects and update data through their methods. |
| Existing native objects | `C.NativeFrame`, `C.NativeInput`, `C.NativeButton`. Retain the lease, stop writing on loss of ownership and release at the end. |

Use [ClientGate](../Runtime/Core/ClientGate.lua) to detect features. Probe `ctx.Client:Has(...)` and exercise fallback branches. Retail 12.1.7 is represented by `120107`. Record the interface and test level per product. Only pass ordinary displayable, computable values to formatting, comparisons, thresholds, sorting, progress or logs. Keep restricted values on supported native display paths and preserve unknown state. Respect protected frames and combat restrictions. Recheck ownership before applying deferred layout.

Inspect theme fields with `LycheeUI:GetThemeField(key, defaults)` and utility families with `LycheeUI:GetUtilityCatalog()`. Add custom widgets to one context with `ctx:RegisterComponent`.

Use original product logos and host-provided content. Register a private atlas once with `ctx:RegisterAtlas` before building views. A missing group role may use desaturation on just that slot. Clear the style when filled. Keep full-color art reusable. Use `mono-` symbols for tinting.

## 3. Construct once, update in place

Load [this file](../examples/teams.lua) after the library. The sample owns a small standalone window. Reuse an existing window when appropriate. Localize the sample strings in the consumer.

```lua
local addon, ns = ...
local LycheeUI = assert(ns.LycheeUI)
assert(LycheeUI.version >= 20105)
local window = CreateFrame("Frame", nil, UIParent)
window:SetSize(380, 240)
window:SetPoint("CENTER")
window:Hide()

local ctx = LycheeUI:CreateContext({
    addon = addon,
    parent = window,
    themeDefaults = {contentInset=16, actionWidth=96},
})
ctx:SetWindow(window)
local C, T = ctx.C, ctx.Theme
C.Panel(window, "panel", "panelRadius")
local title = C.Text(window, "队伍", "titleFontSize", "text")
title:SetPoint("TOPLEFT", T.contentInset, -T.contentInset)

local close = C.Button(window, "关闭", T.actionWidth, function()
    window:Hide()
end, {variant="compact"})
close:SetPoint("TOPRIGHT", -T.contentInset, -T.contentInset)
window:HookScript("OnHide", function() ctx:Hide() end)

local list = C.List(window, window:GetWidth()-2*T.contentInset,
                    160, T.listRowHeight)
list:SetPoint("BOTTOMLEFT", T.contentInset, T.contentInset)
local data = {}
local function render(row, key)
    local item = data[key]
    ctx:SetText(row.title, item.name)
    ctx:SetText(row.meta, item.note or "")
end
function ns.ShowTeams(keys, records, changedKeys)
    data = records
    if not window:IsShown() then
        ctx:Resume()
        list:SetItems(keys, render)
        window:Show()
    else
        list:SetItems(keys, render, changedKeys)
    end
end
function ns.HideTeams()
    window:Hide()
end
```

1. Keep a stable key per record. `changedKeys` is a set like `{[42]=true}`. Omit it for the first paint or a full refresh. Use `list:PatchKey(key, paint)` or `list:PatchContent(set, paint)` only for content changes at fixed identity, geometry, order and selection. Rebind on structural changes.
2. Construct row children in `initializeRow` or `SetRowInitializer`. A virtual grid initializes once and renders many times. Reset stale icons, hints, timers, selection and disabled state. Read the current key inside event handlers. Release external references on recycling. Use `C.RekeyElement` and `C.ApplyElement` for custom bindings.
3. Use `Clear` for temporary emptiness, `Release` for final disposal when supported. Keep the same context and call `ctx:Hide()` and `ctx:Resume()` around window visibility. Stop host events, jobs and subscriptions separately. For more controls see the [workbench](../examples/workbench.lua).

## 4. Visual and performance rules

1. Follow the [design guide](../DESIGN.md). Use one near-black window surface. Reserve `surfaceLow` for separate groups and `surfaceHigh` for controls. Use `selected` and `selectedText`. Default buttons have no leading dot. Tabs use fill and text, single-choice rows use a short side marker, multiple choices use checks. Avoid underlines. Preserve focus rings and semantic colors.
2. Add private tokens with `themeDefaults` and initial overrides with `theme`. RGB or RGBA channels range from 0 to 1. Preserve shared arrays. For live changes opt into `liveColors=true` and use `ctx:SetColors` or `ctx:ResetColors`. Use `ctx:SetFont` for fonts. See [utility rules](styles.md) and [the API](../API.md). Layout owns the dimensions and anchors it manages.
3. Apply classes at construction. Let `SetActive`, `SetAvailable`, `SetValue` and existing motion paths handle transitions. Keep class parsing and frame creation out of pointer, timer, drag and scroll handlers. Check reduced motion and stop paths. Use `Stop` and `Play` for transient glows. Use `Release` for disposal.
4. Prefer `:RefreshItem`, `:SetItem`, `:PatchSamples`, `:AppendBatch` or `timers:Batch(fn)` when applicable. A `ctx:QueueUpdate(key, fn, a, b, c)` call keeps the latest value per key in a frame. Use distinct keys. Deliver individual clicks, transactions and log events immediately.
5. Set maximum visible counts and update frequencies before benchmarking. Measure cold creation, repeated values, one changed field, a full rebind and shutdown separately. Record callback and native write counts, warm CPU, temporary allocations, memory after GC and new native objects. Keep experiments out of TOCs. See [measured limitations](compiler-audit.md).

## 5. Validate the delivered files

Compare an extracted SDK and Skill with `node tools/release.mjs --preflight --installed-skill ../lycheeui-addon`. For library delivery, use `node tools/release.mjs --all` and verify all four archives with `node tools/release.mjs --check`. See [preflight](compiler.md#交付前验证--preflight).

For a consumer change, run its own tests and package it. For library work use the following checks.

```sh
npm ci --prefix tools
npm --prefix tools run typecheck
node tools/test.mjs
node Assets/build.mjs --check
node Assets/verify.mjs
node tools/build.mjs examples/LycheeDemo --mode static --strict
node tools/build.mjs examples/LycheeGallery --strict
node tests/verify_snapshot.mjs
node tools/release.mjs
```

`Runtime` contains library sources. `embeds.xml` controls order. `Assets` builds `Media` and `Runtime/Generated`. See [asset prerequisites](../Assets/build.mjs). `tools`, `tests`, `examples`, `docs` and `dist` hold development utilities, tests, sample consumers, references and local output respectively. Never edit generated data or hash entries by hand. Snapshot checks deliberately reject runtime drift. Only for an authorized local freeze, run `node tools/release.mjs --freeze` after tests and repeat the last two commands. For a release, pass the matching tag, such as `--tag v2.0.1`, when freezing the untagged snapshot. This records the tag in the manifest. It does not run Git or publish anything. Use a new version and a higher load priority for the next release.

1. Inspect actual-size views in [Lychee Emulator](emulator.md) at normal and fractional scale. Check long Chinese and English labels, corners, focus, disabled, empty, active + hover, active + pressed and icon edges. Exercise search clearing, scroll reuse during press, closing during drag, canceling an overlay, programmatic assignment and reopening.
2. Extract the standalone ZIP and repeat `node tests/verify_snapshot.mjs <dir>`. Run `lua tests/consumer_atlas.lua <dir>`, `lua tests/client_capabilities.lua <dir>`, `lua tests/style_runtime.lua <dir>` and `lua tests/scenarios.lua <dir>`. For coexistence run `lua tests/embedded_upgrade.lua <older-dir> <new-dir>`.
3. Report versions, code locations, consumer settings, evidence and remaining live-client checks. For a new widget, include signature, slots, input, state, update, disposal, media, fallback, a runnable example and a regression test.

### Task template

> Implement [workflow] in [consumer]. Check the target client and embedded version first. Preserve existing callbacks and preferences. Use [source and stable keys] and account for [restricted data]. Verify [primary action, scale, hide and resume, hot path]. Report changed files, measurements, missing capabilities and fallback behavior.
