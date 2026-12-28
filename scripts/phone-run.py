#!/usr/bin/env python3
"""Run shell commands on the phone over the USB console. Usage: phone-run.py [-t secs] 'cmd' ..."""
import os,sys,glob,time,termios,tty,select,re
a=sys.argv[1:]; T=20
if a[0]=='-t': T=int(a[1]); a=a[2:]
p=sorted(glob.glob('/dev/cu.usbmodem*'))
if not p: sys.exit('no USB console')
fd=os.open(p[0],os.O_RDWR|os.O_NOCTTY|os.O_NONBLOCK); tty.setraw(fd)
def rd(t):
    b=b''; e=time.time()+t
    while time.time()<e:
        if select.select([fd],[],[],.2)[0]:
            try: b+=os.read(fd,65536)
            except BlockingIOError: pass
        elif b and t<3: break
    return b
os.write(fd,b'\x03\n'); print('[connect]',rd(2.5)[-200:])
clean=lambda s:re.sub(r'\x1b\][^\x07\x1b]*(\x07|\x1b\\)|\x1b\[[0-9;?]*[A-Za-z]|\r','',s)
for c in a:
    m='E%d'%time.time_ns(); os.write(fd,(f" {c}; echo {m[:4]}''{m[4:]}\n").encode()); b=b''; e=time.time()+T
    while time.time()<e and m.encode() not in b: b+=rd(.3)
    o=clean(b.decode(errors='replace')); o=o.split("''",1)[-1].split('\n',1)[-1].split(m)[0]
    print('$',c); print(o.strip() or '(empty)'); 
    if m.encode() not in b: print('[timeout]')
