import socket,json,sys,time,os,threading,re
T=int(sys.argv[1]); out=sys.argv[2]
def conn(p):
    for _ in range(100):
        try:
            s=socket.socket(socket.AF_UNIX); s.connect(p); return s
        except OSError: time.sleep(.2)
    sys.exit("no "+p)
ser=conn('/tmp/ser'); q=conn('/tmp/qmp'); qf=q.makefile('rw')
buf=bytearray()
def rd():
    while True:
        d=ser.recv(65536)
        if not d: return
        buf.extend(d); open(out+'-serial.log','wb').write(buf)
threading.Thread(target=rd,daemon=True).start()
def cmd(c,**a):
    qf.write(json.dumps({"execute":c,"arguments":a})+"\n"); qf.flush()
    while True:
        r=json.loads(qf.readline())
        if 'return' in r or 'error' in r: return r
qf.readline(); cmd('qmp_capabilities')
def shot(n): print(n, cmd('screendump',filename=f'{out}-{n}.png',format='png'))
def sh(c,t=60):
    m=f'END{time.time_ns()}'; i=len(buf); ser.sendall(f'{c}; echo {m[:3]}""{m[3:]}\n'.encode())
    e=time.time()+t
    while time.time()<e:
        s=buf[i:].decode(errors='replace')
        if m in s: return s
        time.sleep(.5)
    return buf[i:].decode(errors='replace')+'\n[timeout]'
def touch(x,y):
    ax=lambda n,v:{"type":"mtt","data":{"type":"data","slot":0,"tracking-id":0,"axis":n,"value":v}}
    b=lambda t:{"type":"mtt","data":{"type":t,"slot":0,"tracking-id":-1 if t=="end" else 0,"axis":"x","value":0}}
    X=int(x*32767/1080);Y=int(y*32767/1920)
    print('touch',cmd('input-send-event',events=[b('begin'),ax('x',X),ax('y',Y),{"type":"btn","data":{"button":"touch","down":True}}]))
    time.sleep(.3); print(cmd('input-send-event',events=[b('end'),{"type":"btn","data":{"button":"touch","down":False}}]))

def swipe(x1,y1,x2,y2,n=12):
    ax=lambda a,v:{"type":"mtt","data":{"type":"data","slot":0,"tracking-id":0,"axis":a,"value":int(v)}}
    b=lambda t:{"type":"mtt","data":{"type":t,"slot":0,"tracking-id":-1 if t=="end" else 0,"axis":"x","value":0}}
    P=lambda k:[ax('x',(x1+(x2-x1)*k/n)*32767/1080),ax('y',(y1+(y2-y1)*k/n)*32767/1920)]
    cmd('input-send-event',events=[b('begin')]+P(0)+[{"type":"btn","data":{"button":"touch","down":True}}])
    for k in range(1,n+1): time.sleep(.05); cmd('input-send-event',events=P(k))
    cmd('input-send-event',events=[b('end'),{"type":"btn","data":{"button":"touch","down":False}}])
t0=time.time()
while time.time()-t0<T and not re.search(rb'phone@omarchy-one[^\n]*\$',buf): time.sleep(1)
print('login after',int(time.time()-t0),'s')
while time.time()-t0<T:
    if 'YES' in sh('pgrep -x "qs|quickshell" >/dev/null && echo Y""ES'): break
    time.sleep(5)
print('shell up after',int(time.time()-t0),'s')

sh('export HYPRLAND_INSTANCE_SIGNATURE=$(ls $XDG_RUNTIME_DIR/hypr | head -1) WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -m1 -x "wayland-[0-9]")')
time.sleep(150); shot('6-home')
swipe(540,1500,540,500); time.sleep(40); shot('7-drawer')
sh('omarchy-shell shell hide moarchy.app-drawer'); 
for n,p in [('9-control','moarchy.control-center'),('10-themes','moarchy.themes')]:
    print(sh('omarchy-shell shell summon '+p)[-300:]); time.sleep(40); shot(n); sh('omarchy-shell shell hide '+p); time.sleep(5)
sh('(setsid omarchy-menu >/dev/null 2>&1 &)'); time.sleep(40); shot('11-menu')
sh('omarchy-shell shell hide omarchy.menu'); print(sh('omarchy-theme-set gruvbox; sleep 30',150)[-400:]); shot('12-gruvbox'); sh('(setsid epiphany about:blank >/dev/null 2>&1 &)'); time.sleep(60); shot('13-browser')
for c in ['systemctl status moarchy-led-perms --no-pager | tail -8','coredumpctl list --no-pager 2>/dev/null| tail -5','systemctl --user --no-pager list-units "omarchy*" "moarchy*"','free -m','ls -la .local/state/omarchy/current/','grep -hiE "warn|error" $XDG_RUNTIME_DIR/quickshell/by-id/*/log.log | grep -vE "atob|Parameter" | tail -20']: print('$',c); print(sh(c))
