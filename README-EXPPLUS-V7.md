# Exp++ V7 — Studio Mobile Workspace

A Luau project inspector for experiences you own or are authorized to develop. The interface is a Studio-inspired reconstruction, not the native Studio UI. No remote code loaders, executor APIs, hidden-property APIs or identity escalation are included.

## Build / update on Termux

The ZIP overlays the existing `~/MiniDexPlusPlus` repository. It does not contain `.git`.

```sh
cd ~
unzip -o ~/storage/downloads/ExpPlusPlus_v7_StudioMobile.zip
cd ~/MiniDexPlusPlus
python tools/build_luau.py
git add src_luau tests_luau docs modules.json tools/build_luau.py dist/MiniDex.lua README-EXPPLUS-V7.md
git commit -m "Exp++ V7 - Studio Mobile Workspace"
git push origin main
```

## Run in your own project

Use the contents of `dist/MiniDex.lua` as a LocalScript in StarterPlayerScripts for a private test experience. In Studio, the bundle can also be installed as a local plugin Script. A plugin reads open Studio source with ScriptEditorService; the client does not have that permission.

On mobile, personally owned experiences can browse public project roots. Group/team experiences can explicitly opt in by setting the Boolean attribute `ExpPlusInspectProject` to true on ReplicatedStorage in Studio. Otherwise only explicitly supplied `ExpPlusProject` / `MiniDexProject` folders are inspected. Player character clones and system UI are excluded. For script reading on mobile, provide a string attribute `SourceText` on an authorized sample script, or paste your source into a new draft. Never replicate confidential source or secrets; use only disposable debugging examples. No automatic protected bytecode extraction.

## Controls

- Landscape (available GUI width >=720 and height >=285): editor on left, Explorer and Properties stacked on right. Drag the horizontal and vertical splitters. Tap the square icon for focus mode. On narrower screens, each panel takes the available screen area; the top buttons switch panels.
- Explorer: tap an arrow to expand, tap a row to select, double-tap a script (or use Open) to open its source. Search accepts words and `class:ModuleScript name:Controller !camera` / `path:Modules`. Star selection using the star button; cycle class filters; refresh after structural changes. Scanning capped at 12,000 objects, batched.
- Properties: categories, public fields, attributes, tags, filtering and a debounced refresh for the selected object. Studio allows editing supported scalar/vector/color/enum fields by pressing Enter. Mobile remains read-only. No editing of Parent, protected fields or arbitrary source.
- Script editor: up to 16 tabs; continuous virtual scrolling; line numbers, syntax highlighting, function outline, find and jump by entering a line number. Scroll the toolbar horizontally for Rename, Decode HEX, Opcodes, font controls and Find. Edit creates/updates a local draft, not the underlying script. Rename and Diff retain original separately. Bytecode decoding is experimental and accepts supplied HEX only; unsupported operations are explicitly rejected.
- Icons: native StudioService:GetClassIcon in plugin mode; mobile tries a public class sprite sheet referenced by Dex++ with fallback symbols. Its asset availability on mobile is unverified.

## Tests

Run with a compatible Luau CLI: `luau tests_luau/v7.luau`. All six suites and the bytecode fixtures ran in the development container; Roblox GUI rendering, touch interactions, property editing and image asset loading still require testing on device. See docs/EXPPLUS-V7.md.
