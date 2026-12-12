"""Verify a proposed rename using official Luau compiler binary equality. Never runs input."""
import argparse, subprocess, tempfile, pathlib, shutil
p=argparse.ArgumentParser();p.add_argument('original',type=pathlib.Path);p.add_argument('renamed',type=pathlib.Path);p.add_argument('--compiler',default='luau-compile');a=p.parse_args()
compiler=shutil.which(a.compiler)
if not compiler: raise SystemExit('Install the official luau-compile CLI or supply --compiler PATH')
with tempfile.TemporaryDirectory() as td:
    path=pathlib.Path(td)/'input.luau'
    for opt in (0,1,2):
        codes=[]
        for src in (a.original,a.renamed):
            path.write_bytes(src.read_bytes());r=subprocess.run([compiler,'--binary',f'-O{opt}','-g0',str(path)],capture_output=True,timeout=20)
            if r.returncode: raise SystemExit(r.stderr.decode(errors='replace'))
            codes.append(r.stdout)
        if codes[0]!=codes[1]: raise SystemExit(f'REJECT: bytecode differs at O{opt}; original unchanged')
        print(f'PASS O{opt}: identical stripped bytecode')
print('Verified on this compiler and these options only.')
