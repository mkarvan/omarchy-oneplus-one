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
# the parts added for this phone: screen-off time, the Rotate button, full-screen video
def turned():
    r=sh("echo PIC=$(hyprctl -j monitors | jq -M '.[0].transform') TOUCH=$(hyprctl getoption input:touchdevice:transform | awk '/^int/{print $2}')")
    return re.findall(r'PIC=\d+ TOUCH=-?\d+',r)
time.sleep(150)
print(sh('pgrep -af "swayidle|omarchy-phone|sshd"; systemctl is-enabled sshd; systemctl --user --failed --no-pager'))
sh('(setsid quickshell -p /usr/share/omarchy-phone/screenoff >/dev/null 2>&1 &)'); time.sleep(40); shot('14-screen-off')
print(sh('omarchy-phone-screenoff 300; sleep 3; pgrep -af swayidle; omarchy-phone-screenoff 600; pkill -f omarchy-phone/screenoff'))
print('before',turned())
sh('omarchy-shell shell summon moarchy.control-center'); time.sleep(40); touch(668,495); time.sleep(20)
print('rotate',turned()); shot('15-rotated')
touch(495,727); time.sleep(20); print('rotate back, tapping the turned button',turned())  # only lands if touch turned too
sh('omarchy-shell shell hide moarchy.control-center'); time.sleep(5)
for k in (1,2):
    sh('(setsid firefox --kiosk about:blank >/dev/null 2>&1 &)'); t1=time.time()
    while time.time()-t1<200 and 'FULL=2' not in sh("echo FULL=$(hyprctl -j activewindow | jq -M .fullscreen)"): time.sleep(5)
    time.sleep(15); print('full screen after',int(time.time()-t1),'s',turned()); shot(f'16-video-{k}')
    sh('pkill firefox'); time.sleep(20); print('closed',turned())
print(sh('coredumpctl list --no-pager 2>/dev/null| tail -5'))
