#!/usr/bin/env python3
"""Repair Godot 4.8 non-Gradle Android export metadata before alignment/signing.
Inputs are unsigned APK and the exact installed export template; no secrets.
"""
import argparse, struct as S, zipfile
from pathlib import Path
U=0xffffffff
ANDR=0x01000000

def fix_manifest(data):
    chunks=[]; p=8; strings=None; map_chunk=None; fixes=[]
    while p<len(data):
        kind,head,size=S.unpack_from('<HHI',data,p)
        assert size>=head and p+size<=len(data), 'Malformed AXML chunk'
        c=bytearray(data[p:p+size]); chunks.append(c)
        if kind==1:
            count,styles,flags,start,style_start=S.unpack_from('<5I',c,8)
            if styles or flags&0x100: raise ValueError('Unexpected string-pool format; refuse unsafe modification')
            strings=[]
            for i in range(count):
                o=start+S.unpack_from('<I',c,head+4*i)[0]; n=S.unpack_from('<H',c,o)[0]
                if n&0x8000: raise ValueError('Unexpected long string')
                strings.append(c[o+2:o+2+2*n].decode('utf-16le'))
            pool_index=len(chunks)-1
        elif kind==0x180:
            map_index=len(chunks)-1; ids=list(S.unpack_from('<'+'I'*((size-head)//4),c,head))
        elif kind==0x102:
            _,name,off,unit,num,_,_,_=S.unpack_from('<II6H',c,16)
            tag=strings[name]; attrs={}
            assert unit==20
            for i in range(num):
                a=16+off+i*unit; ns,k,raw,sz,res,ty,val=S.unpack_from('<IIIHBBI',c,a)
                attrs[strings[k]]=(a,ns,k,raw,ty,val)
            def value(k):
                x=attrs.get(k); return strings[x[5]] if x and x[4]==3 else None
            def change(k,ty,val,raw=U):
                a,ns,idx,*_=attrs[k]; S.pack_into('<IIIHBBI',c,a,ns,idx,raw,8,0,ty,val)
            if tag=='manifest': pkg=value('package')
            if tag=='provider' and value('name')=='androidx.startup.InitializationProvider':
                expected=pkg+'.androidx-startup'
                if value('authorities')!=expected:
                    if expected not in strings: strings.append(expected)
                    idx=strings.index(expected); change('authorities',3,idx,idx); fixes.append('unique AndroidX Startup provider authority')
            if tag=='uses-feature' and (value('name') or '').startswith('android.hardware.vulkan.'):
                if 'required' in attrs and attrs['required'][4]==3:
                    change('required',0x12,0 if value('required')=='false' else U); fixes.append('boolean Vulkan feature requirement')
                if 'version' in attrs:
                    a,ns,k,raw,ty,val=attrs['version']
                    if ty==3:
                        v=int(strings[val],0); change('version',0x11 if strings[val].startswith('0x') else 0x10,v); fixes.append('integer Vulkan feature version')
                    if len(ids)<=k: ids.extend([0]*(k+1-len(ids)))
                    if ids[k] not in (0,0x01010519): raise ValueError('Conflicting Android attribute mapping')
                    ids[k]=0x01010519
        p+=size
    if strings is None: raise ValueError('No AXML string pool')
    # Preserve all original indices; only append strings. Rebuild offsets and four-byte padding.
    raw=bytearray(); offsets=[]
    for t in strings:
        enc=t.encode('utf-16le'); n=len(enc)//2
        assert n<0x8000
        offsets.append(len(raw)); raw+=S.pack('<H',n)+enc+b'\0\0'
    raw+=b'\0'*((-len(raw))%4); start=28+4*len(strings); total=start+len(raw)
    chunks[pool_index]=S.pack('<HHI5I',1,28,total,len(strings),0,flags,start,0)+S.pack('<'+'I'*len(offsets),*offsets)+raw
    chunks[map_index]=S.pack('<HHI',0x180,8,8+4*len(ids))+S.pack('<'+'I'*len(ids),*ids)
    out=b''.join(chunks); print('Manifest:', ', '.join(fixes) or 'no changes needed')
    return S.pack('<HHI',3,8,8+len(out))+out

def main():
    ap=argparse.ArgumentParser(); ap.add_argument('source'); ap.add_argument('destination'); ap.add_argument('template'); a=ap.parse_args()
    themed='res/mipmap-anydpi-v26/themed_icon.xml'
    with zipfile.ZipFile(a.source) as z, zipfile.ZipFile(a.template) as t, zipfile.ZipFile(a.destination,'w',allowZip64=True) as out:
        for item in z.infolist():
            payload=z.read(item)
            if item.filename=='AndroidManifest.xml': payload=fix_manifest(payload)
            out.writestr(item,payload)
        if themed not in z.namelist() and themed in t.namelist():
            out.writestr(t.getinfo(themed),t.read(themed));print('Restored themed icon from official template')
    with zipfile.ZipFile(a.destination) as z: assert z.testzip() is None
if __name__=='__main__': main()
