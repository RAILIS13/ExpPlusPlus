"""Inventory Lua/Luau references without executing or extracting their source.
Usage: python tools/audit_references.py /path/to/zips > docs/REFERENCE-AUDIT-V16.json
"""
import hashlib,json,re,sys,zipfile
from pathlib import Path
root=Path(sys.argv[1]); out=[];seen_archives={};seen_files={}
pattern=re.compile(r'^(Atlas-Explorer|DeX-Explorer|DeaDEX|Dex-master|DexPlusPlus|FxkeDex|OpenDex|RuntimeGameExplorer|Highlighter)',re.I)
markers={ 'tree_navigation':re.compile(r'\b(?:expanded|selection|filter|search|sort)\w*\b',re.I), 'ui_rendering':re.compile(r'\b(?:CanvasPosition|AbsoluteSize|TextLabel|ScrollingFrame|RichText|TextBox)\b'), 'lifecycle':re.compile(r'\b(?:Disconnect|Destroying|Destroy|cleanup|dispose)\b',re.I), 'editor':re.compile(r'\b(?:highlight|syntax|lexer|token|cursor|caret|undo|redo)\w*\b',re.I)}
for p in sorted(root.glob('*.zip')):
    if not pattern.match(p.name):continue
    digest=hashlib.sha256(p.read_bytes()).hexdigest(); entry={'archive':p.name,'sha256':digest,'duplicate_of':seen_archives.get(digest),'files':[]}
    seen_archives.setdefault(digest,p.name)
    with zipfile.ZipFile(p) as z:
        entry['license_paths']=[n for n in z.namelist() if re.search(r'(^|/)(license|copying)(\.|$)',n,re.I)]
        for i in z.infolist():
            if i.is_dir() or not i.filename.lower().endswith(('.lua','.luau')):continue
            b=z.read(i);h=hashlib.sha256(b).hexdigest();lines=b.decode('utf-8-sig',errors='replace').splitlines();counts={k:0 for k in markers}
            for line in lines:
                for k,regex in markers.items():counts[k]+=bool(regex.search(line))
            entry['files'].append({'path':i.filename,'bytes':len(b),'lines':len(lines),'sha256':h,'duplicate_of':seen_files.get(h),'marker_line_counts':counts})
            seen_files.setdefault(h,p.name+':'+i.filename)
    out.append(entry)
print(json.dumps({'method':'All Lua/Luau lines scanned for lexical markers, not an exhaustive semantic review. Counts overlap. No source executed.','archives':out},indent=2,ensure_ascii=False))
