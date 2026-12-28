# burn.py SECONDS : every core repeats work with a known answer; also jumps between speeds. Logs heat and speed.
import os,sys,time,hashlib,zlib,glob
T=int(sys.argv[1]); d=os.urandom(4<<20); H=hashlib.sha256(d).digest(); C=zlib.compress(d[:1<<20]*2,1); e=time.time()+T; P=[]
def f(): 
    x=1.0
    for i in range(1,60000): x=(x*1.0000001+i)%977.0
    return x
F=f()
for k in range(4):
    p=os.fork()
    if not p:
        os.sched_setaffinity(0,{k}); n=bad=0
        while time.time()<e:
            bad+=hashlib.sha256(bytes(bytearray(d))).digest()!=H; bad+=zlib.compress(d[:1<<20]*2,1)!=C; bad+=f()!=F; n+=1
            if n%6==0: time.sleep(.4)
        print("core %d: %d rounds, %d wrong"%(k,n,bad),flush=True); os._exit(bad>0)
    P.append(p)
r=lambda g:[int(open(x).read()) for x in sorted(glob.glob(g))]
while time.time()<e-1:
    time.sleep(min(30,max(1,e-time.time()-1))); s=[]
    for _ in range(10): s.append(r('/sys/devices/system/cpu/cpufreq/policy*/scaling_cur_freq')); time.sleep(.1)
    b=[open(p).read().strip() for p in ('/sys/class/power_supply/bq27541-0/capacity','/sys/class/power_supply/bq27541-0/current_now')]
    print(time.strftime('%T'),'max C',max(x for x in r('/sys/class/thermal/thermal_zone*/temp'))//1000,'avg MHz',sum(map(sum,s))//40000 if s[0] else '-','cap',[x//1000 for x in r('/sys/devices/system/cpu/cpufreq/policy*/scaling_max_freq')],'battery',b,flush=True)
for p in P: os.waitpid(p,0)
