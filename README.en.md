# LycheeUI 2.0.1

[简体中文](README.md) · **English**　　[Downloads](#downloads) · [Addon developers](#addon-developers) · [Agents](#agents) · [Compiler](docs/compiler.md) · [API index](docs/api-index.md) · [MIT License](LICENSE)

Build World of Warcraft addons with native Lua controls. Give a single button or an entire dashboard the same colors, spacing, radii and interaction states. Each addon keeps its own theme, artwork and data.

**2.0.1 fixes input synchronization across clients.** Restore a search with `search:SetValue(text)` to update the placeholder and clear button immediately without filtering. Typing and clicking Clear each send one notification per change. See the [upgrade notes and measurements](docs/input-events.md).

**[Download the interactive gallery](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeGallery.zip)**, extract it into the target client's `Interface/AddOns/` folder and enter `/lycheegallery charts` in game. The gallery includes the runtime and 14 pages of working controls.

![LycheeGallery showing a progress ring, forecast bars, columns and intervals](docs/screenshots/enUS-charts.png)

<details>
<summary>More emulator screenshots · color picker, key bindings and glow effects</summary>

| Settings · `/lycheegallery settings` | Glow · `/lycheegallery glow` |
| --- | --- |
| ![Color wheel, gradient editor, key recorder and reordering](docs/screenshots/enUS-settings.png) | ![Glow effects on icons, buttons and a cast bar](docs/screenshots/enUS-glow.png) |

</details>

## Downloads

**[Download all five packages with the MIT License](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeUI-2.0.1-bundle.zip)**. Extract the bundle, then pick the ZIP you need from the table below. Use the enclosed `SHA256SUMS.txt` to verify the files. Keep the tools in your development directory. Install only addon folders in the game.

Find the [checksums](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/SHA256SUMS.txt) on the [2.0.1 release page](https://github.com/Follen/LycheeUI/releases/tag/v2.0.1). Keep [LICENSE](LICENSE) when redistributing.

| Goal | Download | Destination |
| --- | --- | --- |
| Try the controls | [LycheeGallery.zip](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeGallery.zip) | `Interface/AddOns/LycheeGallery/` |
| Bundle the library with your addon | [LycheeUI-2.0.1-embed.zip](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeUI-2.0.1-embed.zip) | `MyAddon/Libs/LycheeUI/` |
| Share one standalone dependency | [LycheeUI-2.0.1.zip](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeUI-2.0.1.zip) | `Interface/AddOns/LycheeUI/` |
| Create, check or compile an addon | [LycheeUI-2.0.1-sdk.zip](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeUI-2.0.1-sdk.zip) | `LycheeUI-SDK/` in your development directory |
| Work with a coding agent | [lycheeui-addon-2.0.1.zip](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/lycheeui-addon-2.0.1.zip) | Beside the SDK or in your agent's skills directory |

**Upgrading from 1.x?** Version 2 uses `_G.LycheeUI2` and can coexist with 1.x. Replace the entire embedded folder to keep scripts, artwork and load order together. See the [migration guide](docs/v2.md#1-从-1x-迁移).

## Addon developers

### Create an interactive addon

Run these commands from the extracted SDK or repository root with Node.js 24.2+ and Lua 5.1. Set `LUA51` to select the interpreter. The generator creates a sibling `TrailKit/` directory and stops if it already exists.

```sh
node skills/lycheeui-addon/scripts/new-addon.mjs ../TrailKit --library . --interface 120107
node tools/agent.mts check ../TrailKit --strict
node tools/build.mjs ../TrailKit --mode auto --strict
```

Extract `dist/TrailKit.zip` into `Interface/AddOns/`. Enter `/trailkit` in game, click **Mark ready**, then switch the palette. Close and reopen the panel to check that the state persists. Edit `../TrailKit/Main.lua`. The compiler only changes the packaged copy.

### Embed in your addon

For **manual embedding**, extract the embed archive and put the whole `LycheeUI/` folder under `MyAddon/Libs/`. Keep `embeds.xml`, `Runtime/`, `Media/` and `LICENSE` together. Load the library before the addon in `MyAddon.toc`. This example targets retail 12.1.7.

```toc
## Interface: 120107
## Title: MyAddon
Libs\LycheeUI\embeds.xml
Main.lua
```

For a **standalone dependency**, install the standalone archive and replace the embed line with `## Dependencies: LycheeUI`. The [Main.lua example](examples/quickstart.lua) works with either setup.

<details>
<summary>Full Main.lua · click a button to toggle its selected state and update a badge</summary>

```lua
local addon, ns = ...
local L = assert(ns.LycheeUI or _G.LycheeUI2)
assert(L.version >= 20105)
local ui = L:CreateContext({
    addon = addon,
    media = not ns.LycheeUI and L.media or nil,
    liveColors = true,
})
local C = ui.C
local box = CreateFrame("Frame", nil, UIParent)
box:SetSize(340, 100)
box:SetPoint("CENTER")
C.Classes(box, "bg-canvas rounded-xl shadow-md")
local status = C.Tag(box, "Ready", {tone = "success", icon = "mono-confirm"})
status:SetPoint("LEFT", 24, 0)
local enabled = false
local action = C.Button(box, "Enable", 138, function(button)
    enabled = not enabled
    button:SetActive(enabled)
    status:SetTone(enabled and "brand" or "success")
    status:SetText(enabled and "Active" or "Ready")
end, {
    classes = "bg-interactive hover:bg-interactive-hover selected:bg-selected selected:hover:bg-selected-hover selected:pressed:bg-selected-pressed label-content",
})
action:SetPoint("RIGHT", -24, 0)
box:SetScript("OnHide", function() ui:Hide() end)
box:SetScript("OnShow", function() ui:Resume() end)
ns.ui, ns.box, ns.action, ns.status = ui, box, action, status
```

</details>

Create controls with `C.Button(...)` and change their state with `button:SetActive(true)`. Share a Context between windows with the same lifecycle. Call `ui:Hide()` when the window hides and `ui:Resume()` when it reopens. Reuse the existing controls.

### Find a component

| Task | Controls and examples |
| --- | --- |
| Actions, selection and status | Button, Segmented, ChipGroup, [Badge, Tag, BadgeGroup](docs/badges.md) |
| Lists, search and history | [VirtualList, VirtualGrid, DataTable, Tree, CommandPalette, LogView](docs/v21.md) |
| Metrics, trends and icons | [ProgressRing, SegmentedBar, RangePlot, ColumnChart, IconSlot, ActionSlot](docs/layers.md) |
| Timers, cooldowns and alerts | [TimerBar, TimerRing, CooldownOverlay, EventTimeline](docs/timers.md) · [Glow](docs/glow.md) |
| Colors, ordering and overlays | [ColorPicker, GradientPicker, KeyRecorder, ReorderList, Popover](docs/settings.md) |
| Layout and native controls | [Row, Column, Box, Container, NativeFrame, NativeInput](API.md) |

[24 addon scenarios](docs/scenarios.md) · [14 gallery pages](docs/emulator.md) · [Signatures and options](docs/api-index.md) · [Design guide](DESIGN.md)

### Utilities, themes and custom materials

- **Utilities**　Style an existing frame with `C.Classes(frame, "bg-canvas rounded-xl")`. Apply `selected:hover:bg-selected-hover` only while a selected control is hovered. Use `C.Container(parent, "panel")` with `w-120 @360/panel:w-160` to grow a child from 120 to 160 units when the panel reaches 360. [Utilities and compound states](docs/styles.md)
- **Themes**　For palette changes use `liveColors=true` and `ui:SetColors(patch)`. Use `liveTokens=true` with `ui:SetTokens(patch)` to change fonts, spacing, radii or motion too. Restore the defaults with `ui:ResetTokens()`. [Eight token groups](docs/tokens.md)
- **Materials**　Supply your own images, atlas regions and masks at the theme, control type or instance level. See the [material reference](docs/materials.md) and [StudioKit](examples/StudioKit) for overrides, recycling and resets.

### Compile and package

Lua runs directly in the client. Start with `auto` when building. Small projects may keep runtime styles. `static` compiles rules that can be resolved ahead of time and leaves computed values to Lua. `dynamic` keeps runtime parsing. Check `compiled` for the number of compiled styles and `materials.compiled` for the material result. [Compiler and SDK guide](docs/compiler.md)

```sh
node tools/build.mjs examples/LycheeDemo --mode static --strict
node tools/build.mjs examples/StudioKit --mode auto --strict
node tools/build.mjs examples/LycheeGallery --mode dynamic --strict
```

All three ZIPs go to `dist/`. Try container breakpoints in [LycheeDemo](examples/LycheeDemo), switch skins in [StudioKit](examples/StudioKit) and explore controls in [LycheeGallery](examples/LycheeGallery).

## Agents

**[Start with SKILL.md](skills/lycheeui-addon/SKILL.md)** · [English workflow](skills/lycheeui-addon/references/english.md) · [Integration guide](docs/agent-guide.en.md) · [Repository conventions](AGENTS.md)

1. **Inspect the target.** Read its TOC, `embeds.xml`, Context and UI wrappers. Preserve callbacks, saved variables, localization and protected actions. Edit the target addon's source and private assets.
2. **Match the tools.** Extract the SDK and Skill side by side. Run the commands below from `LycheeUI-SDK/`. Replace `../MyAddon` with the target addon directory. For the copy bundled with the SDK, replace the final argument on the first line with `skills/lycheeui-addon`.
3. **Build and verify.** Check the exit code, then read `docs.build` and `installedSkill` from the preflight JSON. If they differ from the expected values, preserve local edits and select a matching pair. Look up signatures and material slots before editing. Check, build and test the same addon.

```sh
node tools/release.mjs --preflight --installed-skill ../lycheeui-addon
node tools/agent.mts component Button
node tools/agent.mts materials Button
node tools/agent.mts check ../MyAddon --strict
node tools/agent.mts skin ../MyAddon --strict
node tools/build.mjs ../MyAddon --mode auto --strict
```

> **Example task for an agent**
>
> Use LycheeUI to add [screen and interactions] to [addon]. Check the existing version and callbacks, then reuse the current theme. Test normal, hovered, pressed, selected and disabled states, scaling and reopening. Report changed files, archive path and checks. Separate emulator evidence from live-client results.

## Performance and clients

For a content change in one fixed-height row use `list:PatchKey(key, render)`. Coalesce updates with `ui:QueueUpdate(key, fn, a, b, c)` when only the final value matters. Keep every click and log event. Avoid rebuilding controls or concatenating utility strings in per-frame callbacks.

The [client gate](Runtime/Core/ClientGate.lua) probes capabilities. Version 2.0.1 uses load priority `20105` when multiple copies coexist. The TOC lists retail `120107 / 120105 / 120100`, forever `16001`, classic `50504`, classic-era `11509`, anniversary `20506` and titan `38002`.

Eight interface snapshots passed static checks. Visual and interaction tests ran in the retail `120107` emulator. Verify combat restrictions, GPU memory and frame rate in the target game client. [Reproducible benchmarks and audit](docs/compiler-audit.md) · [Changelog](CHANGELOG.md)

## Repository and checks

For library changes edit `Runtime/`. `Assets/` generates shared artwork. `Media/` ships with the runtime and `embeds.xml`. Run the following checks from the source root to build the four library and developer archives.

```sh
node tests/verify_snapshot.mjs
node Assets/verify.mjs
node tools/check-docs.mjs --run
node tools/test.mjs
node tools/release.mjs --all
node tools/release.mjs --check
```

`--all` builds locally and `--check` verifies the output without writing. Build the gallery separately with the example commands above. [Additional checks](docs/agent-guide.en.md) · [Emulator workflow](docs/emulator.md)

## License

The [MIT License](LICENSE) covers LycheeUI code, built-in icons, texture atlases, documentation, SDK, examples and Agent Skill. Keep the copyright and permission notices with copies or substantial portions of the software.
