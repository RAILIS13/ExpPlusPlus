# Exp++ — Explorer Plus Plus (V6)

A Luau project inspector inspired by Roblox Studio and the supplied Dex project. The project uses a modular clean implementation based on the previous MiniDex++ V5; it is not a wholesale fork of the executor implementation. The original Dex's MIT notice is in `docs/DEX-LICENSE.txt`.

## Build and publish from Termux

Extract the archive over `~/MiniDexPlusPlus`, then run:

```sh
cd ~/MiniDexPlusPlus
python tools/build_luau.py
git add src_luau tests_luau modules.json tools/build_luau.py dist README-EXPPLUS.md docs/EXPPLUS-V6.md
git commit -m "Exp++ V6 - Modular Studio-inspired workspace"
git push origin main
```

`dist/MiniDex.lua` is the compatibility output path; the visible product name is Exp++. Source files remain separate; only the build output is combined. Older modules not listed in modules.json are not built.

## Usage

* Studio: install the bundled source as a local plugin in your own Roblox Studio project. The plugin uses the Studio editor source and GetClassIcon APIs. A toolbar button opens its dock widget.
* Android: in your own experience, use the bundle as a LocalScript in StarterPlayerScripts. Create an `ExpPlusProject` folder in ReplicatedStorage or Workspace (legacy `MiniDexProject` is also supported). The explorer only inspects that project subtree. To inspect a source in runtime, supply its text explicitly using SourceText, or paste your own source into New → Edit. Do not put confidential source in replicated attributes.
* Editor: open up to eight documents. Source, Result, Diff, Info and Edit keep source and proposed transformations distinct. Edits are local to the document; no live instance properties or scripts are changed. The Properties panel is read-only.
* Offline bytecode: New → Edit, paste a hex string of authorized official Luau bytecode, then use Decode HEX or Opcodes. The decoder is still a single-prototype straight-line subset, and rejects unsupported code. Opcodes describes flow and jump targets for supported chunks, not full structured decompilation.
* Offline rename with validation: `python tools/rename_file.py input.luau output.luau` (requires official `luau` and `luau-compile` CLIs). This checks equality of stripped compiled bytecode at O0/O1/O2 before writing a new file. The in-game result is only a preview when no compiler is available.

No executor injection, privilege escalation, hidden instance enumeration, or remote code loaders are implemented. Identity 8 is not needed or used. This is not a drop-in Delta Dex. Official icons are available via Studio plugin APIs; mobile uses text fallback icons, not official PNGs.

## Tests

Run `luau tests_luau/test.luau` and the v3, v4, v5, bytecode_v5 and v6 tests. The UI is not tested on Roblox Studio or Android; no visual identity with Studio is asserted.
