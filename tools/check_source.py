"""Compile a local Luau source file without executing it; optional official linter."""
import argparse, pathlib, shutil, subprocess, sys
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('source',type=pathlib.Path)
p.add_argument('--compiler',default='luau-compile')
p.add_argument('--analyzer',help='Optional path to official luau-analyze')
a=p.parse_args()
if not a.source.is_file() or a.source.stat().st_size>180000: sys.exit('Expected a source file of at most 180000 bytes')
compiler=shutil.which(a.compiler)
if not compiler: sys.exit('Official luau-compile not found')
r=subprocess.run([compiler,'--binary',str(a.source.resolve())],stdout=subprocess.DEVNULL,stderr=subprocess.PIPE,timeout=20)
if r.returncode: sys.exit(r.stderr.decode(errors='replace') or 'Compiler rejected source')
print('PASS: syntax compiled (source not executed)')
if a.analyzer:
    analyzer=shutil.which(a.analyzer)
    if not analyzer: sys.exit('Official luau-analyze not found')
    sys.exit(subprocess.run([analyzer,str(a.source.resolve())],timeout=30).returncode)
