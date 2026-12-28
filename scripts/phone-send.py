#!/usr/bin/env python3
"""phone-send.py LOCAL REMOTE : copy a large file over the USB console."""
import sys,os,glob,time,termios,tty,select,base64,gzip,hashlib
d=open(sys.argv[1],'rb').read(); b=base64.b64encode(gzip.compress(d,6)); r=sys.argv[2]
f=os.open(sorted(glob.glob('/dev/cu.usbmodem*'))[0],os.O_RDWR|os.O_NOCTTY); tty.setraw(f)
def rd(t,end=None):
    o=b'';e=time.time()+t
    while time.time()<e:
        if select.select([f],[],[],.2)[0]:
            o+=os.read(f,65536)
            if end and end in o: break
    return o
def wr(x):
    while x:
        select.select([],[f],[]); n=os.write(f,x[:4096]); x=x[n:]
os.write(f,b'\r'); rd(1)
wr(b"stty raw -echo; head -c %d > /tmp/send.b64; stty sane; base64 -d /tmp/send.b64 | gunzip > %s; rm /tmp/send.b64; echo SHA''SUM; sha256sum %s; echo DO''NE\r"%(len(b),r.encode(),r.encode())); time.sleep(1.5); rd(.5)
wr(b); o=rd(90,b'DONE'); h=hashlib.sha256(d).hexdigest().encode(); print('sent',len(d),'OK' if h in o else b'MISMATCH '+o[-300:])
