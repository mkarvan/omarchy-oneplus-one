# Synthetic, perfectly steady swipes through uinput; reports GPU/display activity.
import fcntl,os,struct,time,re
f=os.open('/dev/uinput',os.O_WRONLY)
io=lambda r,v: fcntl.ioctl(f,r,v)
for e in (1,3): io(0x40045564,e)
io(0x40045565,0x14a)
for a in (0,1,0x2f,0x35,0x36,0x39): io(0x40045567,a)
io(0x4004556e,1)
for a,m in ((0,1079),(1,1919),(0x2f,9),(0x35,1079),(0x36,1919),(0x39,65535)): io(0x401c5504,struct.pack('=HHiiiiii',a,0,0,0,m,0,0,0))
io(0x405c5503,struct.pack('=HHHH80sI',6,1,1,1,b'test-touch',0)); io(0x5501,0); time.sleep(2)
ev=lambda t,c,v: os.write(f,struct.pack('=iiHHi',0,0,t,c,v))
def irq():
    r={}
    for l in open('/proc/interrupts'):
        m=re.match(r'\s*\w+:((?:\s+\d+)+)\s+(.*)',l)
        if m and re.search(r'gpu|mdp|display|gpu-irq|dsi_isr|mdss',m[2],re.I): r[m[2].split()[-1]]=sum(map(int,m[1].split()))
    return r
def cpu(p):
    s=open(f'/proc/{p}/stat').read().rsplit(')',1)[1].split(); return int(s[11])+int(s[12])
P={n:int(os.popen('pgrep -x '+n).read().split()[0]) for n in ('quickshell','Hyprland')}
def swipe(y1,y2,dur,i):
    n=int(dur*100); ev(3,0x2f,0); ev(3,0x39,i); ev(1,0x14a,1)
    for k in range(n+1):
        y=int(y1+(y2-y1)*k/n)
        for c,v in ((0x35,540),(0x36,y),(0,540),(1,y)): ev(3,c,v)
        ev(0,0,0); time.sleep(dur/n)
    ev(3,0x39,-1); ev(1,0x14a,0); ev(0,0,0)
a=irq(); c={n:cpu(p) for n,p in P.items()}; t=time.time(); fr=[]
for i in range(6):
    swipe(1500,500,1.0,i+1) if i%2==0 else swipe(500,1500,1.0,i+1); fr.append(0)
d=time.time()-t; b=irq()
print('secs %.1f'%d); print('irq/s',{k:round((b[k]-a[k])/d,1) for k in a}); print('cpu%',{n:round((cpu(p)-c[n])/d) for n,p in P.items()})
io(0x5502,0)
