"""Offline file renamer. The source is passed as inert data, not executed."""
import argparse, pathlib, subprocess, tempfile, shutil
root=pathlib.Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('source',type=pathlib.Path);p.add_argument('output',type=pathlib.Path);p.add_argument('--luau',default='luau');p.add_argument('--compiler',default='luau-compile');a=p.parse_args()
if a.source.resolve()==a.output.resolve(): raise SystemExit('Output must be different from input')
if a.output.exists(): raise SystemExit('Output already exists; choose a new name')
source=a.source.read_bytes();assert len(source)<=48000,'Source limit'
assert shutil.which(a.luau) and shutil.which(a.compiler),'Official Luau CLI and compiler required'
# Decimal escapes preserve exact input bytes, including long brackets and line endings.
quoted='"'+''.join('\\%03d'%b for b in source)+'"'
# A sibling test driver keeps require path stable. Only the generated driver is executed.
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests_luau',delete=False) as f:
    driver=pathlib.Path(f.name);f.write("local M=require('../dist/MiniDex')\nlocal s="+quoted+"\nlocal out,report=M.Pipeline.rename(s)\nprint(out)\n")
try:
    r=subprocess.run([a.luau,str(driver)],capture_output=True,timeout=20,check=True)
    with tempfile.TemporaryDirectory() as td:
        proposed=pathlib.Path(td)/'proposed.luau';proposed.write_bytes(r.stdout.removesuffix(b'\n'))
        subprocess.run(['python',str(root/'tools/verify_rename.py'),str(a.source),str(proposed),'--compiler',a.compiler],check=True,timeout=65)
        with a.output.open('xb') as f: f.write(proposed.read_bytes())
    print('Saved',a.output)
finally: driver.unlink(missing_ok=True)
