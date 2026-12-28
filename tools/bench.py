import time,hashlib,os
def w():
    s=0
    for i in range(3000000): s=(s+i*3)%1000003
def main():
    t=time.time(); w(); print("one core: %.2f s"%(time.time()-t))
    t=time.time(); P=[]
    for k in range(4):
        p=os.fork()
        if not p: w(); w(); os._exit(0)
        P.append(p)
    for p in P: os.waitpid(p,0)
    print("four cores, 8 jobs: %.2f s"%(time.time()-t))
    t=time.time(); [hashlib.sha256(b'x'*1048576).digest() for _ in range(40)]; print("sha256 40 MB: %.2f s"%(time.time()-t))
main()
