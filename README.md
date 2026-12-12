# Exp++ Classic V9

Independent Studio-inspired Luau inspector for your own Roblox experiences. This is a selective integration of UI and architecture concepts from the supplied Dex sources, not a literal concatenation of their executors. The original archives are not shipped or executed. See `docs/REFERENCE-INVENTORY-V8.json` and `docs/FUSION-V8.md`.

## Build on Termux

```sh
pkg install python git gh unzip -y
cd ~/ExpPlusPlus
python tools/build_luau.py
```

The build creates `dist/MiniDex.lua` from the 45 entries in `modules.json`. No network requests are made by the build. Use the bundle as a LocalScript in a private Roblox project, or as a local Studio plugin. A native decompile function, if present, is an optional adapter restricted to personally owned places. It is not a built-in Roblox API, and this adapter is not tested on Delta Android. SourceText and pasted source work independently. No privilege escalation, hidden-property APIs, remote interception, third-party game extraction or arbitrary game-code execution tools are included.

## Controls

* Classic V9 starts with only a compact Explorer docked on the right on wide screens; the game remains visible on the left. Portrait uses the full panel. A script opens the editor on a double tap. The Explorer uses 22-unit rows, 16-unit class icons, 15-unit indentation, a compact title bar, and one filter field. The menu (⌄) provides panel navigation, filters, refresh and other actions. Use the square button to focus the panel and the cross to hide the workspace; Exp++ restores it.
* Explorer: expand arrows, select a row, tap twice to open or use the menu. Project and Runtime are separate root sets. Default script filtering is heuristic. Refresh after changes. The hierarchy is limited to 20,000 objects. Only authorized, live objects can be inspected. Drag the divider to resize. The Properties split is optional.
* Properties: searchable categorized public properties, tags, attributes, live refresh. Editing remains Studio-only. 3D opens an approximate viewport preview of up to 100 parts (no mesh geometry reconstruction).
* Script editor: tabs, virtualized syntax-colored source, line numbers, function outline, search, jump, zoom, rename, diff and bytecode inspection. Scroll the tool strip horizontally for the rest of the tools. Select text opens a separate text field for selection; mobile clipboard behavior depends on the client.
* The command palette (⌄) provides navigation, refresh and preview. No external dependencies run at runtime.

The native reader is invoked only when explicitly opening a script in a personally owned place and when no supplied source exists. It runs in a separate scheduled Luau task; a native executor crash cannot be caught or prevented by `pcall`. The underlying call cannot be forcibly cancelled. Group-owned places require explicitly supplied source. Never place sensitive source or credentials in replicated attributes.

## Tests and limitations

Run `python tools/test_v8.py --luau /path/to/luau --compiler /path/to/luau-compile` with official binaries. Native code generation from raw bytecode remains limited to supported straight-line single-prototype chunks. Branch inspection reports reachability, not fully reconstructed source. Renaming is conservative and may skip ambiguous scopes or typed code. Syntax checks do not prove semantics; the supplied sample was verified by exact stripped bytecode equality at O0/O1/O2. Roblox GUI rendering, actual image loading, touch interaction and Delta's native reader have not been tested in this environment.
