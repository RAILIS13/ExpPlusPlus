from pathlib import Path
root=Path(__file__).resolve().parents[1]
parts=['-- Exp++ V12 | Explicit Studio test recording and offline inference','local Modules = {}']
for name in ['TraceVerifier','TestTraceRecorder']:
    parts += ['Modules.'+name+' = (function()', (root/'src_luau'/'Analysis'/f'{name}.luau').read_text(),'end)()']
parts.append('return Modules\n')
(root/'studio'/'TraceLab.luau').write_text('\n'.join(parts))
