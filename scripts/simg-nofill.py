#!/usr/bin/env python3
"""Rewrite an Android sparse image so FILL chunks become RAW chunks.
The OnePlus One's stock bootloader rejects FILL ("Unknown chunk type")."""
import struct,sys
a=open(sys.argv[1],'rb'); b=open(sys.argv[2],'wb')
H='<IHHHHIIII'; C='<HHII'
h=struct.unpack(H,a.read(28)); assert h[0]==0xed26ff3a
bs=h[5]; b.write(struct.pack(H,*h[:8],0)); n={}
for _ in range(h[7]):
    t,r,blk,tot=struct.unpack(C,a.read(12)); body=tot-12; n[hex(t)]=n.get(hex(t),0)+blk
    if t==0xCAC2:
        p=a.read(4); b.write(struct.pack(C,0xCAC1,0,blk,12+blk*bs))
        while blk: k=min(blk,4096); b.write(p*(bs//4)*k); blk-=k
    else:
        b.write(struct.pack(C,t,r,blk,tot))
        while body: d=a.read(min(body,1<<24)); b.write(d); body-=len(d)
print('blocks by type',n,'block size',bs,'total',h[6])
