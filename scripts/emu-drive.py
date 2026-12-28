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
t0=time.time()
while time.time()-t0<T and not re.search(rb'phone@omarchy-one[^\n]*\$',buf): time.sleep(1)
print('login after',int(time.time()-t0),'s')
while time.time()-t0<T:
    if 'qs' in sh('pgrep -l "^(qs|squeekboard|foot)"') : break
    time.sleep(5)
time.sleep(60); shot('1-started')
touch(900,72); time.sleep(4); shot('2-tapped')
time.sleep(75); shot('3-later')
for c in ['cat logs/session.log','cat logs/report.txt','pgrep -al "Hypr|sway|qs|squeek|foot|glmark"','grep -iE "gles|EGL|error|crit|fail" logs/hyprland.log | head -40','tail -30 logs/sway.log','tail -20 logs/quickshell.log','tail -20 logs/keyboard.log','tail -30 logs/glmark2.log','systemctl --failed --no-pager','free -m','coredumpctl list --no-pager 2>/dev/null| tail -5']:
    print('$',c); print(sh(c))
