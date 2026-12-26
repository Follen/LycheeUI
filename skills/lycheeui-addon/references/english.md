# Building a WoW addon with LycheeUI 2.x

LycheeUI 2.0.1 · Build 20105

Use the consumer project's existing structure and language. Keep its saved variables, event handling, business rules, art and data in the addon. Open the matching LycheeUI source tree or point `lib` to `LycheeUI-SDK/` extracted from `LycheeUI-2.0.1-sdk.zip` for `API.md`, `docs/agent-guide.en.md`, examples and build tools. Check the internal build in `Runtime/Core/Core.lua`. Runtime and skill archives omit the compiler. Check `compiled` for the static style count and `materials.compiled` for the separate material compilation result.

## New addon or existing project

For a new addon, use the bundled [starter](../assets/Main.lua) and [generator](../scripts/new-addon.mjs). Extract both ZIPs into one empty folder. In a POSIX shell, run these commands from the parent of the two resulting directories. The read-only preflight writes one JSON object to stdout on success. Check the exit code before reading `docs.build` and `installedSkill`. A mismatch calls for checking local edits before picking a matching kit. Adjust the skill location and Interface for the target client. The example targets retail 12.1.7.

```sh
skill="$PWD/lycheeui-addon"
lib="$PWD/LycheeUI-SDK"
addon="$PWD/TrailKit"
node "$lib/tools/release.mjs" --preflight --installed-skill "$skill" &&
node "$skill/scripts/new-addon.mjs" "$addon" --library "$lib" --interface 120107
```

For an installed skill, set `skill="$HOME/.codex/skills/lycheeui-addon"`. With only the SDK, use `skill="$lib/skills/lycheeui-addon"`. The SDK contains `docs/api-index.md`. Query setters with `node "$lib/tools/agent.mts" api ui:Set`.

The generator creates a new directory and refuses to overwrite existing projects. `/trailkit` opens the sample. Without Node, copy `embeds.xml`, `Runtime`, `Media` and the [MIT License](../LICENSE) from one complete library to `TrailKit/Libs/LycheeUI/`, copy `assets/Main.lua` into the addon root, and create `TrailKit.toc` in that same folder. Keep `LICENSE-LycheeUI.txt` in dependency-only starters and preserve the host addon's own license.

```toc
## Interface: 120107
## Title: TrailKit
Libs\LycheeUI\embeds.xml
Main.lua
```

For a separate runtime dependency, replace the embed line with `## Dependencies: LycheeUI`. The generator supports `--standalone` in place of `--library "$lib"`. Preserve the host's packaging process when shipping this way. The stock builder always embeds its own library and retains preexisting hard dependencies.

For existing addons, trace each TOC and XML include. Load the library once before constructing a context. Reuse the addon namespace, window group, theme and translation helpers. Call factories with a dot and instance methods with a colon. Add event observers with `HookScript` or documented callbacks. Preserve library handlers. Use `ui:Hide()` and `ui:Resume()` with the lifetime of the entire owning window group.

## Choose and style widgets

- For controls and responsive layouts start with `C.Button`, `C.Box`, `C.Segmented` and `C.Container`. Look up the actual slots and callbacks before writing code.
- For large tables reuse visible rows with `C.VirtualList` or `C.VirtualGrid`. Rebind each row's business key, icon, hover state and effects together. For cooldowns and encounter timelines consult `docs/timers.md`. For reusable highlights consult `docs/glow.md`.
- Keep semantic tokens in rules. Opt into `liveColors=true` before using `ui:SetColors`. Pass `false` to clear an override. Check current APIs for geometry changes. Preserve focus and selection during theme changes. Build expensive controls on demand and avoid class parsing in per-frame handlers.

## Check and package

Use Node.js 24.2+ and Lua 5.1 for the 2.0.1 tools. Set `LUA51` to the interpreter path if needed. Players run ordinary Lua. The optional builder scans addon sources, compiles eligible style rules and writes a whole addon ZIP outside the source. Keep `Generated/Styles.lua` reserved for that output.

```sh
node "$lib/tools/agent.mts" component Button
node "$lib/tools/agent.mts" options Button
node "$lib/tools/agent.mts" inspect 'selected:hover:bg-selected-hover' --target Button --addon "$addon"
node "$lib/tools/agent.mts" check "$addon" --strict &&
node "$lib/tools/build.mjs" "$addon" --mode auto --strict --out "$PWD/artifacts/TrailKit.zip"
```

Choose an unused output path. `auto` in the reference version emits a sheet from 32 eligible distinct keys. `static` emits all eligible rules, and `dynamic` skips the sheet. Dynamic expressions use the runtime parser in all modes. Fix invalid slots or names, conflicting declarations and per-frame style parsing. Provide private utilities and theme defaults at runtime even if `lycheeui.json` also describes them to the compiler.

Extract the ZIP to a clean directory, verify the top-level folder, dependencies and assets, then trace library → optional sheet → host context. Compare original and packaged behavior with the same client, locale and UI scale. If Lychee Emulator is available, run the corresponding directory through `lycheedev emulate run --addon "$addon" --blizzard-ui minimal --slash /trailkit --frames 30`. Check for Lua errors and inspect the rendered panel. Click Mark ready, switch the theme, close and reopen, undo and restore the theme. Repeat on source, dynamic, auto and static builds. Capture the initial color from the host. Resize and change corners, then compare the restored edges with the initial frame. Clear a private texture on the same state and check inheritance. Report the delivery path, command to open it, checks performed and any unverified in-game behavior.

## Live tokens and materials

Leave static contexts untracked. Use `liveColors` for colors alone, `liveTokens` for all eight groups and `materials={}` to enable skinning before widget construction. Reuse existing contexts.

```lua
local addon,ns=...
local L=assert(ns.LycheeUI or _G.LycheeUI2)
local ui=L:CreateContext({
  addon=addon,media=not ns.LycheeUI and L.media or nil,
  liveTokens=true,materials=ns.Materials or {},
})
local button=ui.C.Button(UIParent,"Apply",128)
button:SetPoint("CENTER")
ui:SetTokens({primary={.12,.54,.46,1},buttonRadius=8})
ui:SetMaterial(button,"surface",{file=130871,tint="primary"},"hover")
ui:SetMaterial(button,"surface",nil,"hover")
ui:ResetTokens()
```

Bind custom geometry via `ui:BindTokens(host,{"controlGap"},writer)` and detach via `ui:UnbindTokens(host)`. Explicit numbers stay fixed. Run `node tools/agent.mts materials VirtualList` to find the owning child, such as ListRow. A higher layer overrides the library, add-on and kind defaults. Pass nil on the same state to inherit. Consult `docs/materials.md` for masks, nine-slices, arcs and glow sheets.

For compiled skins, load a literal `ns.Materials` module before the entry point and declare `{"materials":{"source":"Materials.lua","atlas":true}}` in `lycheeui.json`. Inspect via `node tools/agent.mts skin examples/StudioKit`. Mixed scripts stay dynamic. Use `exclusiveDir` only for a dedicated private folder. Compare original and generated archives, decoded bytes, hover, selection, recycling, palette changes and reset.

## Input fields

Use `field:SetValue(text)` for silent fills. Filter through the search callback. Clear sends one change. LycheeUI handles placeholder and clear visibility directly. Avoid polling, replaying native scripts and client-specific workarounds. Borrowed inputs keep their own text handling.
