# Usage: pack_sideload.py <extracted .iq dir> <out.zip>  (names each .prg by device)
import json,os,glob,zipfile,sys
src,out=sys.argv[1],sys.argv[2]
names={}
for f in glob.glob(os.path.join(os.environ['APPDATA'],'Garmin/ConnectIQ/Devices/*/compiler.json')):
    for p in json.load(open(f,encoding='utf-8')).get('partNumbers',[]):
        names[p['number']]=os.path.basename(os.path.dirname(f))
seen={}
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as z:
    for d in sorted(x for x in os.listdir(src) if os.path.isdir(os.path.join(src,x))):
        n=names.get(d,d); seen[n]=seen.get(n,0)+1
        z.write(os.path.join(src,d,next(x for x in os.listdir(os.path.join(src,d)) if x.endswith('.prg'))), f'{n}/{d}.prg')
print(len(seen),'devices',sum(seen.values()),'files', [d for d in os.listdir(src) if d not in names][:5])
